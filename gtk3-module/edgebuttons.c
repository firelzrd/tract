/*
 * The buttons of a header bar are pressed between them, and from the edge of the screen
 * when the window is maximized.
 *
 * A window manager puts the buttons of a maximized window in the corner and against the
 * top edge of the screen, so that the pointer thrown there, wherever it was, hits them: a
 * click in the top right corner closes the window. A window which draws its own title bar
 * (a header bar) keeps its padding when maximized, and a press there does nothing; nor
 * does a press in the padding between two of its buttons, maximized or not. Here, in such
 * a window, a press of the first button in the padding between two buttons of the title
 * bar goes to the nearer one. When maximized, a press above one of them, up to the top
 * edge, goes to it too, and the outermost button on the right side of the window reaches
 * the right edge and the corner, the outermost on the left side the left edge and the
 * corner. The buttons are all those of the title bar: the window buttons (close, maximize,
 * minimize, where the button layout puts them) and those the application put there; the
 * button in the corner is the one outermost there. A press counts only where it finds
 * nothing but the boxes around the buttons (and separators), and a button reaches only over such boxes: no
 * other widget ever loses a press. The pointer there shows the button as hovered; a press
 * shows it as pressed, and clicks it if it ends in the same place. The title bar may be
 * the one GTK draws itself for a window which set none (with GTK_CSD=1, for one).
 *
 * SPDX-License-Identifier: LGPL-2.1-or-later
 */
#include <gtk/gtk.h>

typedef struct { GtkWidget *button, *bar; GdkRectangle r; } Button;

/*
 * The part of a widget which takes a press, in the window's coordinates: its allocation
 * without its CSS margin (a GTK 3 button takes no press in its margin, though it is
 * allocated there).
 */
static gboolean
border_box (GtkWidget *widget, GtkWidget *top, GdkRectangle *r)
{
    GtkStyleContext *style = gtk_widget_get_style_context (widget);
    GtkBorder m;

    if (!gtk_widget_translate_coordinates (widget, top, 0, 0, &r->x, &r->y))
        return FALSE;
    r->width = gtk_widget_get_allocated_width (widget);
    r->height = gtk_widget_get_allocated_height (widget);
    gtk_style_context_get_margin (style, gtk_style_context_get_state (style), &m);
    r->x += m.left;
    r->y += m.top;
    r->width -= m.left + m.right;
    r->height -= m.top + m.bottom;
    return r->width > 0 && r->height > 0;
}

static GtkWidget *pressed;  /* the button a press outside it went to */

typedef struct { GtkWidget *top, *bar; GArray *found; GPtrArray *bars; } Collect;

/* the buttons of a header bar */
static void
collect_in_bar (GtkWidget *widget, gpointer data)
{
    Collect *c = data;

    if (!gtk_widget_get_mapped (widget))
        return;
    if (GTK_IS_BUTTON (widget))
    {
        Button e = { widget, c->bar, { 0, 0, 0, 0 } };

        if (gtk_widget_is_sensitive (widget) && border_box (widget, c->top, &e.r))
            g_array_append_val (c->found, e);
        return;
    }
    if (GTK_IS_CONTAINER (widget))
        gtk_container_forall (GTK_CONTAINER (widget), collect_in_bar, data);
}

/*
 * The header bars which hold window buttons (style class titlebutton), and their buttons:
 * the title bar the application set, and the one GTK makes itself when it draws the title
 * bar of a window which set none (with GTK_CSD=1, for one).
 */
static void collect (GtkWidget *widget, gpointer data);

static void
collect_titlebar (GtkWidget *widget, gpointer data)
{
    Collect *c = data;

    if (widget != gtk_bin_get_child (GTK_BIN (c->top)))
        collect (widget, data);
}

static void
collect (GtkWidget *widget, gpointer data)
{
    Collect *c = data;

    if (!gtk_widget_get_mapped (widget))
        return;
    if (GTK_IS_BUTTON (widget))
    {
        GtkWidget *bar;

        if (!gtk_style_context_has_class (gtk_widget_get_style_context (widget), "titlebutton"))
            return;
        bar = gtk_widget_get_ancestor (widget, GTK_TYPE_HEADER_BAR);
        if (bar == NULL)
            bar = gtk_widget_get_parent (widget);
        if (bar != NULL && !g_ptr_array_find (c->bars, bar, NULL))
        {
            g_ptr_array_add (c->bars, bar);
            c->bar = bar;
            collect_in_bar (bar, c);
        }
        return;
    }
    if (GTK_IS_CONTAINER (widget))
        gtk_container_forall (GTK_CONTAINER (widget), collect, data);
}

typedef struct { GtkWidget *top, *found; int x, y; } Pick;

