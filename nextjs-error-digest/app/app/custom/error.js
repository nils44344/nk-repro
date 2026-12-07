'use client';
export default function ErrorBoundary({ error }) {
  return <div><p id="msg">error.message: {error.message}</p><p id="digest">error.digest: {String(error.digest)}</p></div>;
}
