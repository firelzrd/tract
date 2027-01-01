/*
 * Let the press which closes a menu reach the window below it.
 *
 * GTK 3 grabs the pointer while a menu is open, so a press outside the menu only
 * closes it. Here the grab is replaced, as soon as no button is held, by a
 * synchronous passive grab of the buttons on the root window. It belongs to a
 * separate X connection, because GTK releases any grab of its own connection
 * when it closes the menu, and that includes the implicit grab of the new press.
 *
 * The X server holds a press until we decide:
 *  - inside the menus: let it through, GTK handles it as usual;
 *  - elsewhere: close the menus first, then let it through. It is the original
 *    press, so clicks, double clicks and drags all work in the window below.
 *
 * Some panel plugins, such as the Zorin menu and the calendar, show a window and
 * grab the pointer themselves. They get the same treatment while they do so.
 *
 * SPDX-License-Identifier: LGPL-2.1-or-later
 */
#include <gtk/gtk.h>
#include <gdk/gdkx.h>
#include <glib-unix.h>
#include <X11/extensions/XInput2.h>

static const int buttons[] = { 1, 2, 3 };

static Display   *grab_dpy;     /* Our own connection */
static int        xi_opcode;
static GdkDevice *pointer;
static gboolean   grabbed;
static GList     *menus;        /* Mapped menus, latest first */
static GList     *popups;       /* Mapped windows which may act as a menu */
static GtkWidget *opener;       /* The button which opened the menu */
static guint      takeover_id;

#define ACTIVE "menuclick-active"       /* This popup has grabbed the pointer */

static gboolean take_over (gpointer data);

static int
pointer_id (void)
{
    return gdk_x11_device_get_id (pointer);
}

static void
release_buttons (void)
{
    XIGrabModifiers any = { XIAnyModifier, 0 };
    guint i;

    if (!grabbed)
        return;
    for (i = 0; i < G_N_ELEMENTS (buttons); i++)
        XIUngrabButton (grab_dpy, pointer_id (), buttons[i],
                        DefaultRootWindow (grab_dpy), 1, &any);
    XSync (grab_dpy, False);
    grabbed = FALSE;
}

static gboolean
grab_buttons (void)
{
    unsigned char bits[XIMaskLen (XI_ButtonRelease)] = { 0 };
    XIEventMask mask = { pointer_id (), sizeof (bits), bits };
    guint i;

    if (grabbed)
        return TRUE;
    XISetMask (bits, XI_ButtonPress);
    XISetMask (bits, XI_ButtonRelease);
    grabbed = TRUE;
    for (i = 0; i < G_N_ELEMENTS (buttons); i++)
    {
        XIGrabModifiers any = { XIAnyModifier, 0 };

        if (XIGrabButton (grab_dpy, pointer_id (), buttons[i], DefaultRootWindow (grab_dpy),
                          None, XIGrabModeSync, XIGrabModeAsync, False, &mask, 1, &any) != 0)
        {
            /* Somebody else has it: stay with the normal behaviour of GTK */
            release_buttons ();
            return FALSE;
        }
    }
    return TRUE;
}

static gboolean
widget_contains (GtkWidget *widget, double x, double y)
{
    GtkWidget *toplevel = gtk_widget_get_toplevel (widget);
    GdkWindow *window = gtk_widget_get_window (toplevel);
    GtkAllocation a;
    int scale, wx, wy, ox, oy;

    if (!gtk_widget_get_mapped (widget) || window == NULL ||
        !gtk_widget_translate_coordinates (widget, toplevel, 0, 0, &wx, &wy))
        return FALSE;
    gdk_window_get_origin (window, &ox, &oy);
    gtk_widget_get_allocation (widget, &a);
    scale = gdk_window_get_scale_factor (window);
    x = x / scale - ox - wx;
    y = y / scale - oy - wy;
    return x >= 0 && y >= 0 && x < a.width && y < a.height;
}

static GtkWidget *
active_popup (void)
{
    GList *l;

    for (l = popups; l != NULL; l = l->next)
        if (g_object_get_data (l->data, ACTIVE))
            return l->data;
    return NULL;
}

