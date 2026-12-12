import type { Metadata, Viewport } from "next";
import "./styles/tokens.css";
import "./styles/bundle.css";
import "./globals.css";

export const metadata: Metadata = {
  title: "RentStack",
  robots: { index: false, follow: false },
};

export const viewport: Viewport = { width: "device-width", initialScale: 1 };

export default function RootLayout({ children }: { children: React.ReactNode }) {
  // Bangla is the default for tenant pages.
  return (
    <html lang="bn">
      <body>{children}</body>
    </html>
  );
}
