import type { Metadata } from "next";
import HomePage from "@/components/pages/HomePage";
import { buildIncaHomeJsonLd } from "@/lib/seo/schema";

export const metadata: Metadata = {
  alternates: {
    canonical: "/",
  },
};

export default function Home() {
  return (
    <>
      <script
        type="application/ld+json"
        dangerouslySetInnerHTML={{ __html: JSON.stringify(buildIncaHomeJsonLd()) }}
      />
      <HomePage />
    </>
  );
}
