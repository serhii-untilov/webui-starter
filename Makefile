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
	$(CC_LINUX) $(CFLAGS) -DDEV_MODE main.c $(WEBUI_SRCS) -o build/linux/app-dev $(LDFLAGS_LINUX)
	./build/linux/app-dev

linux: frontend
	mkdir -p build/linux
	$(CC_LINUX) $(CFLAGS) main.c $(WEBUI_SRCS) -o build/linux/app $(LDFLAGS_LINUX)
	rm -rf build/linux/ui
	cp -r frontend/dist build/linux/ui

windows: frontend
	mkdir -p build/windows
	$(CXX_WIN) -O2 -Iwebui/include -DNDEBUG -c webui/src/webview/win32_wv2.cpp -o build/windows/win32_wv2.o
	$(CC_WIN) $(CFLAGS) main.c $(WEBUI_SRCS) build/windows/win32_wv2.o -o build/windows/app.exe $(LDFLAGS_WIN)
	rm -f build/windows/win32_wv2.o
	rm -rf build/windows/ui
	cp -r frontend/dist build/windows/ui

clean:
	rm -rf build frontend/dist

.PHONY: all frontend dev-linux linux windows clean
