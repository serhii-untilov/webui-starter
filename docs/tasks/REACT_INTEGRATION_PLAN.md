# React.js + Vite Integration Plan for `webui-starter`

This document outlines the step-by-step plan to replace the static vanilla `ui/` frontend in `webui-starter` with a modern **React.js + Vite** frontend while preserving pure-C backend bindings and cross-platform compilation (Linux + Windows).

---

## 1. Target Project Structure

After integration, the repository will follow this layout:

```text
webui-starter/
├── Makefile                    # Builds React bundle + Linux & Windows binaries
├── main.c                      # C backend, WebUI bindings, and dev/prod mode toggle
├── webui/                      # Cloned WebUI C library
├── frontend/                   # React.js + Vite application source
│   ├── index.html              # Includes <script src="webui.js"></script>
│   ├── package.json
│   ├── vite.config.js
│   ├── src/
│   │   ├── App.jsx
│   │   ├── main.jsx
│   │   └── webuiBridge.js      # Safe wrapper for C backend calls
│   └── dist/                   # Vite production build output (gitignored)
└── build/                      # Compiled binaries + copied frontend/dist (gitignored)
    ├── linux/
    │   ├── app
    │   └── ui/                 # Copied from frontend/dist/
    └── windows/
        ├── app.exe
        └── ui/                 # Copied from frontend/dist/
```

---

## 2. Implementation Phases

### Phase 1: Scaffold the React + Vite Frontend
1. Verify Node.js and npm are installed on your Linux development machine.
2. Scaffold a new Vite React app inside the project root:
   ```bash
   npm create vite@latest frontend -- --template react
   cd frontend
   npm install
   ```
3. Remove the legacy `ui/` folder from the root directory once existing markup/styles are migrated to `frontend/src/`.

### Phase 2: Configure Vite & WebUI Bridge Script
1. **Inject `webui.js` in `frontend/index.html`:**
   Add the virtual WebUI bridge script inside `<head>` so WebUI injects its WebSocket client at runtime:
   ```html
   <head>
     <meta charset="UTF-8" />
     <meta name="viewport" content="width=device-width, initial-scale=1.0" />
     <title>webui-starter</title>
     <script src="webui.js"></script>
   </head>
   ```
2. **Configure relative asset paths in `frontend/vite.config.js`:**
   Set `base: './'` so built assets resolve reliably regardless of how WebUI serves the root folder:
   ```javascript
   import { defineConfig } from 'vite';
   import react from '@vitejs/plugin-react';

   export default defineConfig({
     plugins: [react()],
     base: './',
   });
   ```

### Phase 3: Create a C-to-React Bridge Helper
Create `frontend/src/webuiBridge.js` to safely invoke `webui_bind()` functions and handle connection readiness:

```javascript
export async function callC(fnName, ...args) {
  if (typeof window[fnName] !== 'function') {
    throw new Error(`C function "${fnName}" is not bound on window.`);
  }
  return await window[fnName](...args);
}
```

Update `frontend/src/App.jsx` to call the existing `greet` C binding:

```jsx
import { useState } from 'react';
import { callC } from './webuiBridge';

export default function App() {
  const [name, setName] = useState('');
  const [result, setResult] = useState('');

  async function handleGreet() {
    try {
      const response = await callC('greet', name || 'World');
      setResult(response);
    } catch (err) {
      setResult(err.message);
    }
  }

  return (
    <div className="card">
      <h2>C + React Desktop App</h2>
      <input
        type="text"
        value={name}
        onChange={(e) => setName(e.target.value)}
        placeholder="Enter your name..."
      />
      <button onClick={handleGreet}>Greet from C</button>
      <div id="result">{result}</div>
    </div>
  );
}
```

### Phase 4: Support Vite Hot-Reload (HMR) in `main.c`
Update `main.c` to support both **development mode** (connecting to Vite's live dev server at `http://localhost:5173`) and **production mode** (serving compiled static files from `ui/`):

```c
#include "webui.h"
#include <stdio.h>
#include <stdlib.h>

void on_greet(webui_event_t* e) {
    const char* name = webui_get_string(e);
    char reply[256];
    snprintf(reply, sizeof(reply), "Hello, %s! (from C)", name);
    webui_return_string(e, reply);
}

int main(void) {
    size_t win = webui_new_window();
    webui_bind(win, "greet", on_greet);

#ifdef DEV_MODE
    // Connect to running `npm run dev` server for instant HMR
    webui_show(win, "http://localhost:5173");
#else
    // Serve compiled React static bundle in production
    webui_set_root_folder(win, "ui");
    webui_show(win, "index.html");
#endif

    webui_wait();
    webui_clean();
    return 0;
}
```

### Phase 5: Automate Frontend & Cross-Platform Builds in `Makefile`
Update the root `Makefile` so `make` builds the React production bundle first and copies `frontend/dist/` into `build/linux/ui` and `build/windows/ui`:

```makefile
CC_LINUX   = gcc
CC_WIN     = x86_64-w64-mingw32-gcc
CXX_WIN    = x86_64-w64-mingw32-g++

CFLAGS     = -O2 -Iwebui/include -Iwebui/src/civetweb -DNDEBUG -DNO_SSL -DUSE_WEBSOCKET -DNO_CACHING
WEBUI_SRCS = webui/src/webui.c webui/src/civetweb/civetweb.c

LDFLAGS_LINUX = -lpthread -ldl -lm
LDFLAGS_WIN   = -lws2_32 -lole32 -luser32 -lshell32 -luuid -lstdc++ -mwindows

all: frontend linux windows

frontend:
	npm --prefix frontend run build

dev-linux:
	mkdir -p build/linux
	\((CC_LINUX)\)(CFLAGS) -DDEV_MODE main.c \((WEBUI_SRCS) -o build/linux/app-dev\)(LDFLAGS_LINUX)
	./build/linux/app-dev

linux: frontend
	mkdir -p build/linux
	\((CC_LINUX)\)(CFLAGS) main.c \((WEBUI_SRCS) -o build/linux/app\)(LDFLAGS_LINUX)
	rm -rf build/linux/ui
	cp -r frontend/dist build/linux/ui

windows: frontend
	mkdir -p build/windows
	\$(CXX_WIN) -O2 -Iwebui/include -DNDEBUG -c webui/src/webview/win32_wv2.cpp -o build/windows/win32_wv2.o
	\$(CC_WIN) (CFLAGS) main.c (WEBUI_SRCS) build/windows/win32_wv2.o -o build/windows/app.exe \$(LDFLAGS_WIN)
	rm -f build/windows/win32_wv2.o
	rm -rf build/windows/ui
	cp -r frontend/dist build/windows/ui

clean:
	rm -rf build frontend/dist

.PHONY: all frontend dev-linux linux windows clean
```

### Phase 6: Update `.gitignore`
Ensure generated artifacts and dependencies are excluded from version control:

```gitignore
build/
frontend/node_modules/
frontend/dist/
```

---

## 3. Daily Development & Release Workflows

* **Live UI Development (HMR):**
  1. Terminal 1: `npm --prefix frontend run dev`
  2. Terminal 2: `make dev-linux`
  Edits to `.jsx` and `.css` files update immediately in the desktop window without recompiling C.
* **Production Cross-Build (Linux + Windows):**
  Run `make` from the repository root to compile `frontend/dist/`, `build/linux/app`, and `build/windows/app.exe`.
