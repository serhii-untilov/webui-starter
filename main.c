#include "webui.h"
#include <stdio.h>

// Callback triggered when JavaScript calls greet(name)
void on_greet(webui_event_t *e) {
  const char *name = webui_get_string(e);
  printf("Received from UI: %s\n", name);

  char reply[256];
  snprintf(reply, sizeof(reply), "Hello, %s! (from C)", name);

  // Return string back to JS await greet(...)
  webui_return_string(e, reply);
}

int main(void) {
  size_t win = webui_new_window();

  // Serve HTML, CSS, and JS assets from the ./ui directory
  webui_set_root_folder(win, "ui");

  // Bind JS function "greet" to C callback "on_greet"
  webui_bind(win, "greet", on_greet);

  // Open index.html in an installed browser (app window mode)
  webui_show(win, "index.html");

  // Block until all windows are closed
  webui_wait();
  webui_clean();
  return 0;
}
