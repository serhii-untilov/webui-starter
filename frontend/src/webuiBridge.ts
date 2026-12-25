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
