/* SPDX-License-Identifier: LGPL-2.1-or-later */
#include <gtk/gtk.h>
#include <string.h>

/* Antibody switches: a name listed in ANTIBODY_DISABLE, /etc/antibody/disabled or ~/.config/antibody/disabled
 * (separated by commas or lines) is turned off */
static gboolean
listed (const char *list, const char *name)
{
    gchar **words;
    gboolean found = FALSE;

    if (list == NULL)
        return FALSE;
    words = g_regex_split_simple ("[,\\n\\r]", list, 0, 0);
    for (gchar **w = words; *w != NULL && !found; w++)
        found = strcmp (g_strstrip (*w), name) == 0;
    g_strfreev (words);
    return found;
}

static gboolean
file_lists (const char *path, const char *name)
{
    gchar *text = NULL;
    gboolean found;

    if (!g_file_get_contents (path, &text, NULL, NULL))
        return FALSE;
    found = listed (text, name);
    g_free (text);
    return found;
}

G_GNUC_INTERNAL gboolean
antibody_disabled (const char *name)
{
    gchar *path = g_build_filename (g_get_user_config_dir (), "antibody", "disabled", NULL);
    gboolean off = listed (g_getenv ("ANTIBODY_DISABLE"), name) || file_lists ("/etc/antibody/disabled", name)
                   || file_lists (path, name);

    g_free (path);
    return off;
}

void corners_init (void);
void menuclick_init (void);
void menuclick_event (GdkEvent *event);
void popupshadow_init (void);
gboolean edgebuttons_event (GdkEvent *event);

static gboolean menuclick_on, edgebuttons_on;

/* GDK has one handler of events: the parts which look at them are called from here */
static void
handle_event (GdkEvent *event, gpointer data)
{
    if (edgebuttons_on && edgebuttons_event (event))
        return;
    if (menuclick_on)
        menuclick_event (event);
    else
        gtk_main_do_event (event);
}

G_MODULE_EXPORT void
gtk_module_init (gint *argc, gchar ***argv)
{
    /* each part is an antibody; XFCE_LITE_TWEAKS_DISABLE=corners,menu-click,popup-shadow,edge-buttons turns them off too */
    const char *off = g_getenv ("XFCE_LITE_TWEAKS_DISABLE");

    if ((off == NULL || strstr (off, "corners") == NULL) && !antibody_disabled ("csd-corners"))
        corners_init ();
    if ((off == NULL || strstr (off, "menu-click") == NULL) && !antibody_disabled ("menu-click-through"))
    {
        menuclick_init ();
        menuclick_on = TRUE;
    }
    if ((off == NULL || strstr (off, "edge-buttons") == NULL) && !antibody_disabled ("gtk-edge-buttons"))
        edgebuttons_on = TRUE;
    if (menuclick_on || edgebuttons_on)
        gdk_event_handler_set (handle_event, NULL, NULL);
    if ((off == NULL || strstr (off, "popup-shadow") == NULL) && !antibody_disabled ("gtk3-popup-shadow"))
        popupshadow_init ();
}