static void
schedule (void)
{
    if (takeover_id == 0)
        takeover_id = g_idle_add_full (G_PRIORITY_HIGH, take_over, NULL, NULL);
}

/* The rest of a menu bar may be part of the title bar, as in Thunar */
static gboolean
item_contains (GtkWidget *shell, double x, double y)
{
    GList *items = gtk_container_get_children (GTK_CONTAINER (shell)), *l;
    gboolean found = FALSE;

    for (l = items; l != NULL && !found; l = l->next)
        /* Without a submenu it takes a press as if no menu had been open */
        found = GTK_IS_MENU_ITEM (l->data) && gtk_menu_item_get_submenu (l->data) != NULL &&
                widget_contains (l->data, x, y);
    g_list_free (items);
    return found;
}

static gboolean
inside_menus (double x, double y)
{
    GList *l;

    for (l = menus; l != NULL; l = l->next)
    {
        GtkWidget *shell;

        /* Submenus lead up to the menu bar, which is not in the list */
        for (shell = l->data; shell != NULL;
             shell = gtk_menu_shell_get_parent_shell (GTK_MENU_SHELL (shell)))
            /* Not the toplevel of a menu: that includes its shadow */
            if (GTK_IS_MENU (shell) ? widget_contains (shell, x, y) : item_contains (shell, x, y))
                return TRUE;
    }
    return FALSE;
}

static void
close_menus (void)
{
    while (menus != NULL)
    {
        GtkWidget *shell = menus->data, *parent;

        menus = g_list_delete_link (menus, menus);
        while ((parent = gtk_menu_shell_get_parent_shell (GTK_MENU_SHELL (shell))) != NULL)
            shell = parent;
        g_object_ref (shell);
        gtk_menu_shell_cancel (GTK_MENU_SHELL (shell));
        g_object_unref (shell);
    }
}

/* These windows close themselves when they see a press outside */
static void
close_popup (GtkWidget *popup, XIDeviceEvent *xevent)
{
    GdkEvent *event = gdk_event_new (GDK_BUTTON_PRESS);
    GdkWindow *window = gtk_widget_get_window (popup);
    int scale = gdk_window_get_scale_factor (window), x, y;

    gdk_window_get_origin (window, &x, &y);
    event->button.window = g_object_ref (window);
    event->button.send_event = TRUE;
    event->button.time = xevent->time;
    event->button.button = xevent->detail;
    event->button.x_root = xevent->root_x / scale;
    event->button.y_root = xevent->root_y / scale;
    event->button.x = event->button.x_root - x;
    event->button.y = event->button.y_root - y;
    gdk_event_set_device (event, pointer);
    g_object_ref (popup);
    gtk_widget_event (popup, event);
    /* The list of a combo box closes on the release */
    if (gtk_widget_get_mapped (popup) &&
        gtk_window_get_window_type (GTK_WINDOW (popup)) == GTK_WINDOW_POPUP)
    {
        event->type = GDK_BUTTON_RELEASE;
        gtk_widget_event (popup, event);
    }
    g_object_unref (popup);
    gdk_event_free (event);
}

static void
handle_press (XIDeviceEvent *event)
{
    GdkDisplay *display = gdk_display_get_default ();
    GtkWidget *popup = active_popup ();
    double x = event->root_x, y = event->root_y;
    int mode = XIReplayDevice;

    if (!inside_menus (x, y))
    {
        gboolean outside = popup == NULL || !widget_contains (popup, x, y);

        /* A press on the button which opened the menu only closes it */
        if (outside && opener != NULL && widget_contains (opener, x, y))
            mode = XIAsyncDevice;

        close_menus ();
        if (popup != NULL && outside && popup == active_popup ())
            close_popup (popup, event);
        /* The menu and the grab of GTK must be gone before the press goes on */
        XSync (GDK_DISPLAY_XDISPLAY (display), False);
    }
    XIAllowEvents (grab_dpy, event->deviceid, mode, event->time);
    /*
     * The grab of a press ends when the button is released. For a finger we get no release, unless its press was
     * replayed, and the grab stayed: the next click came to us instead of to the window below it. So it ends here.
     */
    if (mode == XIAsyncDevice && (event->flags & XIPointerEmulated))
        XIUngrabDevice (grab_dpy, event->deviceid, CurrentTime);
    XFlush (grab_dpy);
    if (menus == NULL && active_popup () == NULL)
        release_buttons ();
}

