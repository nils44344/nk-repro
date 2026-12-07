export const dynamic = 'force-dynamic';
export async function GET() {
  throw new Error('route handler failed: S3 bucket missing (the real cause)');
}