/* the deepest mapped widget at x, y of the window, as gtk_widget_pick does in GTK 4 */
static void
pick_in (GtkWidget *widget, gpointer data)
{
    Pick *p = data;
    GdkRectangle r;

    if (!gtk_widget_get_mapped (widget) || !gtk_widget_get_child_visible (widget) ||
        !border_box (widget, p->top, &r))
        return;
    if (p->x < r.x || p->x >= r.x + r.width || p->y < r.y || p->y >= r.y + r.height)
        return;
    p->found = widget;
    if (GTK_IS_CONTAINER (widget))
        gtk_container_forall (GTK_CONTAINER (widget), pick_in, data);
}

/* TRUE if a press at x, y finds only boxes around the buttons: it takes no other widget */
static gboolean
free_at (GtkWidget *top, GArray *found, int x, int y)
{
    Pick p = { top, top, x, y };
    guint i;

    gtk_container_forall (GTK_CONTAINER (top), pick_in, &p);
    if (p.found == top || GTK_IS_SEPARATOR (p.found))   /* a separator is only drawn */
        return TRUE;
    for (i = 0; i < found->len; i++)
        if (gtk_widget_is_ancestor (g_array_index (found, Button, i).button, p.found))
            return TRUE;
    return FALSE;
}

/* the same for every pixel from x0 to x1 on the row at y */
static gboolean
free_row (GtkWidget *top, GArray *found, int x0, int x1, int y)
{
    int x;

    for (x = x0; x < x1; x++)
        if (!free_at (top, found, x, y))
            return FALSE;
    return TRUE;
}

/* the same for every pixel from y0 to y1 in the column at x */
static gboolean
free_column (GtkWidget *top, GArray *found, int x, int y0, int y1)
{
    int y;

    for (y = y0; y < y1; y++)
        if (!free_at (top, found, x, y))
            return FALSE;
    return TRUE;
}

static int
compare (gconstpointer a, gconstpointer b)
{
    const Button *ea = a, *eb = b;

    if (ea->bar != eb->bar)
        return ea->bar < eb->bar ? -1 : 1;
    return ea->r.x - eb->r.x;
}

/* TRUE if a and b are side by side in one header bar */
static gboolean
side_by_side (const Button *a, const Button *b)
{
    return a->bar == b->bar && a->r.y < b->r.y + b->r.height && b->r.y < a->r.y + a->r.height;
}

/* A wider gap between two buttons is not padding, but room to take the window by: it belongs to none of them */
#define MAX_GAP 16

/* The button of the title bar which a press at x, y of the window, outside every button, reaches, or NULL */
static GtkWidget *
button_at (GtkWidget *top, int x, int y, gboolean maximized)
{
    Collect c = { top, NULL, g_array_new (FALSE, FALSE, sizeof (Button)), g_ptr_array_new () };
    GArray *found = c.found;
    GtkWidget *result = NULL;
    int width = gtk_widget_get_allocated_width (top);
    guint i;

    /* in the title bar, not in the content (the child of the window): this is looked at on
     * every motion of the pointer */
    gtk_container_forall (GTK_CONTAINER (top), collect_titlebar, &c);
    /* only header bars with the window buttons; and not on a button or another widget */
    if (found->len == 0 || !free_at (top, found, x, y))
        goto out;
    g_array_sort (found, compare);

    for (i = 0; i < found->len; i++)
    {
        Button *e = &g_array_index (found, Button, i);
        Button *prev = i > 0 ? &g_array_index (found, Button, i - 1) : NULL;
        Button *next = i + 1 < found->len ? &g_array_index (found, Button, i + 1) : NULL;
        int right_edge = e->r.x + e->r.width, middle = e->r.y + e->r.height / 2;
        int center = e->r.x + e->r.width / 2;
        int left, right, upper;

        if (prev != NULL && !side_by_side (prev, e))
            prev = NULL;
        if (next != NULL && !side_by_side (e, next))
            next = NULL;
        /* quick: the press must be on the row of the button, or above it when maximized */
        if (y >= e->r.y + e->r.height || (!maximized && y < e->r.y))
            continue;

        /* sideways: half way to a near neighbour with only boxes between; when maximized, to the
         * edge of the screen on the side of the window the button is on, with only boxes
         * between (no other button, so the outermost one); else not beyond the button */
        if (prev != NULL && e->r.x - prev->r.x - prev->r.width <= MAX_GAP && free_row (top, found, prev->r.x + prev->r.width, e->r.x, middle))
            left = (prev->r.x + prev->r.width + e->r.x) / 2;
        else if (maximized && center < width / 2 && free_row (top, found, 0, e->r.x, middle))
            left = 0;
        else
            left = e->r.x;
        if (next != NULL && next->r.x - right_edge <= MAX_GAP && free_row (top, found, right_edge, next->r.x, middle))
            right = (right_edge + next->r.x) / 2;
        else if (maximized && center >= width / 2 && free_row (top, found, right_edge, width, middle))
            right = width;
        else
            right = right_edge;
        if (x < left || x >= right)
            continue;

        /* upwards: when maximized, to the top edge of the screen over only boxes */
        upper = e->r.y;
        if (maximized && y < upper && free_column (top, found, x, y, upper))
            upper = 0;
        if (y >= upper)
        {
            result = e->button;
            break;
        }
    }

out:
    g_array_unref (found);
    g_ptr_array_unref (c.bars);
    return result;
}