static gboolean
grab_dpy_ready (gint fd, GIOCondition condition, gpointer data)
{
    while (XPending (grab_dpy))
    {
        XEvent ev;

        XNextEvent (grab_dpy, &ev);
        if (ev.xcookie.type == GenericEvent && ev.xcookie.extension == xi_opcode &&
            XGetEventData (grab_dpy, &ev.xcookie))
        {
            if (ev.xcookie.evtype == XI_ButtonPress)
                handle_press (ev.xcookie.data);
            XFreeEventData (grab_dpy, &ev.xcookie);
        }
    }
    return G_SOURCE_CONTINUE;
}

static gboolean
open_connection (GdkDisplay *display)
{
    int event, error, major = 2, minor = 2;

    if (grab_dpy != NULL)
        return TRUE;
    grab_dpy = XOpenDisplay (gdk_display_get_name (display));
    if (grab_dpy == NULL)
        return FALSE;
    if (!XQueryExtension (grab_dpy, "XInputExtension", &xi_opcode, &event, &error) ||
        XIQueryVersion (grab_dpy, &major, &minor) != Success)
    {
        XCloseDisplay (grab_dpy);
        grab_dpy = NULL;
        return FALSE;
    }
    g_unix_fd_add_full (G_PRIORITY_HIGH, ConnectionNumber (grab_dpy), G_IO_IN,
                        grab_dpy_ready, NULL, NULL);
    return TRUE;
}

/* Runs after GTK has grabbed the pointer, and waits until the buttons are up */
static gboolean
take_over (gpointer data)
{
    GdkDisplay *display = gdk_display_get_default ();
    GdkModifierType state;

    if (menus == NULL && popups != NULL && gdk_display_device_is_grabbed (display, pointer))
        g_object_set_data (popups->data, ACTIVE, GINT_TO_POINTER (TRUE));
    if (menus != NULL || active_popup () != NULL)
    {
        gdk_window_get_device_position (gdk_get_default_root_window (), pointer, NULL, NULL, &state);
        if (state & (GDK_BUTTON1_MASK | GDK_BUTTON2_MASK | GDK_BUTTON3_MASK))
        {
            takeover_id = g_timeout_add_full (G_PRIORITY_HIGH, 10, take_over, NULL, NULL);
            return G_SOURCE_REMOVE;
        }
        if (grab_buttons ())
        {
            /* The panel uses GDK without XInput 2, and each call ends only its own kind */
            XIUngrabDevice (GDK_DISPLAY_XDISPLAY (display), pointer_id (), CurrentTime);
            XUngrabPointer (GDK_DISPLAY_XDISPLAY (display), CurrentTime);
            XFlush (GDK_DISPLAY_XDISPLAY (display));
        }
    }
    takeover_id = 0;
    return G_SOURCE_REMOVE;
}

static void
set_opener (GtkWidget *widget)
{
    if (opener != NULL)
        g_object_remove_weak_pointer (G_OBJECT (opener), (gpointer *) &opener);
    opener = widget;
    if (opener != NULL)
        g_object_add_weak_pointer (G_OBJECT (opener), (gpointer *) &opener);
}

static GtkWidget *
find_opener (GtkWidget *menu)
{
    GtkWidget *widget = GTK_IS_MENU (menu) ? gtk_menu_get_attach_widget (GTK_MENU (menu)) : NULL;
    GdkEvent *event;

    if (widget != NULL && GTK_IS_BUTTON (widget))
        return widget;
    widget = NULL;
    event = gtk_get_current_event ();
    if (event != NULL)
    {
        guint button = 0;

        gdk_event_get_button (event, &button);
        widget = gtk_get_event_widget (event);
        if (widget != NULL)
            widget = button == GDK_BUTTON_SECONDARY ? NULL
                   : gtk_widget_get_ancestor (widget, GTK_TYPE_BUTTON);
        gdk_event_free (event);
    }
    return widget;
}

