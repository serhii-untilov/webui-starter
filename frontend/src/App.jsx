import { useState } from 'react';
import { callC } from './webuiBridge';

export default function App() {
  const [name, setName] = useState('');
  const [result, setResult] = useState('');

  async function handleGreet() {
    try {
      const response = await callC('greet', name || 'World');
      setResult(response);
    } catch (err) {
      setResult(err.message);
    }
  }

  return (
    <div className="card">
      <h2>C + React Desktop App</h2>
      <input
        type="text"
        value={name}
        onChange={(e) => setName(e.target.value)}
        placeholder="Enter your name..."
      />
      <button onClick={handleGreet}>Greet from C</button>
      <div id="result">{result}</div>
    </div>
  );
}
