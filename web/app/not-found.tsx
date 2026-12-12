'use client';

import { Page } from '@/components/Page';

export default function NotFound() {
  return (
    <Page>
      {(_, t) => (
        <section className="rs-card rs-stack">
          <h2>{t.expiredTitle}</h2>
          <p className="rs-muted">{t.expiredBody}</p>
        </section>
      )}
    </Page>
  );
}
