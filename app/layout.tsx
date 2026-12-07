import type { Metadata } from "next";
import "./globals.css";

export const metadata: Metadata = {
  title: "ChiChat — Your world, connected",
  description: "Connect with people, share ideas and build communities on ChiChat.",
};

export default function RootLayout({ children }: Readonly<{ children: React.ReactNode }>) {
  return <html lang="en"><body>{children}</body></html>;
}
