// Fails when the Supabase advisors report anything: security or performance
// findings on the local database should be fixed, not collected.
// With findings the CLI prints JSON on stdout; with none it prints
// "No issues found" on stderr and stdout is empty.
import { spawnSync } from 'node:child_process';

const run = spawnSync('pnpm', ['exec', 'supabase', 'db', 'advisors'], { encoding: 'utf8' });
if (run.status !== 0) {
  console.error(`The advisors command failed:\n${run.stdout}\n${run.stderr}`);
  process.exit(1);
}
const start = run.stdout.indexOf('{');
if (start === -1) {
  console.log('Advisors: no findings');
  process.exit(0);
}
const json = JSON.parse(run.stdout.slice(start));
for (const r of json.results) {
  console.error(`${r.level} ${r.name}: ${r.detail}`);
}
if (json.results.length > 0) process.exit(1);
console.log('Advisors: no findings');
