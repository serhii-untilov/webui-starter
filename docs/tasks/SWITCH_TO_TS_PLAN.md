# React.js (TypeScript) + Vite Integration Plan for `webui-starter`

This document outlines the step-by-step plan to replace the static vanilla `ui/` frontend in `webui-starter` with a **React + TypeScript + Vite (`react-ts`)** frontend, complete with global `window` type declarations for WebUI's C-to-JS bridge.

---

## 1. Target Project Structure

```text
webui-starter/
├── Makefile                    # Builds TypeScript React bundle + Linux & Windows binaries
├── main.c                      # C backend, WebUI bindings, and dev/prod mode toggle
├── webui/                      # Cloned WebUI C library
├── frontend/                   # React + TypeScript + Vite application
│   ├── index.html              # Includes <script src="webui.js"></script>
│   ├── package.json
│   ├── tsconfig.json
│   ├── tsconfig.app.json
│   ├── vite.config.ts
│   ├── src/
│   │   ├── types/
│   │   │   └── webui.d.ts      # Global Window declarations for WebUI & C bindings
│   │   ├── webuiBridge.ts      # Strongly-typed wrapper for calling C functions
│   │   ├── App.tsx
│   │   └── main.tsx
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

### Phase 1: Scaffold the `react-ts` Frontend
1. Scaffold a new Vite React + TypeScript project in `frontend/`:
   ```bash
   npm create vite@latest frontend -- --template react-ts
   cd frontend
   npm install
   ```
2. Remove the legacy root `ui/` folder once existing markup/styles are migrated into `frontend/src/`.

### Phase 2: Configure Vite & `webui.js`
1. **Inject `webui.js` in `frontend/index.html`:**
   Add the virtual WebUI bridge script inside `<head>`:
   ```html
   <head>
     <meta charset="UTF-8" />
     <meta name="viewport" content="width=device-width, initial-scale=1.0" />
     <title>webui-starter</title>
     <script src="webui.js"></script>
   </head>
   ```
2. **Set relative base path in `frontend/vite.config.ts`:**
   ```typescript
   import { defineConfig } from 'vite';
   import react from '@vitejs/plugin-react';

   export default defineConfig({
     plugins: [react()],
     base: './',
   });
   ```

### Phase 3: Add Global `Window` Type Declarations (`frontend/src/types/webui.d.ts`)
Create `frontend/src/types/webui.d.ts` so TypeScript recognizes both `window.webui` (WebUI's built-in runtime API) and every C function registered via `webui_bind()`:

```typescript
export {};

/**
 * Built-in WebUI JavaScript runtime API injected by webui.js
 */
export interface WebUIRuntime {
  /** Send raw string or binary data to a bound C callback */
  send: (bindingName: string, data: string | Uint8Array) => void;
  /** Call a bound C function and await its string/numeric/boolean response */
  call: <T = string>(bindingName: string, ...args: Array<string | number | boolean>) => Promise<T>;
  /** Check whether the WebSocket bridge to the C backend is currently connected */
  isConnected: () => boolean;
  /** Register a listener for WebUI connection events ('connected' | 'disconnected') */
  setEventCallback: (callback: (event: number) => void) => void;
  /** Close the current application window */
  close: () => void;
  /** Enable or disable WebUI runtime console logging */
  setLogging: (enabled: boolean) => void;
}

/**
 * Strongly-typed map of C functions exposed via `webui_bind(win, "<name>", handler)` in main.c.
 * Add new C bindings here as your backend grows.
 */
export interface WebUIBindings {
  greet: (name: string) => Promise<string>;
}

declare global {
  interface Window extends Partial<WebUIBindings> {
    webui?: WebUIRuntime;
  }
}
```

*(Note: Ensure `tsconfig.app.json` includes `"src"` in its `"include"` array—which Vite's `react-ts` template sets by default—so `src/types/webui.d.ts` is picked up automatically without manual imports.)*

### Phase 4: Create a Typed C-to-React Bridge (`frontend/src/webuiBridge.ts`)
Create `frontend/src/webuiBridge.ts` to call bound C functions with full autocomplete and parameter/return type checking:

```typescript
import type { WebUIBindings } from './types/webui';

type BindingName = keyof WebUIBindings;
type BindingArgs<K extends BindingName> = Parameters<WebUIBindings[K]>;
type BindingReturn<K extends BindingName> = Awaited<ReturnType<WebUIBindings[K]>>;

export function isWebUIConnected(): boolean {
  return Boolean(window.webui?.isConnected());
}

export async function callC<K extends BindingName>(
  fnName: K,
  ...args: BindingArgs<K>
): Promise<BindingReturn<K>> {
  const fn = window[fnName] as ((...a: BindingArgs<K>) => Promise<BindingReturn<K>>) | undefined;
  if (typeof fn !== 'function') {
    throw new Error(`C function "${String(fnName)}" is not bound on window.`);
  }
  return await fn(...args);
}
```

Update `frontend/src/App.tsx` to use `callC`:

```tsx
import { useState } from 'react';
import { callC } from './webuiBridge';

export default function App() {
  const [name, setName] = useState<string>('');
  const [result, setResult] = useState<string>('');

  async function handleGreet(): Promise<void> {
    try {
      const response = await callC('greet', name || 'World');
      setResult(response);
    } catch (err) {
      setResult(err instanceof Error ? err.message : 'Unknown error');
    }
  }

  return (
    <div className="card">
      <h2>C + React (TS) Desktop App</h2>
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

### Phase 5: Support Vite HMR & Production Serving in `main.c`
Keep `main.c` supporting both `-DDEV_MODE` (Vite dev server at `http://localhost:5173`) and production (`ui/index.html`):

```c
#include "webui.h"
#include <stdio.h>

void on_greet(webui_event_t* e) {
    const char* name = webui_get_string(e);
    char reply[256];
    snprintf(reply, sizeof(reply), "Hello, %s! (from C)", name ? name : "World");
    webui_return_string(e, reply);
}

int main(void) {
    size_t win = webui_new_window();
    webui_bind(win, "greet", on_greet);

#ifdef DEV_MODE
    webui_show(win, "http://localhost:5173");
#else
    webui_set_root_folder(win, "ui");
    webui_show(win, "index.html");
#endif

    webui_wait();
    webui_clean();
    return 0;
}
```

### Phase 6: Automate Type-Checking & Cross-Platform Builds in `Makefile`
Because Vite (`vite build`) transpiles TypeScript via esbuild without running `tsc` type checks, configure `npm --prefix frontend run build` (which runs `tsc -b && vite build` in the `react-ts` template) to enforce strict TypeScript checks before C compilation:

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

---

## 3. Adding New C-to-TypeScript Bindings (Checklist)

Whenever you expose a new C function to the UI:
1. Implement `void on_<name>(webui_event_t* e)` and register `webui_bind(win, "<name>", on_<name>)` in `main.c`.
2. Add `<name>: (...) => Promise<...>` to `interface WebUIBindings` in `frontend/src/types/webui.d.ts`.
3. Call `await callC('<name>', ...)` from your React components with full compile-time type safety.
