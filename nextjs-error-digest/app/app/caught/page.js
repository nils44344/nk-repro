// The same failure, under an error.js boundary that prints what it receives.
export const dynamic = 'force-dynamic';
export default async function Page() {
  throw new Error('orders query failed: relation "orders" does not exist (the real cause)');
}
