/*
 * Antibody status-item-width: the width of each item of the notification area (system tray, indicators,
 * notifications, volume, power) on a horizontal panel, as set in the panel preferences
 * (/panels/panel-N/status-item-width of the xfce4-panel channel, in pixels; 32 when it is not set, as in
 * Windows). 0 keeps the items square (the width is the height of the row), as without this antibody. Vertical panels and deskbars keep
 * square items.
 *
 * A plugin calls antibody_status_width_watch once, with a function that sizes it again, and
 * antibody_status_width when it sizes itself. Turned off by naming status-item-width in ANTIBODY_DISABLE,
 * /etc/antibody/disabled or ~/.config/antibody/disabled.
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */
#ifndef ANTIBODY_STATUS_WIDTH_H
#define ANTIBODY_STATUS_WIDTH_H

#include <string.h>
#include <glib.h>
#include <gtk/gtk.h>
#include <libxfce4panel/libxfce4panel.h>
#include <xfconf/xfconf.h>

#define ANTIBODY_STATUS_WIDTH_KEY "antibody-status-width"
#define ANTIBODY_STATUS_WIDTH_DEFAULT 32

typedef struct
{
  XfcePanelPlugin *plugin;
  XfconfChannel   *channel;
  gint             width;
  void           (*changed) (XfcePanelPlugin *plugin, gpointer data);
  gpointer         data;
} AntibodyStatusWidth;

static G_GNUC_UNUSED gboolean
antibody_status_width_disabled (void)
{
  static gint disabled = -1;

  if (disabled < 0)
    {
      GString *all = g_string_new (g_getenv ("ANTIBODY_DISABLE"));
      gchar   *files[2] = { g_strdup ("/etc/antibody/disabled"),
                            g_build_filename (g_get_user_config_dir (), "antibody", "disabled", NULL) };
      gchar  **names;
      gint     i;

      for (i = 0; i < 2; i++)
        {
          gchar *text;
          if (g_file_get_contents (files[i], &text, NULL, NULL))
            {
              g_string_append_printf (all, ",%s", text);
              g_free (text);
            }
          g_free (files[i]);
        }
      g_strdelimit (all->str, "\n", ',');
      names = g_strsplit (all->str, ",", -1);
      disabled = 0;
      for (i = 0; names[i] != NULL; i++)
        if (g_strcmp0 (g_strstrip (names[i]), "status-item-width") == 0)
          disabled = 1;
      g_strfreev (names);
      g_string_free (all, TRUE);
    }
  return disabled == 1;
}

/* The setting of the panel that holds the plugin; 32 when not set, 0 when the panel is not found. /panels is read as the panel
 * reads it: a list of panel ids, or (older configurations) the number of panels, numbered from 0 */
static G_GNUC_UNUSED gint
antibody_status_width_read (AntibodyStatusWidth *w)
{
  gint       id = xfce_panel_plugin_get_unique_id (w->plugin);
  GValue     panels = G_VALUE_INIT;
  GPtrArray *list = NULL;
  guint      n_panels, i, j;
  gint       width = 0;
  gboolean   found = FALSE;

  if (!xfconf_channel_get_property (w->channel, "/panels", &panels))
    return 0;
  if (G_VALUE_HOLDS_UINT (&panels))
    n_panels = g_value_get_uint (&panels);
  else if (G_VALUE_HOLDS (&panels, G_TYPE_PTR_ARRAY))
    {
      list = g_value_get_boxed (&panels);
      n_panels = list->len;
    }
  else
    n_panels = 0;

  for (i = 0; i < n_panels && !found; i++)
    {
      gint       panel = list != NULL ? g_value_get_int (g_ptr_array_index (list, i)) : (gint) i;
      gchar     *property = g_strdup_printf ("/panels/panel-%d/plugin-ids", panel);
      GPtrArray *ids = xfconf_channel_get_arrayv (w->channel, property);

      g_free (property);
      if (ids == NULL)
        continue;
      for (j = 0; j < ids->len; j++)
        if (g_value_get_int (g_ptr_array_index (ids, j)) == id)
          {
            property = g_strdup_printf ("/panels/panel-%d/status-item-width", panel);
            width = (gint) xfconf_channel_get_uint (w->channel, property, ANTIBODY_STATUS_WIDTH_DEFAULT);
            g_free (property);
            found = TRUE;
            break;
          }
      xfconf_array_free (ids);
    }
  g_value_unset (&panels);
  return CLAMP (width, 0, 256);
}