/* The window which draws its own title bar that gets the event at x_root, y_root, and the place in it */
static GtkWidget *
window_of (GdkWindow *window, double x_root, double y_root, int *x, int *y, gboolean *maximized)
{
    GtkWidget *widget = NULL, *top;
    GdkWindow *gdk_top;
    int ox, oy;

    if (window == NULL)
        return NULL;
    gdk_window_get_user_data (window, (gpointer *) &widget);
    if (widget == NULL)
        return NULL;
    top = gtk_widget_get_toplevel (widget);
    if (!GTK_IS_WINDOW (top) || (gdk_top = gtk_widget_get_window (top)) == NULL ||
        (gdk_window_get_state (gdk_top) & GDK_WINDOW_STATE_FULLSCREEN))
        return NULL;
    *maximized = (gdk_window_get_state (gdk_top) & GDK_WINDOW_STATE_MAXIMIZED) != 0;
    gdk_window_get_origin (gdk_top, &ox, &oy);
    *x = (int) x_root - ox;
    *y = (int) y_root - oy;
    return top;
}

static GtkWidget *hovered;  /* the button shown as hovered from outside it */

/* Show the button b as hovered, for the pointer outside it; NULL: none. The pointer on it: it does that itself */
static void
hover (GtkWidget *b, GtkWidget *under_pointer_top, int x, int y)
{
    if (b == hovered)
        return;
    if (hovered != NULL)
    {
        GdkRectangle r;
        gboolean on_it = under_pointer_top != NULL && border_box (hovered, under_pointer_top, &r) &&
                         x >= r.x && x < r.x + r.width && y >= r.y && y < r.y + r.height;

        if (!on_it)
            gtk_widget_unset_state_flags (hovered, GTK_STATE_FLAG_PRELIGHT);
        g_clear_object (&hovered);
    }
    if (b != NULL)
    {
        hovered = g_object_ref (b);
        gtk_widget_set_state_flags (b, GTK_STATE_FLAG_PRELIGHT, FALSE);
    }
}

static void
release (void)
{
    if (pressed != NULL)
    {
        gtk_widget_unset_state_flags (pressed, GTK_STATE_FLAG_ACTIVE);
        g_clear_object (&pressed);
    }
}

/* TRUE if the event was taken */
G_GNUC_INTERNAL gboolean
edgebuttons_event (GdkEvent *event)
{
    GtkWidget *top, *button;
    gboolean maximized;
    int x, y;

    switch (event->type)
    {
    case GDK_BUTTON_PRESS:
        if (event->button.button != GDK_BUTTON_PRIMARY)
            return FALSE;
        if ((top = window_of (event->button.window, event->button.x_root, event->button.y_root,
                              &x, &y, &maximized)) == NULL ||
            (button = button_at (top, x, y, maximized)) == NULL)
            return FALSE;
        release ();
        pressed = g_object_ref (button);
        gtk_widget_set_state_flags (button, GTK_STATE_FLAG_ACTIVE, FALSE);
        return TRUE;
    case GDK_2BUTTON_PRESS:
    case GDK_3BUTTON_PRESS:
        return pressed != NULL && event->button.button == GDK_BUTTON_PRIMARY;
    case GDK_BUTTON_RELEASE:
        if (pressed == NULL || event->button.button != GDK_BUTTON_PRIMARY)
            return FALSE;
        button = g_object_ref (pressed);
        release ();
        if ((top = window_of (event->button.window, event->button.x_root, event->button.y_root,
                              &x, &y, &maximized)) != NULL &&
            button_at (top, x, y, maximized) == button)
            gtk_button_clicked (GTK_BUTTON (button));
        g_object_unref (button);
        return TRUE;
    case GDK_MOTION_NOTIFY:
        /* hovered from outside it, as it is pressed from there; not while a button is held */
        if (event->motion.state & (GDK_BUTTON1_MASK | GDK_BUTTON2_MASK | GDK_BUTTON3_MASK))
            return FALSE;
        top = window_of (event->motion.window, event->motion.x_root, event->motion.y_root, &x, &y, &maximized);
        hover (top != NULL ? button_at (top, x, y, maximized) : NULL, top, x, y);
        return FALSE;
    case GDK_LEAVE_NOTIFY:
        if (hovered != NULL && event->crossing.detail != GDK_NOTIFY_INFERIOR)
        {
            top = window_of (event->crossing.window, event->crossing.x_root, event->crossing.y_root,
                             &x, &y, &maximized);
            if (top == NULL || gtk_widget_get_toplevel (hovered) == top)
                hover (NULL, top, x, y);
        }
        return FALSE;
    default:
        return FALSE;
    }
}
