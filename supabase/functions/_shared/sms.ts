// Sending queued messages. A provider sends one message; deliverBatch tries
// each row once and reports, per row, whether it worked. It never throws, so
// one bad number cannot stop the rest of the batch.

export interface SmsProvider {
  send(to: string, text: string): Promise<void>;
}

// The last path segment of a URL is a bill link's token, a bearer secret.
// Logs must not keep it.
export function redactLinks(text: string): string {
  return text.replace(/(https?:\/\/\S*\/)[^\/\s]+/g, '$1<redacted>');
}

// Local development only: prints the message instead of sending it. The link
// token is left out of the log.
export class LogSmsProvider implements SmsProvider {
  send(to: string, text: string): Promise<void> {
    console.log(`[sms] to ${to}: ${redactLinks(text)}`);
    return Promise.resolve();
  }
}

export async function deliverBatch(
  rows: { id: string; to: string; body: string }[],
  provider: SmsProvider,
): Promise<{ id: string; error: string | null }[]> {
  const results: { id: string; error: string | null }[] = [];
  for (const row of rows) {
    try {
      await provider.send(row.to, row.body);
      results.push({ id: row.id, error: null });
    } catch (e) {
      results.push({ id: row.id, error: e instanceof Error ? e.message : String(e) });
    }
  }
  return results;
}

// Picks the provider named by SMS_PROVIDER. There is no default: an unset or
// unknown name throws, so a missing setting can never look like a send.
export function providerFromEnv(name: string | undefined): SmsProvider {
  if (name === 'log') return new LogSmsProvider();
  throw new Error(name ? 'unknown sms provider' : 'sms provider not configured');
}
