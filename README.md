# C + WebUI Cross-Platform Starter

A minimal desktop application written in pure C using [WebUI](https://github.com) for a modern HTML/CSS/JS user interface. Built on Linux with cross-compilation support for Windows (`.exe`).

## Project Structure

```text
.
├── Makefile          # Build script for Linux and Windows targets
├── main.c            # C backend and WebUI event bindings
├── webui/            # Cloned WebUI C library
└── ui/
    ├── index.html    # Application markup and JS bridge
    └── style.css     # Application styling
```

## Prerequisites (Linux)

Install `gcc`, `make`, `git`, and the MinGW-w64 cross-compiler:

* **Arch Linux:**
  ```bash
  sudo pacman -S gcc make git mingw-w64-gcc
  ```
* **Ubuntu / Debian:**
  ```bash
  sudo apt install build-essential git gcc-mingw-w64-x86-64
  ```

## Setup

Clone the WebUI library into the root of this project:

```bash
git clone --depth 1 https://github.com
```

## Building

Compile both Linux and Windows targets at once:

```bash
make
```

Or build a single platform target:

```bash
make linux      # Outputs to build/linux/
make windows    # Outputs to build/windows/
make clean      # Removes the build/ directory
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

1. **`main.c`** initializes a WebUI window, serves static files from `ui/` via `webui_set_root_folder()`, and binds the C function `on_greet` to the JavaScript name `greet`.
2. **`ui/index.html`** loads the virtual `webui.js` bridge script and calls `await greet(name)` when the button is clicked.
3. **`on_greet`** receives the string from JavaScript, formats a response in C, and returns it via `webui_return_string()`.

## License

MIT
