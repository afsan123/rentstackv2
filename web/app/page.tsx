import Link from 'next/link';

/** Demo index. Real tenants only ever arrive on a signed link. */
export default function Home() {
  return (
    <main className="page">
      <span className="brand">RentStack demo</span>
      <Link className="rs-btn" href="/b/demo">Tenant bill link</Link>
      <Link className="rs-btn" href="/r/demo-paid">Tenant receipt link</Link>
    </main>
  );
}
