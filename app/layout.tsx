import type { Metadata } from "next";
import "./globals.css";

export const metadata: Metadata = {
  title: "instanode-nextjs-starter",
  description:
    "Next.js 14 + Prisma starter that provisions its Postgres database from instanode.dev in one curl call.",
};

export default function RootLayout({
  children,
}: {
  children: React.ReactNode;
}) {
  return (
    <html lang="en">
      <body>{children}</body>
    </html>
  );
}
