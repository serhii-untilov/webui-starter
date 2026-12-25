# AGENTS.md — `webui-starter`

This file provides repository context, build instructions, architectural rules, and conventions for AI coding agents working on `webui-starter`.

## Project Overview

`webui-starter` is a cross-platform desktop application written in **pure C (C99/C11)** using the **WebUI** library for native window management and WebSocket IPC, paired with a **React + TypeScript + Vite + Tailwind CSS** frontend.

- **Primary Development OS:** Linux (Arch Linux, GCC + MinGW-w64)
- **Target Platforms:** Linux (`build/linux/app`) and Windows (`build/windows/app.exe`)
- **Backend Language:** Pure C (`main.c`)
- **Frontend Stack:** React + TypeScript + Vite + Tailwind CSS (`frontend/`), compiled to static assets (`frontend/dist/` -> `build/*/ui/`)

---

## Repository Layout

```text
webui-starter/
├── AGENTS.md                   # AI agent instructions & project conventions
├── Makefile                    # Cross-platform build automation (Frontend, Linux, Windows)
├── main.c                      # Pure C entry point, WebUI window setup, and JS-to-C bindings
├── webui/                      # Vendored/cloned WebUI C library (DO NOT modify unless necessary)
├── frontend/                   # React + TypeScript + Vite + Tailwind CSS application
│   ├── index.html              # Must include <script src="webui.js"></script> in <head>
│   ├── tsconfig.json
│   ├── tsconfig.app.json
│   ├── tsconfig.node.json
│   ├── vite.config.ts          # Must keep @tailwindcss/vite plugin and base: './'
│   ├── package.json
│   └── src/
│       ├── types/
│       │   └── webui.d.ts      # Global Window declarations for WebUI & C bindings
│       ├── App.tsx
│       ├── index.css           # Tailwind CSS entry (@import "tailwindcss";)
│       ├── main.tsx
│       └── webuiBridge.ts      # Strongly-typed wrapper for invoking C functions bound via webui_bind()
└── build/                      # Generated build artifacts (gitignored)
    ├── linux/
    └── windows/
```

---

## Build, Development & Verification Commands

Always run commands from the repository root (`webui-starter/`).

### Full Production Build (Frontend + Linux + Windows)
```bash
make
```

### Individual Targets
```bash
make frontend    # Builds React production bundle (npm --prefix frontend run build)
make linux       # Builds Linux binary -> build/linux/app + build/linux/ui/
make windows     # Cross-compiles Windows binary -> build/windows/app.exe + build/windows/ui/
make clean       # Removes build/ and frontend/dist/
```

### Live Development (HMR)
1. Start Vite dev server: `npm --prefix frontend run dev`
2. Run C backend in dev mode (`-DDEV_MODE`, connects to `http://localhost:5173`): `make dev-linux`

---

## Critical Compiler & Linker Rules

When modifying `Makefile` or adding C/C++ source files, preserve these required flags:

1. **Required C Flags (`CFLAGS`):**
   - `-DUSE_WEBSOCKET` is **mandatory**; without it, CivetWeb omits `mg_websocket_write` and fails to link.
   - `-DNO_CACHING` prevents stale asset caching in WebViews/browsers.
   - `-DNO_SSL -DNDEBUG` keeps the embedded CivetWeb server lightweight without OpenSSL dependencies.
2. **Windows Cross-Compilation (`x86_64-w64-mingw32`):**
   - Application code (`main.c`) must remain **pure C**.
   - WebUI's Windows WebView2 backend (`webui/src/webview/win32_wv2.cpp`) must be compiled as C++ with `x86_64-w64-mingw32-g++` and linked with `-lstdc++ -luuid -lws2_32 -lole32 -luser32 -lshell32`.
   - Keep `-mwindows` in `LDFLAGS_WIN` for release builds to suppress the background console window (remove temporarily when debugging `printf` output).
3. **Vendored Library (`webui/`):**
   - Treat `webui/` as read-only third-party code. Do not edit files inside `webui/` unless fixing an upstream build issue.

---

## Architecture & Coding Conventions

### C Backend (`main.c` and `src/*.c`)
- **Language Standard:** Write clean, portable C99/C11. Avoid Linux-only POSIX headers (such as `<unistd.h>` or `<sys/socket.h>`) without `#ifdef _WIN32` guards so `x86_64-w64-mingw32-gcc` builds never break.
- **WebUI Event Handlers:**
  - Signature: `void handler_name(webui_event_t* e)`
  - Extract arguments with `webui_get_string(e)`, `webui_get_int(e)`, `webui_get_bool(e)`, or `webui_get_float(e)`.
  - Return values with `webui_return_string(e, ...)`, `webui_return_int(e, ...)`, etc.
  - Always guard against `NULL` pointers returned by `webui_get_string(e)` and use bounded string functions (`snprintf`, `strncpy`).
- **Dual-Mode Entry (`DEV_MODE`):**
  - Keep `#ifdef DEV_MODE` pointing to `http://localhost:5173` and production builds serving `ui/index.html` via `webui_set_root_folder(win, "ui")`.

### React Frontend (`frontend/`)
- **`webui.js` Script:** Never remove `<script src="webui.js"></script>` from `frontend/index.html`. WebUI serves this virtual script dynamically at runtime; Vite build warnings about `webui.js` not existing on disk are expected and safe.
- **Relative Paths:** Keep `base: './'` in `frontend/vite.config.ts` so bundled JS/CSS assets resolve properly inside `build/*/ui/`.
- **C Bridge Calls:** Declare every new `webui_bind()` function in `interface WebUIBindings` inside `frontend/src/types/webui.d.ts` and invoke it via `callC()` in `frontend/src/webuiBridge.ts` so UI components get compile-time type safety and handle browser-only previews gracefully without crashing.
- **State & Serialization:** When passing structured data between C and React, serialize as JSON strings (`JSON.stringify` in JS, lightweight JSON parsing/formatting in C).

---

## Agent Workflow Expectations

1. **Verify Cross-Platform Builds:** Before finishing any task that modifies C code, `Makefile`, or project structure, run `make clean && make` to verify that **both** `build/linux/app` and `build/windows/app.exe` compile with zero errors.
2. **Keep Documentation Synced:** When adding new `webui_bind()` endpoints, CLI flags, or `Makefile` targets, update `README.md` and this `AGENTS.md` accordingly.
3. **Plan-First for Multi-File Changes:** For new features spanning both C backend bindings and React UI components, outline the C function signatures, JSON payload contracts, and UI state flow before modifying files.
