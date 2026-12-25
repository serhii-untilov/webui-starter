# Task: Fix Blurry Fonts on Windows 11 (Per-Monitor V2 DPI Awareness)

## Context & Goal
On Windows 11 displays with DPI scaling greater than 100% (e.g., 125% or 150%), `build/windows/app.exe` renders with slightly blurry text because Windows treats the executable as DPI-unaware and bitmap-stretches the window.

This task embeds a standard Windows Application Manifest (`PerMonitorV2`) directly into `build/windows/app.exe` via the MinGW-w64 resource compiler (`x86_64-w64-mingw32-windres`) so Edge WebView2 / browser windows render crisp native fonts at full display resolution.

---

## Target Files
- `windows/app.manifest` *(new file)*
- `windows/app.rc` *(new file)*
- `Makefile` *(modified)*

---

## Implementation Plan

### 1. Create the Windows DPI-Awareness Manifest (`windows/app.manifest`)
Create a `windows/` directory in the repository root and add `windows/app.manifest`:

```xml
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<assembly xmlns="urn:schemas-microsoft-com:asm.v1" manifestVersion="1.0" xmlns:asmv3="urn:schemas-microsoft-com:asm.v3">

  <description>WebUI Starter Application</description>
  <asmv3:application>
    <asmv3:windowsSettings>
      <dpiAware xmlns="http://microsoft.com">true/pm</dpiAware>
      <dpiAwareness xmlns="http://microsoft.com">PerMonitorV2</dpiAwareness>
    </asmv3:windowsSettings>
  </asmv3:application>
</assembly>
```

### 2. Create the Windows Resource Script (`windows/app.rc`)
Create `windows/app.rc` to embed the manifest as resource ID `1` (`RT_MANIFEST` = `24`):

```rc
#include <winuser.h>

1 RT_MANIFEST "app.manifest"
```

### 3. Update `Makefile` to Compile & Link the Resource
1. Define `WINDRES_WIN = x86_64-w64-mingw32-windres`.
2. In the `windows` target:
   - Compile `windows/app.rc` into `build/windows/app.res` using `$(WINDRES_WIN)`.
   - Link `build/windows/app.res` into `build/windows/app.exe`.
   - Clean up temporary `.o` and `.res` object files after linking.

```makefile
WINDRES_WIN   = x86_64-w64-mingw32-windres

windows: frontend
	mkdir -p build/windows
	rm -f build/windows/*.dll
	\$(WINDRES_WIN) windows/app.rc -O coff -o build/windows/app.res
	\$(CXX_WIN) -O2 -Iwebui/include -DNDEBUG -c webui/src/webview/win32_wv2.cpp -o build/windows/win32_wv2.o
	\$(CC_WIN) (CFLAGS) main.c (WEBUI_SRCS) build/windows/win32_wv2.o build/windows/app.res -o build/windows/app.exe \$(LDFLAGS_WIN)
	rm -f build/windows/win32_wv2.o build/windows/app.res
	@\$(MAKE) --no-print-directory collect-dlls
	rm -rf build/windows/ui
	cp -r frontend/dist build/windows/ui
```

---

## Verification Checklist
- [ ] Run `make clean && make` on Arch Linux and confirm `build/windows/app.exe` compiles with zero warnings or errors.
- [ ] Verify the manifest is embedded inside `build/windows/app.exe`:
  ```bash
  x86_64-w64-mingw32-objdump -s -j .rsrc build/windows/app.exe | grep -i "PerMonitorV2"
  ```
- [ ] Run `build/windows/app.exe` (or `make package-windows`) on Windows 11 with >100% display scaling and confirm UI text is sharp and unscaled.
