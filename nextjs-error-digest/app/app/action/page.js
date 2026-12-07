'use client';
import { useState } from 'react';
import { save } from './actions';
export default function Page() {
  const [out, setOut] = useState('not run');
  return <div>
    <button id="go" onClick={async () => {
      try { await save(); setOut('no error'); }
      catch (e) { setOut('caught: ' + e.message + ' | digest=' + String(e.digest)); }
    }}>save</button>
    <p id="out">{out}</p>
  </div>;
}
