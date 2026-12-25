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
