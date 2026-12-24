/*
 * Clip the content of client-side decorated GTK 3 windows to the rounded bottom corners of the theme, with no light
 * fringe in the corners.
 *
 * GTK 3 rounds only the background of the window, so a widget which fills a corner sticks out of it. Clipping the
 * content to the round corner blends the edge of the clip with the edge of the light background of the window on
 * the same pixels, which leaves a light arc in the corners of a dark content such as a terminal. So the squares of
 * the bottom corners are drawn apart: the shadow of the window alone on the edge pixels, and over it the whole
 * window through the round shape. Maximized and tiled windows have no round corners in the theme and are left as
 * they are.
 *
 * Antibody csd-corners; also off with XFCE_LITE_TWEAKS_DISABLE=corners.
 *
 * SPDX-License-Identifier: LGPL-2.1-or-later
 */
#include <gtk/gtk.h>
#include <math.h>
#include <string.h>

#define PROBE 64

/*
 * GTK does not tell the radius of each corner. Let the theme draw the background
 * of a small window and measure the area which is missing in the corners.
 */
static void
bottom_radii (GtkStyleContext *context, double *left, double *right)
{
    cairo_surface_t *surface = cairo_image_surface_create (CAIRO_FORMAT_A8, 2 * PROBE, 2 * PROBE);
    cairo_t *cr = cairo_create (surface);
    const guchar *data, *row;
    double missing[2] = { 0, 0 };
    int stride, full, x, y;

    gtk_render_background (context, cr, 0, 0, 2 * PROBE, 2 * PROBE);
    cairo_destroy (cr);
    cairo_surface_flush (surface);
    data = cairo_image_surface_get_data (surface);
    stride = cairo_image_surface_get_stride (surface);
    full = data[PROBE * stride + PROBE];

    if (full > 0)
        for (y = PROBE; y < 2 * PROBE; y++)
            for (x = 0, row = data + y * stride; x < 2 * PROBE; x++)
                missing[x / PROBE] += 1.0 - MIN (row[x], full) / (double) full;
    cairo_surface_destroy (surface);

    /* the measure is a little too large, from the antialiased edge; radii of themes are whole pixels */
    *left = round (sqrt (missing[0] / (1 - G_PI_4)));
    *right = round (sqrt (missing[1] / (1 - G_PI_4)));
}

/* The bottom corners of the border box of the window, in the coordinates of WINDOW; FALSE if nothing is rounded */
typedef struct { double left, right, bottom, bl, br; } Corners;

static gboolean
get_corners (GtkWidget *window, GtkWidget *child, Corners *c)
{
    GtkStyleContext *context = gtk_widget_get_style_context (window);
    GtkAllocation a;
    GtkBorder border;
    int x, y;

    if (!gtk_style_context_has_class (context, "csd") ||
        gtk_window_is_maximized (GTK_WINDOW (window)))
        return FALSE;
    bottom_radii (context, &c->bl, &c->br);
    if (c->bl < 1 && c->br < 1)
        return FALSE;
    gtk_widget_get_allocation (child, &a);
    gtk_widget_translate_coordinates (child, window, 0, 0, &x, &y);
    gtk_style_context_get_border (context, gtk_style_context_get_state (context), &border);
    c->left = x - border.left;
    c->right = x + a.width + border.right;
    c->bottom = y + a.height + border.bottom;
    return TRUE;
}

/* The square of one bottom corner, with its center (CX, CY) and radius R; SX is -1 on the left, 1 on the right */
static void
add_square (cairo_t *cr, double cx, double cy, double r, int sx)
{
    double x0 = floor (sx < 0 ? cx - r : cx), x1 = ceil (sx < 0 ? cx : cx + r);

    cairo_rectangle (cr, x0, floor (cy), x1 - x0, ceil (cy + r) - floor (cy));
}

/* The pixels of one rounded corner which are not wholly inside it, as squares */
static void
add_edge (cairo_t *cr, double cx, double cy, double r, int sx)
{
    int x0 = (int) floor (sx < 0 ? cx - r : cx), x1 = (int) ceil (sx < 0 ? cx : cx + r);
    int y1 = (int) ceil (cy + r), px, py;

    for (py = (int) floor (cy); py < y1; py++)
        for (px = x0; px < x1; px++) {
            /* a pixel which is not wholly inside the circle: the background of the window is antialiased there */
            double fx = MAX (fabs (px - cx), fabs (px + 1 - cx)), fy = MAX (fabs (py - cy), fabs (py + 1 - cy));

            if (fx * fx + fy * fy > r * r)
                cairo_rectangle (cr, px, py, 1, 1);
        }
}

/* The round shape of the window: its border box, with the round bottom corners */
static void
add_shape (cairo_t *cr, const Corners *c)
{
    cairo_move_to (cr, c->left, -1);
    cairo_line_to (cr, c->right, -1);
    cairo_arc (cr, c->right - c->br, c->bottom - c->br, c->br, 0, G_PI_2);
    cairo_arc (cr, c->left + c->bl, c->bottom - c->bl, c->bl, G_PI_2, G_PI);
    cairo_close_path (cr);
}

