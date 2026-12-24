/*
 * Antibody chromium-wheel-first-step, loaded with LD_PRELOAD into Chromium-based browsers (Brave, Chromium, Chrome).
 *
 * After the pointer came into the browser from another window, the first wheel step did nothing. Chromium counts
 * the wheel by the change of the scroll valuators of the device (XInput 2.1), not by the buttons 4 and 5. When
 * the pointer enters a window it forgets the last value (InvalidateScrollClasses in
 * ui/platform/x11/x11_event_source.cc), and the next motion event of the wheel only sets the new value, so its step
 * is lost. It forgets it too when the master pointer switches to another slave device (XI_DeviceChanged,
 * SlaveSwitch): when the pointer is moved by one device and the wheel comes from another (a mouse and a tablet, or
 * XTEST), every first step after a move was lost, also inside the page. Chromium 160 asks the server for the current value at that moment instead (chromium commit ca682f9e3d,
 * "[X11] Preserve scroll valuator baseline on device setup and switch"); this does the same for older versions.
 * Right after the Enter event, it hands the browser one motion event for each pointer device with scroll
 * valuators, which carries their current values and moves nothing: the browser takes it as the new starting point,
 * and finds no step in it. Right after a switch, it hands one such event for the new device, with the values that
 * the DeviceChanged event carries: the server sends it before the event that caused the switch, so they are the
 * values before the step.
 *
 * A made event is handed over only together with the next real event, just before it and with its sequence number.
 * Given at once with the number of the Enter event, it could come after replies to later requests, and Xlib, which
 * reads the same connection, took its number for a wrapped one from the future and aborted the browser
 * ("Unknown sequence number while processing queue"; with an inactive window, at the first wheel step).
 *
 * To be retired when the browsers are built on Chromium 160 or later.
 *
 * Turned off by naming chromium-wheel-first-step in ANTIBODY_DISABLE, /etc/antibody/disabled or
 * ~/.config/antibody/disabled.
 */
#define _GNU_SOURCE
#include <dlfcn.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <xcb/xcb.h>
#include <xcb/xinput.h>

#define LIBRARY "libantibody-chromium-wheel.so"

static int listed (const char *list, const char *name)
{
	size_t n = strlen (name);
	for (const char *p = list; p && *p; ) {
		while (*p == ',' || *p == '\n' || *p == ' ' || *p == '\t' || *p == '\r') p++;
		const char *e = p;
		while (*e && *e != ',' && *e != '\n' && *e != '\r') e++;
		const char *t = e;
		while (t > p && (t[-1] == ' ' || t[-1] == '\t')) t--;
		if ((size_t) (t - p) == n && strncmp (p, name, n) == 0) return 1;
		p = e;
	}
	return 0;
}

static int file_lists (const char *path, const char *name)
{
	char buf[8192];
	FILE *f = fopen (path, "r");
	if (!f) return 0;
	size_t len = fread (buf, 1, sizeof buf - 1, f);
	fclose (f);
	buf[len] = 0;
	return listed (buf, name);
}

static int antibody_disabled (const char *name)
{
	char path[4096];
	const char *config = getenv ("XDG_CONFIG_HOME"), *home = getenv ("HOME");
	if (listed (getenv ("ANTIBODY_DISABLE"), name) || file_lists ("/etc/antibody/disabled", name)) return 1;
	if (config && *config ? snprintf (path, sizeof path, "%s/antibody/disabled", config) < (int) sizeof path
	    : home && snprintf (path, sizeof path, "%s/.config/antibody/disabled", home) < (int) sizeof path)
		return file_lists (path, name);
	return 0;
}

/* The programs that the browser starts do not need the library: it is taken out of LD_PRELOAD. */
__attribute__((constructor)) static void leave_preload (void)
{
	const char *list = getenv ("LD_PRELOAD");
	if (!list) return;
	char *copy = strdup (list), *out = calloc (1, strlen (list) + 1), *save = NULL;
	if (!copy || !out) { free (copy); free (out); return; }
	for (char *w = strtok_r (copy, " :", &save); w; w = strtok_r (NULL, " :", &save)) {
		const char *base = strrchr (w, '/');
		if (strcmp (base ? base + 1 : w, LIBRARY) == 0) continue;
		if (*out) strcat (out, " ");
		strcat (out, w);
	}
	if (*out) setenv ("LD_PRELOAD", out, 1); else unsetenv ("LD_PRELOAD");
	free (copy);
	free (out);
}

