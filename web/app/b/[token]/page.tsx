import { notFound } from 'next/navigation';
import { BillView } from '@/components/BillView';
import { getBill } from '@/lib/demo-data';

export default async function BillPage({ params }: { params: Promise<{ token: string }> }) {
  const bill = getBill((await params).token);
  if (!bill) notFound();
  return <BillView bill={bill} />;
}
