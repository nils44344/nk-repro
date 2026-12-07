'use client';
import { useEffect, useState } from 'react';
// Fails in the browser only, after the page has loaded.
export default function Page() {
  const [n, setN] = useState(0);
  useEffect(() => { setN(1); }, []);
  if (n === 1) throw new Error('window.localStorage value was not JSON (the real cause)');
  return <p>loading</p>;
}