static int state = -1;                    /* -1 not known yet, -2 off, else the major opcode of XInputExtension */
static xcb_connection_t *own;             /* a connection of our own, so that the requests of the browser are not disturbed */
static xcb_connection_t *pending_for;     /* the connection whose next events are the made ones */
static xcb_generic_event_t *pending[16];
static int npending;
static xcb_generic_event_t *held;         /* the real event of `pending_for` that goes after them */

static int active (void)
{
	if (state == -1) {
		state = -2;
		if (antibody_disabled ("chromium-wheel-first-step")) return 0;
		own = xcb_connect (NULL, NULL);
		if (xcb_connection_has_error (own)) return 0;
		/* the opcode is the same for every client */
		xcb_query_extension_reply_t *r = xcb_query_extension_reply (own, xcb_query_extension (own, 15, "XInputExtension"), NULL);
		if (r && r->present) state = r->major_opcode;
		free (r);
	}
	return state >= 0;
}

/* Where the pointer was in the latest Enter or motion event of the browser: a made event moves nothing */
static struct {
	int known;
	uint8_t extension;
	uint16_t deviceid;
	xcb_window_t root, event, child;
	xcb_input_fp1616_t root_x, root_y, event_x, event_y;
	xcb_input_modifier_info_t mods;
	xcb_input_group_info_t group;
} where;

/* One motion event of the slave pointer device `sourceid` with the values of its scroll valuators in the classes
 * `c`, at the place in `where`; NULL if the device has no scroll valuators. */
static xcb_generic_event_t *still_motion (xcb_input_device_class_iterator_t c, int sourceid, uint16_t sequence,
                                          uint32_t full_sequence, xcb_timestamp_t time)
{
	int number[2] = { -1, -1 }, n = 0, top = 0;
	xcb_input_fp3232_t value[2] = { { 0, 0 }, { 0, 0 } };
	xcb_input_fp3232_t values[64] = { { 0, 0 } };
	int known[64] = { 0 };

	for (; c.rem; xcb_input_device_class_next (&c)) {
		if (c.data->type == XCB_INPUT_DEVICE_CLASS_TYPE_VALUATOR) {
			xcb_input_valuator_class_t *v = (xcb_input_valuator_class_t *) c.data;
			if (v->number < 64) { values[v->number] = v->value; known[v->number] = 1; }
		} else if (c.data->type == XCB_INPUT_DEVICE_CLASS_TYPE_SCROLL && n < 2) {
			xcb_input_scroll_class_t *s = (xcb_input_scroll_class_t *) c.data;
			if (s->number < 64) number[n++] = s->number;
		}
	}
	for (int i = 0; i < n; i++) {
		if (!known[number[i]]) return NULL;
		value[i] = values[number[i]];
		if (number[i] > top) top = number[i];
	}
	if (n == 0) return NULL;
	if (n == 2 && number[1] < number[0]) {    /* the values go in the order of the valuators */
		int t = number[0]; number[0] = number[1]; number[1] = t;
		xcb_input_fp3232_t u = value[0]; value[0] = value[1]; value[1] = u;
	}

	int mask_words = top / 32 + 1;
	size_t size = sizeof (xcb_input_motion_event_t) + 4 /* buttons */ + 4 * mask_words + sizeof (xcb_input_fp3232_t) * n;
	xcb_input_motion_event_t *m = calloc (1, size);
	if (!m) return NULL;
	m->response_type = XCB_GE_GENERIC;
	m->extension = where.extension;
	m->sequence = sequence;
	m->length = (size - 4 /* full_sequence, which is not sent */ - 32) / 4;
	m->event_type = XCB_INPUT_MOTION;
	m->deviceid = where.deviceid;
	m->time = time;
	m->root = where.root;
	m->event = where.event;
	m->child = where.child;
	m->full_sequence = full_sequence;
	m->root_x = where.root_x;
	m->root_y = where.root_y;
	m->event_x = where.event_x;
	m->event_y = where.event_y;
	m->buttons_len = 1;
	m->valuators_len = mask_words;
	m->sourceid = sourceid;
	m->mods = where.mods;
	m->group = where.group;
	uint32_t *words = (uint32_t *) (m + 1);
	words[0] = 0;                              /* no button is held */
	for (int i = 0; i < n; i++)
		words[1 + number[i] / 32] |= 1u << (number[i] % 32);
	xcb_input_fp3232_t *axes = (xcb_input_fp3232_t *) (words + 1 + mask_words);
	for (int i = 0; i < n; i++)
		axes[i] = value[i];
	return (xcb_generic_event_t *) m;
}

/* Made events wait for one connection at a time */
static int ours (xcb_connection_t *c)
{
	return (npending == 0 && held == NULL) || c == pending_for;
}

