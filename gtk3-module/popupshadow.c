/*
 * Follow xfwm4's setting for the shadow of menus. Menus of GTK 3 draw their own
 * shadow, so the window manager cannot leave it out.
 *
 * SPDX-License-Identifier: LGPL-2.1-or-later
 */
#include <gtk/gtk.h>
#include <gdk/gdkx.h>
#include <X11/Xatom.h>

static GtkCssProvider *provider;
static Atom hint;

static void
update (void)
{
    static int last = -1;
    Display *dpy = GDK_DISPLAY_XDISPLAY (gdk_display_get_default ());
    Atom type = None;
    int format = 0;
    unsigned long n = 0, after;
    unsigned char *data = NULL;
    gboolean shadow = TRUE;

    if (XGetWindowProperty (dpy, DefaultRootWindow (dpy), hint, 0, 1, False, XA_CARDINAL,
                            &type, &format, &n, &after, &data) == Success && data != NULL)
    {
        if (type == XA_CARDINAL && format == 32 && n == 1)
            shadow = *(long *) data != 0;
        XFree (data);
    }
    if (shadow == last)
        return;
    /*
     * GTK keeps the size and the place of a menu with the width of its shadow, so
     * the shadow stays as wide as in the Fluent theme, but transparent. A thin line
     * is left as the edge of the menu.
     */
    gtk_css_provider_load_from_data (provider, shadow ? "" :
                                     ".csd.popup decoration { box-shadow: 0 1px 2px transparent, 0 3px 4px transparent,"
                                     " 0 1px 6px transparent, 0 0 0 1px rgba(0, 0, 0, 0.15); }"
                                     "popover, popover.background { box-shadow: 0 0 0 1px rgba(0, 0, 0, 0.15); }"
                                     "tooltip decoration, tooltip.csd decoration { box-shadow: none; }", -1, NULL);
    last = shadow;
}

static GdkFilterReturn
filter (GdkXEvent *xevent, GdkEvent *event, gpointer data)
{
    XEvent *e = xevent;

    if (e->type == PropertyNotify && e->xproperty.atom == hint)
        update ();
    return GDK_FILTER_CONTINUE;
}

void
popupshadow_init (void)
{
    GdkDisplay *display = gdk_display_get_default ();
    GdkWindow *root;

    if (display == NULL || !GDK_IS_X11_DISPLAY (display))
        return;
    hint = XInternAtom (GDK_DISPLAY_XDISPLAY (display), "_XFWM4_POPUP_SHADOW", False);
    provider = gtk_css_provider_new ();
    gtk_style_context_add_provider_for_screen (gdk_display_get_default_screen (display), GTK_STYLE_PROVIDER (provider),
                                               GTK_STYLE_PROVIDER_PRIORITY_USER);
    root = gdk_screen_get_root_window (gdk_display_get_default_screen (display));
    gdk_window_set_events (root, gdk_window_get_events (root) | GDK_PROPERTY_CHANGE_MASK);
    gdk_window_add_filter (root, filter, NULL);
    update ();
}
