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
    <main className="grid min-h-screen place-items-center bg-[#121417] text-gray-100">
      <div className="w-80 rounded-xl bg-[#1c2026] p-8 text-center shadow-2xl">
        <h2 className="text-xl font-semibold">C + React Desktop App</h2>
        <input
          type="text"
          value={name}
          onChange={(e) => setName(e.target.value)}
          placeholder="Enter your name..."
          className="my-4 w-full rounded-md border border-gray-700 bg-[#111317] px-3 py-2.5 text-sm text-gray-100 focus:border-blue-500 focus:outline-none"
        />
        <button
          onClick={handleGreet}
          className="w-full cursor-pointer rounded-md bg-blue-500 py-2.5 text-sm font-semibold text-white transition hover:brightness-110"
        >
          Greet from C
        </button>
        <div className="mt-4 min-h-6 text-sm text-blue-300">{result}</div>
      </div>
    </main>
  );
}