static void seen (xcb_connection_t *c, xcb_generic_event_t *event)
{
	if (event == NULL || (event->response_type & 0x7f) != XCB_GE_GENERIC || state == -2 || !active ())
		return;
	xcb_ge_generic_event_t *ge = (xcb_ge_generic_event_t *) event;
	if (ge->extension != state)
		return;
	if (ge->event_type == XCB_INPUT_MOTION) {
		xcb_input_motion_event_t *m = (xcb_input_motion_event_t *) event;
		where.known = 1; where.extension = m->extension; where.deviceid = m->deviceid;
		where.root = m->root; where.event = m->event; where.child = m->child;
		where.root_x = m->root_x; where.root_y = m->root_y; where.event_x = m->event_x; where.event_y = m->event_y;
		where.mods = m->mods; where.group = m->group;
		return;
	}
	if (ge->event_type == XCB_INPUT_DEVICE_CHANGED) {
		xcb_input_device_changed_event_t *d = (xcb_input_device_changed_event_t *) event;
		/* the master pointer, now driven by another device: in it the values before the step */
		if (d->reason != XCB_INPUT_CHANGE_REASON_SLAVE_SWITCH || !where.known || d->deviceid != where.deviceid
		    || npending == (int) (sizeof pending / sizeof *pending))
			return;
		xcb_generic_event_t *m = still_motion (xcb_input_device_changed_classes_iterator (d), d->sourceid,
		                                       d->sequence, d->full_sequence, d->time);
		if (m && ours (c)) { pending[npending++] = m; pending_for = c; } else free (m);
		return;
	}
	xcb_input_enter_event_t *enter = (xcb_input_enter_event_t *) event;
	/* the same Enter events after which Chromium forgets the values */
	if (enter->event_type != XCB_INPUT_ENTER
	    || enter->detail == XCB_INPUT_NOTIFY_DETAIL_INFERIOR || enter->mode == XCB_INPUT_NOTIFY_MODE_PASSIVE_UNGRAB)
		return;
	where.known = 1; where.extension = enter->extension; where.deviceid = enter->deviceid;
	where.root = enter->root; where.event = enter->event; where.child = enter->child;
	where.root_x = enter->root_x; where.root_y = enter->root_y; where.event_x = enter->event_x; where.event_y = enter->event_y;
	where.mods = enter->mods; where.group = enter->group;
	xcb_input_xi_query_device_reply_t *r = xcb_input_xi_query_device_reply (own, xcb_input_xi_query_device (own, XCB_INPUT_DEVICE_ALL), NULL);
	if (!r) return;
	for (xcb_input_xi_device_info_iterator_t i = xcb_input_xi_query_device_infos_iterator (r); i.rem; xcb_input_xi_device_info_next (&i)) {
		if (i.data->type != XCB_INPUT_DEVICE_TYPE_SLAVE_POINTER || npending == (int) (sizeof pending / sizeof *pending))
			continue;
		xcb_generic_event_t *m = still_motion (xcb_input_xi_device_info_classes_iterator (i.data), i.data->deviceid,
		                                       enter->sequence, enter->full_sequence, enter->time);
		if (m && ours (c)) { pending[npending++] = m; pending_for = c; } else free (m);
	}
	free (r);
}

/* The next event for `c`: a made one before the held real event, with its sequence number, then that event */
static xcb_generic_event_t *next (xcb_connection_t *c, xcb_generic_event_t *(*real) (xcb_connection_t *))
{
	xcb_generic_event_t *event;

	if (c == pending_for && held == NULL && npending > 0) {
		held = real (c);
		if (held == NULL) return NULL;
	}
	if (c == pending_for && held != NULL) {
		if (npending > 0) {
			xcb_generic_event_t *m = pending[0];
			memmove (pending, pending + 1, --npending * sizeof *pending);
			m->sequence = held->sequence;
			m->full_sequence = held->full_sequence;
			return m;
		}
		event = held;
		held = NULL;
	} else
		event = real (c);
	seen (c, event);
	return event;
}

#define WRAP(fn) \
xcb_generic_event_t *fn (xcb_connection_t *c) \
{ \
	static xcb_generic_event_t *(*real) (xcb_connection_t *); \
	if (!real) real = (xcb_generic_event_t *(*) (xcb_connection_t *)) dlsym (RTLD_NEXT, #fn); \
	return next (c, real); \
}

WRAP (xcb_poll_for_event)
WRAP (xcb_poll_for_queued_event)
WRAP (xcb_wait_for_event)
