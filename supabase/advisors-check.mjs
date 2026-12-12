// Fails when the Supabase advisors report anything: security or performance
// findings on the local database should be fixed, not collected.
// With findings the CLI prints JSON; with none it prints "No issues found".
import { execFileSync } from 'node:child_process';

const out = execFileSync('pnpm', ['exec', 'supabase', 'db', 'advisors'], { encoding: 'utf8' });
const start = out.indexOf('{');
if (start === -1) {
  if (/No issues found/.test(out)) {
    console.log('Advisors: no findings');
    process.exit(0);
  }
  console.error(`Unexpected advisors output:\n${out}`);
  process.exit(1);
}
const json = JSON.parse(out.slice(start));
for (const r of json.results) {
  console.error(`${r.level} ${r.name}: ${r.detail}`);
}
if (json.results.length > 0) process.exit(1);
console.log('Advisors: no findings');
