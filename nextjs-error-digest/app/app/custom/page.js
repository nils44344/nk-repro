// An error that carries its own digest property before it is thrown.
export const dynamic = 'force-dynamic';
export default async function Page() {
  const e = new Error('custom digest error (the real cause)');
  e.digest = 'MY-OWN-DIGEST-42';
  throw e;
}