/*
 * The Zorin menu grabs the pointer again when it sees the pointer enter because
 * a grab has ended. That is our doing, so it must not know.
 */
static GdkFilterReturn
popup_filter (GdkXEvent *xevent, GdkEvent *event, gpointer data)
{
    XCrossingEvent *crossing = &((XEvent *) xevent)->xcrossing;
    XGenericEventCookie *cookie = &((XEvent *) xevent)->xcookie;

    if (crossing->type == EnterNotify && crossing->mode == NotifyUngrab)
        return GDK_FILTER_REMOVE;

    if (cookie->type == GenericEvent && cookie->extension == xi_opcode &&
        cookie->evtype == XI_Enter && cookie->data != NULL)
    {
        int mode = ((XIEnterEvent *) cookie->data)->mode;

        if (mode == XINotifyUngrab || mode == XINotifyPassiveUngrab)
            return GDK_FILTER_REMOVE;
    }
    return GDK_FILTER_CONTINUE;
}

static gboolean
is_popup_window (GtkWidget *widget)
{
    GtkWindow *window;

    if (!GTK_IS_WINDOW (widget))
        return FALSE;
    window = GTK_WINDOW (widget);
    /* Lists of combo boxes and of entry completions */
    if (gtk_window_get_window_type (window) == GTK_WINDOW_POPUP)
        return gtk_window_get_type_hint (window) == GDK_WINDOW_TYPE_HINT_COMBO;
    if (gtk_window_get_window_type (window) != GTK_WINDOW_TOPLEVEL ||
        gtk_window_get_decorated (window) || !gtk_window_get_skip_taskbar_hint (window))
        return FALSE;
    switch (gtk_window_get_type_hint (window))
    {
        case GDK_WINDOW_TYPE_HINT_POPUP_MENU:
        case GDK_WINDOW_TYPE_HINT_DROPDOWN_MENU:
        case GDK_WINDOW_TYPE_HINT_UTILITY:
            return TRUE;
        default:
            return FALSE;
    }
}

static gboolean
menu_mapped (GSignalInvocationHint *hint, guint n, const GValue *values, gpointer data)
{
    GtkWidget *widget = g_value_get_object (&values[0]);
    GdkDisplay *display;
    gboolean is_menu = GTK_IS_MENU (widget);

    if (!is_menu && !is_popup_window (widget))
        return TRUE;
    /* A torn-off menu is an ordinary window */
    if (is_menu && gtk_window_get_window_type (GTK_WINDOW (gtk_widget_get_toplevel (widget))) != GTK_WINDOW_POPUP)
        return TRUE;
    display = gtk_widget_get_display (widget);
    if (!GDK_IS_X11_DISPLAY (display) || display != gdk_display_get_default ())
        return TRUE;
    pointer = gdk_seat_get_pointer (gdk_display_get_default_seat (display));
    if (pointer == NULL || !open_connection (display))
        return TRUE;

    if (menus == NULL && active_popup () == NULL)
        set_opener (find_opener (widget));
    if (is_menu && g_list_find (menus, widget) == NULL)
        menus = g_list_prepend (menus, widget);
    if (!is_menu && g_list_find (popups, widget) == NULL)
    {
        popups = g_list_prepend (popups, widget);
        gdk_window_add_filter (gtk_widget_get_window (widget), popup_filter, NULL);
    }
    schedule ();
    return TRUE;
}

/* Where the popup windows grab the pointer, or grab it again */
static gboolean
popup_event (GSignalInvocationHint *hint, guint n, const GValue *values, gpointer data)
{
    if (popups != NULL && g_list_find (popups, g_value_get_object (&values[0])) != NULL)
        schedule ();
    return TRUE;
}

static gboolean
release_if_closed (gpointer data)
{
    if (menus == NULL && active_popup () == NULL)
        release_buttons ();
    return G_SOURCE_REMOVE;
}

