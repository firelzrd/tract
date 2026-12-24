/*
 * Xorg module: let the press which closes a menu reach the window below it,
 * whatever toolkit the menu comes from.
 *
 * Menus hold an explicit pointer grab. A press outside goes to the client with the
 * grab, which closes its menu and ends the grab, and the press is lost. Here the
 * press is remembered, and when the grab ends because of it, it is processed again
 * as if it had just happened. Clicks, focus and drags then work as usual.
 *
 * Some clients (GTK 3 without its module, Chromium) close the menu only at the
 * release, and the window below then got the press only after the drag was over:
 * a window could not be moved, and the press and release, given together, became
 * half of a double click which maximized it. So the menu client gets a release at
 * once, right after the press; the button stays down in the server.
 *
 * A press in a window of the menu client itself reaches it twice: once closing the
 * menu, once replayed. Chromium took the two for a double click on its own title
 * bar and maximized the window, or did not move it. The client gets the first one
 * with an earlier time (not before its grab began, or its ungrab would be refused).
 *
 * A touch belongs to the clients which saw it begin, so it cannot go to the window
 * below. That window gets a press, motion and release of button 1 instead.
 *
 * SPDX-License-Identifier: MIT
 */
#ifdef HAVE_XORG_CONFIG_H
#include <xorg-config.h>
#endif
#include <xorg-server.h>
#include <stdio.h>
#include <string.h>
#include <X11/X.h>
#include <X11/Xatom.h>
#include <X11/extensions/XI2proto.h>
#include "misc.h"
#include "dix.h"
#include "dixstruct.h"
#include "inputstr.h"
#include "eventstr.h"          /* Private to the server: copied from 21.1 */
#include "windowstr.h"
#include "propertyst.h"
#include "property.h"
#include "client.h"
#include "mi.h"
#include "xf86.h"
#include "xf86Module.h"

#define ANTIBODY "menu-click-through"
#define MAX_AGE 1000            /* ms a client may take to close its menu */
#define OPENER_DISTANCE 24      /* pixels around the press which opened the menu */
#define EARLIER_BY 1000         /* ms: longer than any double click */

static struct {
    Bool        armed;          /* A press outside a menu has been seen */
    Bool        released;       /* ... and the button is already up again */
    DeviceEvent press, release;
    int         client;         /* Owner of the menu */
    Bool        touch;          /* It was a finger, with this touch id */
    uint32_t    touchid;
} pending;

static struct {                 /* A finger which now acts as button 1 */
    Bool     active;
    uint32_t touchid;
} finger;

static struct {
    Window window;
    int    button, x, y;
} last_press;                   /* Latest press while no menu was open */

/* Exported by the server, not declared in its SDK (dix/eventconvert.h of 21.1) */
extern int EventToCore (InternalEvent *event, xEvent **core, int *count);
extern int EventToXI2 (InternalEvent *event, xEvent **xi);

static void (*real_deactivate) (DeviceIntPtr);
static Bool replaying;

/* These drop such a press in their own windows too. GTK 3 has a module for that */
static Bool
drops_own_presses (int index)
{
    static struct { ClientPtr client; pid_t pid; Bool result; } cache[MAXCLIENTS];
    ClientPtr client = clients[index];
    pid_t pid = client ? GetClientPid (client) : -1;
    char line[512];
    FILE *maps;

    if (pid <= 0)
        return FALSE;
    if (cache[index].client == client && cache[index].pid == pid)
        return cache[index].result;
    cache[index].client = client;
    cache[index].pid = pid;
    cache[index].result = FALSE;
    snprintf (line, sizeof (line), "/proc/%d/maps", (int) pid);
    maps = fopen (line, "r");
    if (maps != NULL)
    {
        while (!cache[index].result && fgets (line, sizeof (line), maps))
            cache[index].result = strstr (line, "/libgtk-4.so") != NULL ||
                                  strstr (line, "/libQt6Gui.so") != NULL ||
                                  strstr (line, "/libQt5Gui.so") != NULL ||
                                  strstr (line, "/icudtl.dat") != NULL; /* Chromium, Electron */
        fclose (maps);
    }
    return cache[index].result;
}

/*
 * Antibody menu-click-through: off for the whole system if the name is listed in /etc/antibody/disabled (read when
 * the server starts), and for the user of the session if it is listed in the property _ANTIBODY_DISABLE of the root
 * window, which the session sets at login from ANTIBODY_DISABLE and ~/.config/antibody/disabled, and Antibodies
 * when a switch is changed. Names are separated by commas or lines.
 */
static Bool system_off;