static G_GNUC_UNUSED void
antibody_status_width_property_changed (XfconfChannel       *channel,
                                        const gchar         *property,
                                        const GValue        *value,
                                        AntibodyStatusWidth *w)
{
  gint width;

  if (!g_str_equal (property, "/panels")
      && !g_str_has_suffix (property, "/status-item-width")
      && !g_str_has_suffix (property, "/plugin-ids"))
    return;
  width = antibody_status_width_read (w);
  if (width != w->width)
    {
      w->width = width;
      if (w->changed != NULL)
        w->changed (w->plugin, w->data);
    }
}

static G_GNUC_UNUSED void
antibody_status_width_free (gpointer data)
{
  AntibodyStatusWidth *w = data;

  g_signal_handlers_disconnect_by_data (w->channel, w);
  g_object_unref (w->channel);
  g_free (w);
}

/* Starts following the setting; `changed` is called after it changes */
static G_GNUC_UNUSED void
antibody_status_width_watch (XfcePanelPlugin *plugin,
                             void           (*changed) (XfcePanelPlugin *plugin, gpointer data),
                             gpointer         data)
{
  AntibodyStatusWidth *w;
  GError              *error = NULL;

  if (antibody_status_width_disabled ()
      || g_object_get_data (G_OBJECT (plugin), ANTIBODY_STATUS_WIDTH_KEY) != NULL)
    return;
  if (!xfconf_init (&error))
    {
      g_warning ("status-item-width: %s", error->message);
      g_error_free (error);
      return;
    }
  w = g_new0 (AntibodyStatusWidth, 1);
  w->plugin = plugin;
  w->channel = g_object_ref (xfconf_channel_get ("xfce4-panel"));
  w->changed = changed;
  w->data = data;
  w->width = antibody_status_width_read (w);
  g_signal_connect (w->channel, "property-changed",
                    G_CALLBACK (antibody_status_width_property_changed), w);
  g_object_set_data_full (G_OBJECT (plugin), ANTIBODY_STATUS_WIDTH_KEY, w, antibody_status_width_free);
}

/* The width of one item on this plugin's panel, or 0 to keep the items square */
static G_GNUC_UNUSED gint
antibody_status_width (XfcePanelPlugin *plugin)
{
  AntibodyStatusWidth *w = g_object_get_data (G_OBJECT (plugin), ANTIBODY_STATUS_WIDTH_KEY);

  if (w == NULL || xfce_panel_plugin_get_mode (plugin) != XFCE_PANEL_PLUGIN_MODE_HORIZONTAL)
    return 0;
  return w->width;
}

/* With an item width, a button of the item has no padding at its sides, so that its icon is exactly in the
 * middle: the padding of the panel buttons of a theme is not always the same on both sides */
static G_GNUC_UNUSED void
antibody_status_width_center (GtkWidget *button,
                              gboolean   on)
{
  GtkCssProvider *provider = g_object_get_data (G_OBJECT (button), "antibody-status-width-css");
  gboolean        added = GPOINTER_TO_INT (g_object_get_data (G_OBJECT (button), "antibody-status-width-on"));

  if (on == added)
    return;
  if (provider == NULL)
    {
      provider = gtk_css_provider_new ();
      gtk_css_provider_load_from_data (provider, "* { padding-left: 0; padding-right: 0; }", -1, NULL);
      g_object_set_data_full (G_OBJECT (button), "antibody-status-width-css", provider, g_object_unref);
    }
  if (on)
    gtk_style_context_add_provider (gtk_widget_get_style_context (button), GTK_STYLE_PROVIDER (provider),
                                    GTK_STYLE_PROVIDER_PRIORITY_APPLICATION + 1);
  else
    gtk_style_context_remove_provider (gtk_widget_get_style_context (button), GTK_STYLE_PROVIDER (provider));
  g_object_set_data (G_OBJECT (button), "antibody-status-width-on", GINT_TO_POINTER (on));
}

#endif /* ANTIBODY_STATUS_WIDTH_H */
