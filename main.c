#include "webui.h"
#include <stdio.h>
#include <string.h>

#ifndef DEV_MODE
#ifdef _WIN32
#include <windows.h>
#else
#include <unistd.h>
#endif

static void resolve_ui_dir(char *out, size_t out_size) {
  char exe_path[4096];
#ifdef _WIN32
  DWORD len = GetModuleFileNameA(NULL, exe_path, (DWORD)sizeof(exe_path));
  if (len > 0 && len < sizeof(exe_path)) {
    char *sep = strrchr(exe_path, '\\');
    char *alt = strrchr(exe_path, '/');
    if (alt != NULL && (sep == NULL || alt > sep)) {
      sep = alt;
    }
    if (sep != NULL) {
      *sep = '\0';
      snprintf(out, out_size, "%s\\ui", exe_path);
      return;
    }
  }
#else
  ssize_t len = readlink("/proc/self/exe", exe_path, sizeof(exe_path) - 1);
  if (len > 0) {
    exe_path[len] = '\0';
    char *sep = strrchr(exe_path, '/');
    if (sep != NULL) {
      *sep = '\0';
      snprintf(out, out_size, "%s/ui", exe_path);
      return;
    }
  }
#endif
  snprintf(out, out_size, "ui");
}
#endif

// Callback triggered when JavaScript calls greet(name)
void on_greet(webui_event_t *e) {
  const char *name = webui_get_string(e);
  if (name == NULL || name[0] == '\0') {
    name = "World";
  }
  printf("Received from UI: %s\n", name);

  char reply[256];
  snprintf(reply, sizeof(reply), "Hello, %s! (from C)", name);

  // Return string back to JS await greet(...)
  webui_return_string(e, reply);
}

int main(void) {
  size_t win = webui_new_window();

  // Bind JS function "greet" to C callback "on_greet"
  webui_bind(win, "greet", on_greet);

#ifdef DEV_MODE
  // Connect to running `npm --prefix frontend run dev` server for instant HMR
  webui_show(win, "http://localhost:5173");
#else
  // Serve compiled React static bundle from <exe_dir>/ui in production
  char ui_dir[4096];
  resolve_ui_dir(ui_dir, sizeof(ui_dir));
  if (!webui_set_root_folder(win, ui_dir)) {
    fprintf(stderr, "Failed to set UI root folder: %s\n", ui_dir);
  }
  webui_show(win, "index.html");
#endif

  // Block until all windows are closed
  webui_wait();
  webui_clean();
  return 0;
}
