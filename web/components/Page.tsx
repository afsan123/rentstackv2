'use client';

import { useState } from 'react';
import { strings, type Lang } from '@/lib/strings';

/** Frame with the language toggle. Bangla first. */
export function Page({ children }: { children: (lang: Lang, t: (typeof strings)['en']) => React.ReactNode }) {
  const [lang, setLang] = useState<Lang>('bn');
  return (
    <main className={`page ${lang === 'bn' ? 'rs-bn' : ''}`} lang={lang}>
      <div className="topbar">
        <span className="brand">RentStack</span>
        <button type="button" className="rs-btn rs-btn-text" onClick={() => setLang(lang === 'bn' ? 'en' : 'bn')}>
          {lang === 'bn' ? 'English' : 'বাংলা'}
        </button>
      </div>
      {children(lang, strings[lang])}
    </main>
  );
}
