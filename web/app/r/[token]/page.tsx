import { notFound } from 'next/navigation';
import { ReceiptView } from '@/components/ReceiptView';
import { getReceipt } from '@/lib/data';

export const dynamic = 'force-dynamic';

export default async function ReceiptPage({ params }: { params: Promise<{ token: string }> }) {
  const receipt = await getReceipt((await params).token);
  if (!receipt) notFound();
  return <ReceiptView receipt={receipt} />;
}
