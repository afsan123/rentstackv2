// Sending queued messages. A provider sends one message; deliverBatch tries
// each row once and reports, per row, whether it worked. It never throws, so
// one bad number cannot stop the rest of the batch.

export interface SmsProvider {
  send(to: string, text: string): Promise<void>;
}

// Local development only: prints the message instead of sending it.
export class LogSmsProvider implements SmsProvider {
  send(to: string, text: string): Promise<void> {
    console.log(`[sms] to ${to}: ${text}`);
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
