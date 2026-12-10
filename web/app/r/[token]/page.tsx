import { notFound } from 'next/navigation';
import { ReceiptView } from '@/components/ReceiptView';
import { getReceipt } from '@/lib/demo-data';

export default async function ReceiptPage({ params }: { params: Promise<{ token: string }> }) {
  const receipt = getReceipt((await params).token);
  if (!receipt) notFound();
  return <ReceiptView receipt={receipt} />;
}
