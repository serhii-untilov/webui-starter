CC_LINUX      = gcc
CC_WIN        = x86_64-w64-mingw32-gcc
CXX_WIN       = x86_64-w64-mingw32-g++
WINDRES_WIN   = x86_64-w64-mingw32-windres
OBJDUMP_WIN   = x86_64-w64-mingw32-objdump
MINGW_BIN     = /usr/x86_64-w64-mingw32/bin

CFLAGS        = -O2 -Iwebui/include -Iwebui/src/civetweb -DNDEBUG -DNO_SSL -DUSE_WEBSOCKET -DNO_CACHING
WEBUI_SRCS    = webui/src/webui.c webui/src/civetweb/civetweb.c

LDFLAGS_LINUX = -lpthread -ldl -lm
LDFLAGS_WIN   = -lws2_32 -lole32 -luser32 -lshell32 -luuid -lstdc++ -mwindows

all: frontend linux windows

frontend:
	npm --prefix frontend run build

dev-linux:
	mkdir -p build/linux
	$(CC_LINUX) $(CFLAGS) -DDEV_MODE main.c $(WEBUI_SRCS) -o build/linux/app-dev $(LDFLAGS_LINUX)
	./build/linux/app-dev

linux: frontend
	mkdir -p build/linux
	$(CC_LINUX) $(CFLAGS) main.c $(WEBUI_SRCS) -o build/linux/app $(LDFLAGS_LINUX)
	rm -rf build/linux/ui
	cp -r frontend/dist build/linux/ui

windows: frontend
	mkdir -p build/windows
	rm -f build/windows/*.dll
	$(WINDRES_WIN) windows/app.rc -O coff -o build/windows/app.res
	$(CXX_WIN) -O2 -Iwebui/include -DNDEBUG -c webui/src/webview/win32_wv2.cpp -o build/windows/win32_wv2.o
	$(CC_WIN) $(CFLAGS) main.c $(WEBUI_SRCS) build/windows/win32_wv2.o build/windows/app.res -o build/windows/app.exe $(LDFLAGS_WIN)
	rm -f build/windows/win32_wv2.o build/windows/app.res
	@$(MAKE) --no-print-directory collect-dlls
	rm -rf build/windows/ui
	cp -r frontend/dist build/windows/ui

# Recursively scan app.exe and copy any non-system MinGW DLLs into build/windows/
collect-dlls:
	@echo "Scanning Windows DLL dependencies..."
	@changed=1; \
	while [ $$changed -eq 1 ]; do \
		changed=0; \
		for bin in build/windows/app.exe build/windows/*.dll; do \
			[ -f "$$bin" ] || continue; \
			for dll in $$($(OBJDUMP_WIN) -p "$$bin" 2>/dev/null | awk '/DLL Name:/ {print $$3}'); do \
				if [ -f "$(MINGW_BIN)/$$dll" ] && [ ! -f "build/windows/$$dll" ]; then \
					echo "  -> Copying $$dll"; \
					cp "$(MINGW_BIN)/$$dll" build/windows/; \
					changed=1; \
				fi; \
			done; \
		done; \
	done

package-windows: windows
	makensis installer.nsi

clean:
	rm -rf build frontend/dist

.PHONY: all frontend dev-linux linux windows collect-dlls package-windows clean