static Bool
lists (const char *list, size_t len, const char *name)
{
    size_t n = strlen (name), i = 0;

    while (i < len)
    {
        size_t start, end;

        while (i < len && (list[i] == ',' || list[i] == '\n' || list[i] == '\r' || list[i] == ' ' || list[i] == '\t'))
            i++;
        start = i;
        while (i < len && list[i] != ',' && list[i] != '\n' && list[i] != '\r')
            i++;
        end = i;
        while (end > start && (list[end - 1] == ' ' || list[end - 1] == '\t'))
            end--;
        if (end - start == n && memcmp (list + start, name, n) == 0)
            return TRUE;
    }
    return FALSE;
}

static void
read_system_switch (void)
{
    char buf[8192];
    size_t len;
    FILE *f = fopen ("/etc/antibody/disabled", "r");

    system_off = FALSE;
    if (f == NULL)
        return;
    len = fread (buf, 1, sizeof buf, f);
    fclose (f);
    system_off = lists (buf, len, ANTIBODY);
}

static Bool
turned_off (ScreenPtr screen)
{
    Atom name = MakeAtom ("_ANTIBODY_DISABLE", 17, FALSE);
    PropertyPtr prop;

    if (system_off)
        return TRUE;
    return name != None &&
        dixLookupProperty (&prop, screen->root, name, serverClient, DixReadAccess) == Success &&
        prop->format == 8 && lists ((const char *) prop->data, prop->size, ANTIBODY);
}

static Bool
is_menu_window (WindowPtr win)
{
    static const char *const names[] = {
        "_NET_WM_WINDOW_TYPE_MENU", "_NET_WM_WINDOW_TYPE_POPUP_MENU",
        "_NET_WM_WINDOW_TYPE_DROPDOWN_MENU", "_NET_WM_WINDOW_TYPE_COMBO",
    };
    Atom type = MakeAtom ("_NET_WM_WINDOW_TYPE", 19, FALSE);
    PropertyPtr prop;
    unsigned int i, j;

    if (type == None || !win->viewable ||
        dixLookupProperty (&prop, win, type, serverClient, DixReadAccess) != Success ||
        prop->type != XA_ATOM || prop->format != 32)
        return FALSE;
    for (i = 0; i < prop->size; i++)
        for (j = 0; j < ARRAY_SIZE (names); j++)
            if (((CARD32 *) prop->data)[i] == MakeAtom (names[j], strlen (names[j]), FALSE))
                return TRUE;
    return FALSE;
}

/* Colour pickers and screenshot tools grab the pointer too, but show no menu */
static Bool
has_menu (ScreenPtr screen, int client)
{
    WindowPtr win;

    for (win = screen->root->firstChild; win; win = win->nextSib)
        if (CLIENT_ID (win->drawable.id) == client && win->overrideRedirect && is_menu_window (win))
            return TRUE;
    return FALSE;
}

static void
feed (DeviceIntPtr dev, DeviceEvent *event)
{
    InternalEvent copy;

    memset (&copy, 0, sizeof (copy));
    copy.device_event = *event;
    copy.device_event.time = GetTimeInMillis ();
    dev->public.processInputProc (&copy, dev);
}

static Bool
replay (ClientPtr client, void *closure)
{
    DeviceIntPtr dev = closure;
    ButtonClassPtr b = dev->button;
    int key = pending.press.detail.button, mapped;

    /* Somebody else has grabbed the pointer by now: leave it alone */
    if (!pending.armed || dev->deviceGrab.grab != NullGrab)
    {
        pending.armed = FALSE;
        return TRUE;
    }
    pending.armed = FALSE;
    if (b != NULL && !pending.touch && !pending.released && (b->down[key >> 3] & (1 << (key & 7))))
    {
        /* The server must take the button for released to accept the press */
        mapped = b->map[key];
        b->down[key >> 3] &= ~(1 << (key & 7));
        if (b->buttonsDown > 0)
            b->buttonsDown--;
        if (mapped >= 1 && mapped <= 5)
            b->state &= ~((Button1Mask >> 1) << mapped);
        if (!b->state)
            b->motionMask = 0;
    }
    replaying = TRUE;
    feed (dev, &pending.press);
    if (pending.released)
        feed (dev, &pending.release);
    else if (pending.touch)
    {
        finger.active = TRUE;
        finger.touchid = pending.touchid;
    }
    replaying = FALSE;
    return TRUE;
}

static void
deactivate (DeviceIntPtr dev)
{
    GrabPtr grab = dev->deviceGrab.grab;
    Bool by_menu = pending.armed && IsMaster (dev) && grab != NullGrab &&
                   !dev->deviceGrab.fromPassiveGrab &&
                   CLIENT_ID (grab->resource) == pending.client;

    real_deactivate (dev);
    if (!by_menu)
        return;
    if (GetTimeInMillis () - pending.press.time > MAX_AGE ||
        !QueueWorkProc (replay, NULL, dev))
        pending.armed = FALSE;
}

