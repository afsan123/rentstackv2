import { notFound } from 'next/navigation';
import { BillView } from '@/components/BillView';
import { getBill } from '@/lib/data';

export const dynamic = 'force-dynamic';

export default async function BillPage({ params }: { params: Promise<{ token: string }> }) {
  const bill = await getBill((await params).token);
  if (!bill) notFound();
  return <BillView bill={bill} />;
}
