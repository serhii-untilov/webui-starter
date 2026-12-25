#include "webui.h"
#include <stdio.h>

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
  // Serve compiled React static bundle from ./ui in production
  webui_set_root_folder(win, "ui");
  webui_show(win, "index.html");
#endif

  // Block until all windows are closed
  webui_wait();
  webui_clean();
  return 0;
}
