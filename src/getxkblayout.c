#include <errno.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include <X11/XKBlib.h>
#include <X11/Xlib.h>
#include <X11/extensions/XKBrules.h>

static void fail(const char *errmsg) {
  fprintf(stderr, "getxkblayout: %s\n", errmsg);
  exit(EXIT_FAILURE);
}

int main(void) {
  Display *dpy = XOpenDisplay(NULL);
  if (dpy == NULL) {
    fail("Cannot open display");
  }

  XkbStateRec state;
  if (XkbGetState(dpy, XkbUseCoreKbd, &state) != Success) {
    XCloseDisplay(dpy);
    fail("Failed to get XKB state");
  }

  XkbRF_VarDefsRec vd = {0};
  if (!XkbRF_GetNamesProp(dpy, NULL, &vd) || vd.layout == NULL) {
    XCloseDisplay(dpy);
    fail("Failed to get XKB layout names");
  }
  XCloseDisplay(dpy);

  char *tok = strtok(vd.layout, ",");
  for (int i = 0; i < state.group && tok != NULL; i++) {
    tok = strtok(NULL, ",");
  }

  if (tok == NULL) {
    fail("Failed to match active keyboard group");
  }

  printf("%s\n", tok);
  return EXIT_SUCCESS;
}
