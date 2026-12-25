export async function callC(fnName, ...args) {
  if (typeof window[fnName] !== 'function') {
    throw new Error(`C function "${fnName}" is not bound on window.`);
  }
  return await window[fnName](...args);
}