/* The press is with the menu client now: it gets a release too, at its grab window */
static Bool
release_to_menu (ClientPtr unused, void *closure)
{
    DeviceIntPtr dev = closure;
    GrabPtr grab = dev->deviceGrab.grab;
    ButtonClassPtr b = dev->button;
    int key = pending.press.detail.button, count = 0;
    InternalEvent event;
    xEvent *out = NULL;
    WindowPtr win;
    ClientPtr client;

    if (!pending.armed || pending.released || pending.touch || grab == NullGrab ||
        dev->deviceGrab.fromPassiveGrab || CLIENT_ID (grab->resource) != pending.client ||
        b == NULL || !(b->down[key >> 3] & (1 << (key & 7))))
        return TRUE;
    client = clients[pending.client];
    win = grab->window;
    memset (&event, 0, sizeof (event));
    event.device_event = pending.press;
    event.device_event.type = ET_ButtonRelease;
    event.device_event.time = GetTimeInMillis ();
    if (grab->grabtype == XI2)
    {
        xXIDeviceEvent *xi;

        if (EventToXI2 (&event, &out) != Success || out == NULL)
            return TRUE;
        count = 1;
        xi = (xXIDeviceEvent *) out;
        xi->root = win->drawable.pScreen->root->drawable.id;
        xi->event = win->drawable.id;
        xi->child = None;
        xi->event_x = xi->root_x - (win->drawable.x << 16);
        xi->event_y = xi->root_y - (win->drawable.y << 16);
    }
    else if (grab->grabtype == CORE)
    {
        if (EventToCore (&event, &out, &count) != Success || out == NULL || count < 1)
        {
            free (out);
            return TRUE;
        }
        out->u.keyButtonPointer.root = win->drawable.pScreen->root->drawable.id;
        out->u.keyButtonPointer.event = win->drawable.id;
        out->u.keyButtonPointer.child = None;
        out->u.keyButtonPointer.sameScreen = xTrue;
        out->u.keyButtonPointer.eventX = out->u.keyButtonPointer.rootX - win->drawable.x;
        out->u.keyButtonPointer.eventY = out->u.keyButtonPointer.rootY - win->drawable.y;
    }
    if (count > 0)
        TryClientEvents (client, dev, out, count, 0, NoEventMask /* the server's CantBeFiltered */, grab);
    free (out);
    return TRUE;
}

/* A press has happened while this client, or nobody (-1), had grabbed the pointer */
static void
check_press (DeviceIntPtr dev, DeviceEvent *event, int client)
{
    WindowPtr below = dev->spriteInfo->sprite->win;

    pending.armed = FALSE;
    if (below == NullWindow)
        return;
    if (client < 0)
    {
        last_press.window = below->drawable.id;
        last_press.button = event->detail.button;
        last_press.x = event->root_x;
        last_press.y = event->root_y;
        return;
    }

    if (!has_menu (below->drawable.pScreen, client) || turned_off (below->drawable.pScreen))
        return;
    if (CLIENT_ID (below->drawable.id) == client)
    {
        if (is_menu_window (below) || !drops_own_presses (client))
            return;
        /* A second click on the button which opened the menu only closes it */
        if (event->detail.button == 1 && last_press.button == 1 &&
            last_press.window == below->drawable.id &&
            abs (last_press.x - event->root_x) <= OPENER_DISTANCE &&
            abs (last_press.y - event->root_y) <= OPENER_DISTANCE)
            return;
    }

    if (dev->deviceGrab.DeactivateGrab != deactivate)
    {
        real_deactivate = dev->deviceGrab.DeactivateGrab;
        dev->deviceGrab.DeactivateGrab = deactivate;
    }
    pending.press = *event;
    pending.client = client;
    pending.released = FALSE;
    pending.touch = FALSE;
    pending.armed = TRUE;
    /* After the server has given the client the press */
    QueueWorkProc (release_to_menu, NULL, dev);

    if (CLIENT_ID (below->drawable.id) == client)
    {
        CARD32 grabbed = dev->deviceGrab.grabTime.milliseconds;
        CARD32 since = event->time - grabbed;

        /* Only this event, as the client gets it: the server has noted its time already */
        event->time = since > EARLIER_BY ? event->time - EARLIER_BY : grabbed;
    }
}

