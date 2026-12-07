// A Server Component that fails, with no error.js anywhere above it.
export const dynamic = 'force-dynamic';
export default async function Page() {
  if (!process.env.DIGEST_DB_URL) throw new Error('DIGEST_DB_URL is not set (the real cause)');
  return <p>never</p>;
}
