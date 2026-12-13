import { assertEquals, assertInstanceOf, assertThrows } from '@std/assert';
import { deliverBatch, LogSmsProvider, providerFromEnv, type SmsProvider } from './sms.ts';

class Recording implements SmsProvider {
  sent: string[] = [];
  constructor(private failOn: string[] = []) {}
  send(to: string, text: string): Promise<void> {
    this.sent.push(to);
    if (this.failOn.includes(to)) return Promise.reject(new Error('boom ' + to));
    return Promise.resolve();
  }
}

const rows = [
  { id: 'a', to: '+8801711111111', body: 'one' },
  { id: 'b', to: '+8801722222222', body: 'two' },
  { id: 'c', to: '+8801733333333', body: 'three' },
];

Deno.test('a throwing row gets an error and the others succeed', async () => {
  const provider = new Recording(['+8801722222222']);
  const out = await deliverBatch(rows, provider);
  assertEquals(out.map((r) => r.id), ['a', 'b', 'c']);
  assertEquals(out[0].error, null);
  assertEquals(out[1].error, 'boom +8801722222222');
  assertEquals(out[2].error, null);
});

Deno.test('every row is sent exactly once, even the failing one', async () => {
  const provider = new Recording(['+8801711111111']);
  await deliverBatch(rows, provider);
  assertEquals([...provider.sent].sort(), rows.map((r) => r.to).sort());
});

Deno.test('a provider that throws synchronously or a non-Error is contained', async () => {
  const provider: SmsProvider = {
    send(to: string) {
      if (to.endsWith('1')) throw 'plain string';
      return Promise.resolve();
    },
  };
  const out = await deliverBatch(rows, provider);
  assertEquals(out[0].error, 'plain string');
  assertEquals(out[1].error, null);
});

Deno.test('an empty batch returns an empty list', async () => {
  assertEquals(await deliverBatch([], new Recording()), []);
});

Deno.test('LogSmsProvider does not throw and logs the number and text', async () => {
  const logged: unknown[][] = [];
  const original = console.log;
  console.log = (...args: unknown[]) => void logged.push(args);
  try {
    await new LogSmsProvider().send('+8801711111111', 'hello https://x.example/b/abc123def। শেষ');
  } finally {
    console.log = original;
  }
  assertEquals(logged.length, 1);
  const line = logged[0].join(' ');
  assertEquals(line.includes('+8801711111111') && line.includes('hello'), true);
  assertEquals(line.includes('abc123def'), false);
  assertEquals(line.includes('https://x.example/b/<redacted>'), true);
});

Deno.test('providerFromEnv: log is explicit, unset and unknown throw', () => {
  assertInstanceOf(providerFromEnv('log'), LogSmsProvider);
  assertThrows(() => providerFromEnv(undefined), Error, 'not configured');
  assertThrows(() => providerFromEnv(''), Error, 'not configured');
  assertThrows(() => providerFromEnv('twilio'), Error, 'unknown');
});
