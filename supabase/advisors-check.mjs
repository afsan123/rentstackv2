// Fails when the Supabase advisors report anything: security or performance
// findings on the local database should be fixed, not collected.
import { execFileSync } from 'node:child_process';

const out = execFileSync('pnpm', ['exec', 'supabase', 'db', 'advisors'], { encoding: 'utf8' });
const json = JSON.parse(out.slice(out.indexOf('{')));
for (const r of json.results) {
  console.error(`${r.level} ${r.name}: ${r.detail}`);
}
if (json.results.length > 0) process.exit(1);
console.log('Advisors: no findings');