static gboolean
menu_unmapped (GSignalInvocationHint *hint, guint n, const GValue *values, gpointer data)
{
    GtkWidget *widget = g_value_get_object (&values[0]);

    if (g_list_find (menus, widget) != NULL)
        menus = g_list_remove (menus, widget);
    else if (g_list_find (popups, widget) != NULL)
    {
        popups = g_list_remove (popups, widget);
        g_object_set_data (G_OBJECT (widget), ACTIVE, NULL);
        gdk_window_remove_filter (gtk_widget_get_window (widget), popup_filter, NULL);
    }
    else
        return TRUE;

    /* Later, because handle_press() may still hold a press */
    if (menus == NULL && active_popup () == NULL)
        g_idle_add_full (G_PRIORITY_HIGH, release_if_closed, NULL, NULL);
    else
        schedule ();
    return TRUE;
}

/*
 * Popovers are no windows of their own, they take all events of their window with
 * gtk_grab_add(). A press elsewhere in the window closes them on its release. Close
 * them on the press, and the press finds its widget as usual.
 */
/* GTK only drops the grab of a popover when its window loses the focus */
static gboolean
close_unfocused_popover (gpointer data)
{
    GtkWidget *popover = data;

    while (popover != NULL && gtk_widget_get_visible (popover))
    {
        GtkWidget *toplevel = gtk_widget_get_toplevel (popover);
        GtkWidget *owner = gtk_popover_get_relative_to (GTK_POPOVER (popover));

        if (!GTK_IS_WINDOW (toplevel) || gtk_window_is_active (GTK_WINDOW (toplevel)))
            break;
        gtk_popover_popdown (GTK_POPOVER (popover));
        popover = owner ? gtk_widget_get_ancestor (owner, GTK_TYPE_POPOVER) : NULL;
    }
    return G_SOURCE_REMOVE;
}

G_GNUC_INTERNAL void
menuclick_event (GdkEvent *event)
{
    GtkWidget *grab = gtk_grab_get_current (), *widget;

    if (event->type == GDK_BUTTON_PRESS && GTK_IS_POPOVER (grab) &&
        (widget = gtk_get_event_widget (event)) != NULL &&
        gtk_widget_get_toplevel (widget) == gtk_widget_get_toplevel (grab))
    {
        while (GTK_IS_POPOVER (grab))
        {
            GtkWidget *owner = gtk_popover_get_relative_to (GTK_POPOVER (grab));
            GtkWidget *button = owner ? gtk_widget_get_ancestor (owner, GTK_TYPE_BUTTON) : NULL;

            if (widget == grab || gtk_widget_is_ancestor (widget, grab))
                break;
            /* A press on the button which opened it only closes it, as before */
            if (button != NULL && (widget == button || gtk_widget_is_ancestor (widget, button)))
                break;
            gtk_popover_popdown (GTK_POPOVER (grab));
            /* Do not wait for the animation */
            if (gtk_grab_get_current () == grab)
                gtk_widget_hide (grab);
            if (gtk_grab_get_current () == grab)
                break;
            grab = gtk_grab_get_current ();
        }
    }
    /* Menus close when another window is clicked, so popovers do too */
    if (event->type == GDK_FOCUS_CHANGE && !event->focus_change.in && GTK_IS_POPOVER (grab))
        g_idle_add_full (G_PRIORITY_DEFAULT, close_unfocused_popover,
                         g_object_ref (grab), g_object_unref);
    gtk_main_do_event (event);
}

void
menuclick_init (void)
{
    static const char *const events[] = { "map-event", "enter-notify-event", "leave-notify-event" };
    guint i;

    g_type_class_ref (GTK_TYPE_MENU);
    g_signal_add_emission_hook (g_signal_lookup ("map", GTK_TYPE_WIDGET), 0, menu_mapped, NULL, NULL);
    g_signal_add_emission_hook (g_signal_lookup ("unmap", GTK_TYPE_WIDGET), 0, menu_unmapped, NULL, NULL);
    for (i = 0; i < G_N_ELEMENTS (events); i++)
        g_signal_add_emission_hook (g_signal_lookup (events[i], GTK_TYPE_WIDGET), 0, popup_event, NULL, NULL);
}