static int
grabbing_client (DeviceIntPtr dev)
{
    GrabPtr grab = dev->deviceGrab.grab;

    return grab == NullGrab || dev->deviceGrab.fromPassiveGrab ? -1 : CLIENT_ID (grab->resource);
}

static void
device_event (CallbackListPtr *list, void *closure, void *data)
{
    DeviceEventInfoRec *info = data;
    DeviceIntPtr dev = info->device;
    DeviceEvent *event = &info->event->device_event;

    if (replaying || !IsMaster (dev) || !IsPointerDevice (dev))
        return;
    if (event->type == ET_ButtonRelease)
    {
        if (pending.armed && !pending.touch && !pending.released &&
            event->detail.button == pending.press.detail.button)
        {
            pending.release = *event;
            pending.released = TRUE;
        }
    }
    /* Not the wheel */
    else if (event->type == ET_ButtonPress &&
             (event->detail.button <= 3 || event->detail.button >= 8))
        check_press (dev, event, grabbing_client (dev));
}

static DeviceEvent
as_button (DeviceEvent *touch, enum EventType type)
{
    DeviceEvent event = *touch;

    event.type = type;
    event.detail.button = type == ET_Motion ? 0 : 1;
    event.flags = 0;
    event.touchid = 0;
    event.sourceid = touch->deviceid;   /* Qt ignores buttons of a touch screen */
    memset (&event.valuators, 0, sizeof (event.valuators));
    return event;
}

/* Touches do not reach device_event() */
static void
touch_event (int screen, InternalEvent *ev, DeviceIntPtr dev)
{
    DeviceEvent touch = ev->device_event, event;
    Bool ours = IsMaster (dev) && IsPointerDevice (dev) && (touch.flags & TOUCH_POINTER_EMULATED);
    int client = ours ? grabbing_client (dev) : -1;

    dev->public.processInputProc (ev, dev);
    if (!ours)
        return;

    if (touch.type == ET_TouchBegin)
    {
        finger.active = FALSE;
        event = as_button (&touch, ET_ButtonPress);
        check_press (dev, &event, client);
        pending.touch = TRUE;
        pending.touchid = touch.touchid;
    }
    else if (finger.active && finger.touchid == touch.touchid)
    {
        event = as_button (&touch, touch.type == ET_TouchEnd ? ET_ButtonRelease : ET_Motion);
        finger.active = touch.type != ET_TouchEnd;
        replaying = TRUE;
        feed (dev, &event);
        replaying = FALSE;
    }
    else if (pending.armed && pending.touch && pending.touchid == touch.touchid &&
             touch.type == ET_TouchEnd)
    {
        pending.release = as_button (&touch, ET_ButtonRelease);
        pending.released = TRUE;
    }
}

/* The server sets up its input queue after the extensions, so this must wait */
static Bool
watch_touches (ClientPtr client, void *closure)
{
    mieqSetHandler (ET_TouchBegin, touch_event);
    mieqSetHandler (ET_TouchUpdate, touch_event);
    mieqSetHandler (ET_TouchEnd, touch_event);
    return TRUE;
}

static void
menuclick_init (void)
{
    /* Runs once in each server generation, with new devices and callbacks */
    pending.armed = FALSE;
    finger.active = FALSE;
    read_system_switch ();
    if (!AddCallback (&DeviceEventCallback, device_event, NULL) ||
        !QueueWorkProc (watch_touches, NULL, NULL))
        LogMessage (X_ERROR, "menuclick: cannot watch the pointer\n");
}

static const ExtensionModule extension = { menuclick_init, "menuclick", NULL };

static void *
menuclick_setup (void *module, void *options, int *errmaj, int *errmin)
{
    static Bool done;

    if (done)
    {
        if (errmaj)
            *errmaj = LDR_ONCEONLY;
        return NULL;
    }
    done = TRUE;
    /* The layout of the events is only known for this series */
    if (xorgGetVersion () / 1000 != XORG_VERSION_CURRENT / 1000)
    {
        LogMessage (X_ERROR, "menuclick: built for another series of the X server\n");
        if (errmaj)
            *errmaj = LDR_MISMATCH;
        return NULL;
    }
    LoadExtensionList (&extension, 1, FALSE);
    return (void *) 1;
}

static XF86ModuleVersionInfo version = {
    "menuclick", "xfce-lite-tweaks", MODINFOSTRING1, MODINFOSTRING2, XORG_VERSION_CURRENT,
    0, 1, 0, ABI_CLASS_EXTENSION, ABI_EXTENSION_VERSION, MOD_CLASS_EXTENSION, { 0, 0, 0, 0 }
};

_X_EXPORT XF86ModuleData menuclickModuleData = { &version, menuclick_setup, NULL };