static void
add_squares (cairo_t *cr, const Corners *c)
{
    if (c->bl >= 1)
        add_square (cr, c->left + c->bl, c->bottom - c->bl, c->bl, -1);
    if (c->br >= 1)
        add_square (cr, c->right - c->br, c->bottom - c->br, c->br, 1);
}

static gboolean hide_content;
static gboolean window_draw (GtkWidget *window, cairo_t *cr, gpointer data);

static void
draw_window (GtkWidget *window, cairo_t *cr)
{
    gboolean handled;

    g_signal_handlers_block_by_func (window, window_draw, NULL);
    g_signal_emit_by_name (window, "draw", cr, &handled);
    g_signal_handlers_unblock_by_func (window, window_draw, NULL);
}

/*
 * The window is drawn as usual, but for the squares of the bottom corners. In those, the window is drawn twice: once
 * without its content and without its background on the edge pixels of the round corners, which leaves its shadow
 * there; and once whole, which is put on the first through the round shape. So the content is blended once with the
 * shadow on the edge pixels, as if the window were round, and a translucent content stays as it is drawn.
 */
static gboolean
window_draw (GtkWidget *window, cairo_t *cr, gpointer data)
{
    GtkWidget *child = gtk_bin_get_child (GTK_BIN (window));
    cairo_pattern_t *shadow, *whole;
    Corners c;

    if (child == NULL || !get_corners (window, child, &c))
        return FALSE;

    /* everything but the squares of the corners */
    cairo_save (cr);
    cairo_set_antialias (cr, CAIRO_ANTIALIAS_NONE);
    cairo_set_fill_rule (cr, CAIRO_FILL_RULE_EVEN_ODD);
    cairo_rectangle (cr, -1, -1, gtk_widget_get_allocated_width (window) + 2, gtk_widget_get_allocated_height (window) + 2);
    add_squares (cr, &c);
    cairo_clip (cr);
    draw_window (window, cr);
    cairo_restore (cr);

    /* the squares of the corners */
    cairo_save (cr);
    cairo_set_antialias (cr, CAIRO_ANTIALIAS_NONE);
    add_squares (cr, &c);
    cairo_clip (cr);

    cairo_push_group (cr);
    cairo_save (cr);
    cairo_set_fill_rule (cr, CAIRO_FILL_RULE_EVEN_ODD);
    cairo_rectangle (cr, -1, -1, gtk_widget_get_allocated_width (window) + 2, gtk_widget_get_allocated_height (window) + 2);
    if (c.bl >= 1)
        add_edge (cr, c.left + c.bl, c.bottom - c.bl, c.bl, -1);
    if (c.br >= 1)
        add_edge (cr, c.right - c.br, c.bottom - c.br, c.br, 1);
    cairo_clip (cr);
    hide_content = TRUE;
    draw_window (window, cr);
    hide_content = FALSE;
    cairo_restore (cr);
    shadow = cairo_pop_group (cr);

    cairo_push_group (cr);
    draw_window (window, cr);
    whole = cairo_pop_group (cr);

    /* both replace what the squares held: GTK may keep the drawing of an earlier frame there */
    cairo_set_operator (cr, CAIRO_OPERATOR_SOURCE);
    cairo_set_source (cr, shadow);
    cairo_paint (cr);
    cairo_set_antialias (cr, CAIRO_ANTIALIAS_DEFAULT);
    cairo_set_source (cr, whole);
    add_shape (cr, &c);
    cairo_fill (cr);
    cairo_restore (cr);

    cairo_pattern_destroy (shadow);
    cairo_pattern_destroy (whole);
    return TRUE;
}

/* the content is left out of the drawing of the shadow of the corners */
static gboolean
content_draw (GtkWidget *child, cairo_t *cr, gpointer data)
{
    return hide_content;
}

static gboolean
window_mapped (GSignalInvocationHint *hint, guint n, const GValue *values, gpointer data)
{
    GtkWidget *widget = g_value_get_object (&values[0]);
    GtkWidget *child;

    if (GTK_IS_WINDOW (widget) &&
        gtk_window_get_window_type (GTK_WINDOW (widget)) == GTK_WINDOW_TOPLEVEL &&
        (child = gtk_bin_get_child (GTK_BIN (widget))) != NULL)
    {
        g_signal_handlers_disconnect_by_func (child, content_draw, NULL);
        g_signal_connect (child, "draw", G_CALLBACK (content_draw), NULL);
        g_signal_handlers_disconnect_by_func (widget, window_draw, NULL);
        g_signal_connect (widget, "draw", G_CALLBACK (window_draw), NULL);
    }
    return TRUE;
}

void
corners_init (void)
{
    g_type_class_ref (GTK_TYPE_WINDOW);
    g_signal_add_emission_hook (g_signal_lookup ("map", GTK_TYPE_WIDGET), 0,
                                window_mapped, NULL, NULL);
}
