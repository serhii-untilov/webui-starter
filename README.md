# C + WebUI + React (TypeScript) Cross-Platform Starter

A minimal desktop application written in pure C using [WebUI](https://github.com/webui-dev/webui) paired with a **React + TypeScript + Vite + Tailwind CSS** frontend. Built on Linux with cross-compilation support for Windows (`.exe`).

## Project Structure

```text
.
├── Makefile                    # Builds React bundle + Linux & Windows binaries
├── main.c                      # C backend, WebUI bindings, and dev/prod mode toggle
├── webui/                      # Cloned WebUI C library
└── frontend/                   # React + TypeScript + Vite + Tailwind CSS application
    ├── index.html              # Includes <script src="webui.js"></script>
    ├── tsconfig.json
    ├── tsconfig.app.json
    ├── tsconfig.node.json
    ├── vite.config.ts          # Configured with @tailwindcss/vite & base: './'
    ├── package.json
    └── src/
        ├── types/
        │   └── webui.d.ts      # Global Window declarations for WebUI & C bindings
        ├── App.tsx             # React UI calling C backend via webuiBridge
        ├── index.css           # Imports Tailwind CSS (@import "tailwindcss";)
        ├── main.tsx            # React entry point
        └── webuiBridge.ts      # Strongly-typed wrapper for invoking webui_bind() functions
```

## Prerequisites (Linux)

Install `gcc`, `make`, `git`, `nodejs`/`npm`, and the MinGW-w64 cross-compiler:

* **Arch Linux:**
  ```bash
  sudo pacman -S gcc make git nodejs npm mingw-w64-gcc
  ```
* **Ubuntu / Debian:**
  ```bash
  sudo apt install build-essential git nodejs npm gcc-mingw-w64-x86-64
  ```

## Setup

Clone the WebUI library into the root of this project and install frontend dependencies:

```bash
git clone --depth 1 https://github.com/webui-dev/webui.git webui
npm --prefix frontend install
```

## Development (Live HMR)

1. Start the Vite dev server in one terminal:
   ```bash
   npm --prefix frontend run dev
   ```
2. Launch the C backend in `DEV_MODE` (connects to `http://localhost:5173`) in another terminal:
   ```bash
   make dev-linux
   ```

## Building

Compile the React frontend and both Linux and Windows targets at once:

```bash
make
```

Or build an individual target:

```bash
make frontend   # Runs tsc -b && vite build -> frontend/dist/
make linux      # Outputs to build/linux/ (app + ui/)
make windows    # Outputs to build/windows/ (app.exe + ui/)
make clean      # Removes build/ and frontend/dist/
```

## Running

* **Linux:**
  ```bash
  ./build/linux/app
  ```
* **Windows:**
  Copy the entire `build/windows/` directory (`app.exe` and the `ui/` folder) to a Windows machine and run `app.exe`.

> **Tip:** To view `printf()` logs in a terminal window while debugging on Windows, remove the `-mwindows` flag from `LDFLAGS_WIN` in the `Makefile` and rebuild.

## How It Works

1. **`main.c`** initializes a WebUI window, binds the C function `on_greet` to the JavaScript name `greet`, and either connects to Vite (`http://localhost:5173` under `-DDEV_MODE`) or serves the compiled React bundle from `ui/` via `webui_set_root_folder()`.
2. **`frontend/index.html`** loads the virtual `webui.js` bridge script, **`frontend/src/types/webui.d.ts`** declares global `window.webui` and bound C functions, and **`frontend/src/webuiBridge.ts`** exposes typed `callC(fnName, ...args)` and `isWebUIConnected()` helpers.
3. **`on_greet`** receives the string from JavaScript, formats a response in C, and returns it via `webui_return_string()`.

## License

MIT
