/** Where the PDF of a bill's newest receipt is served, or null without a project. */
export function receiptPdfUrl(
  supabaseUrl: string | undefined,
  token: string,
  lang: 'en' | 'bn',
): string | null {
  if (!supabaseUrl) return null;
  const base = supabaseUrl.replace(/\/+$/, '');
  return `${base}/functions/v1/receipt-pdf?token=${encodeURIComponent(token)}&lang=${lang}`;
}
