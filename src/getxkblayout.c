#define _POSIX_C_SOURCE 200809L

#include <errno.h>
#include <poll.h>
#include <signal.h>
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include <X11/XKBlib.h>
#include <X11/Xlib.h>
#include <X11/extensions/XKBrules.h>

static volatile sig_atomic_t running = 1;

static void handle_signal(int sig) {
  (void)sig;
  running = 0;
}

static void fail(Display *dpy, const char *errmsg) {
  if (dpy != NULL) {
    XCloseDisplay(dpy);
  }
  fprintf(stderr, "getxkblayout: %s\n", errmsg);
  exit(EXIT_FAILURE);
}

static void usage(FILE *stream) {
  fprintf(stream,
          "Usage: getxkblayout [OPTION]\n"
          "Print the active XKB keyboard layout.\n\n"
          "  -n, --now     print current layout once and exit (default)\n"
          "  -e, --event   monitor layout changes continuously\n"
          "  -h, --help    display this help and exit\n");
}

static void free_var_defs(XkbRF_VarDefsRec *vd) {
  free(vd->model);
  free(vd->layout);
  free(vd->variant);
  free(vd->options);
  memset(vd, 0, sizeof(*vd));
}

static void print_group_layout(Display *dpy, unsigned int group) {
  XkbRF_VarDefsRec vd = {0};
  if (!XkbRF_GetNamesProp(dpy, NULL, &vd) || vd.layout == NULL) {
    free_var_defs(&vd);
    fail(dpy, "Failed to get XKB layout names");
  }

  char *tok = strtok(vd.layout, ",");
  for (unsigned int i = 0; i < group && tok != NULL; i++) {
    tok = strtok(NULL, ",");
  }

  if (tok == NULL) {
    free_var_defs(&vd);
    fail(dpy, "Failed to match active keyboard group");
  }

  printf("%s\n", tok);
  fflush(stdout);
  free_var_defs(&vd);
}

int main(int argc, char *argv[]) {
  bool event_mode = false;

  for (int i = 1; i < argc; i++) {
    if (strcmp(argv[i], "-n") == 0 || strcmp(argv[i], "--now") == 0) {
      event_mode = false;
    } else if (strcmp(argv[i], "-e") == 0 || strcmp(argv[i], "--event") == 0) {
      event_mode = true;
    } else if (strcmp(argv[i], "-h") == 0 || strcmp(argv[i], "--help") == 0) {
      usage(stdout);
      return EXIT_SUCCESS;
    } else {
      fprintf(stderr, "getxkblayout: unknown option '%s'\n", argv[i]);
      usage(stderr);
      return EXIT_FAILURE;
    }
  }

  int xkb_event_base = 0;
  int xkb_error_base = 0;
  int major = XkbMajorVersion;
  int minor = XkbMinorVersion;

  Display *dpy = XkbOpenDisplay(NULL, &xkb_event_base, &xkb_error_base,
                                &major, &minor, NULL);
  if (dpy == NULL) {
    fail(NULL, "Cannot open display or XKB extension unavailable");
  }

  XkbStateRec state;
  if (XkbGetState(dpy, XkbUseCoreKbd, &state) != Success) {
    fail(dpy, "Failed to get XKB state");
  }

  /* Print initial state immediately in both modes */
  print_group_layout(dpy, state.group);

  if (!event_mode) {
    XCloseDisplay(dpy);
    return EXIT_SUCCESS;
  }

  /* Set up clean exit on SIGINT / SIGTERM without SA_RESTART */
  struct sigaction sa;
  memset(&sa, 0, sizeof(sa));
  sa.sa_handler = handle_signal;
  sigemptyset(&sa.sa_mask);
  if (sigaction(SIGINT, &sa, NULL) == -1 ||
      sigaction(SIGTERM, &sa, NULL) == -1) {
    fail(dpy, "Failed to install signal handlers");
  }

  /* Listen for group changes and layout rule reloads (e.g., setxkbmap) */
  if (!XkbSelectEvents(dpy, XkbUseCoreKbd,
                       XkbStateNotifyMask | XkbNamesNotifyMask,
                       XkbStateNotifyMask | XkbNamesNotifyMask)) {
    fail(dpy, "Failed to select XKB events");
  }
  XFlush(dpy);

  unsigned int last_group = state.group;
  struct pollfd pfd = {
      .fd = ConnectionNumber(dpy),
      .events = POLLIN,
  };

  while (running) {
    while (XPending(dpy) > 0) {
      XEvent ev;
      XNextEvent(dpy, &ev);

      if (ev.type != xkb_event_base) {
        continue;
      }

      XkbEvent *xkb_ev = (XkbEvent *)&ev;
      if (xkb_ev->any.xkb_type == XkbStateNotify &&
          (xkb_ev->state.changed & XkbGroupStateMask)) {
        if (xkb_ev->state.group != last_group) {
          last_group = xkb_ev->state.group;
          print_group_layout(dpy, last_group);
        }
      } else if (xkb_ev->any.xkb_type == XkbNamesNotify) {
        /* Handle runtime setxkbmap changes where group index might stay the same */
        if (XkbGetState(dpy, XkbUseCoreKbd, &state) == Success) {
          last_group = state.group;
          print_group_layout(dpy, last_group);
        }
      }
    }

    if (!running) {
      break;
    }

    int ret = poll(&pfd, 1, -1);
    if (ret < 0) {
      if (errno == EINTR) {
        continue;
      }
      fail(dpy, "poll failed");
    }
    if (pfd.revents & (POLLERR | POLLHUP | POLLNVAL)) {
      /* X server closed connection (e.g., logout/session end) */
      break;
    }
  }

  XCloseDisplay(dpy);
  return EXIT_SUCCESS;
}
