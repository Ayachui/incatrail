import type { Metadata } from "next";
import { B2BReserveClient } from "@/components/reserve/B2BReserveClient";
import { buildIncaProductsJsonLd } from "@/lib/seo/schema";

const PRODUCTS_TITLE = "Live Lot Reserve — Traceable Unfermented Purple Cacao";
const PRODUCTS_DESC =
  "Verified origin heirloom Cacao Nacional lots from Zamora-Chinchipe, Ecuador with 0% fermentation FMAD stabilization, Base L2 NFT traceability, and live B2B warehouse stock.";

export const metadata: Metadata = {
  title: PRODUCTS_TITLE,
  description: PRODUCTS_DESC,
  alternates: {
    canonical: "/products",
  },
  openGraph: {
    title: `${PRODUCTS_TITLE} | The Inca Trail Foods`,
    description: PRODUCTS_DESC,
    url: "/products",
    type: "website",
  },
  twitter: {
    card: "summary_large_image",
    title: `${PRODUCTS_TITLE} | The Inca Trail Foods`,
    description: PRODUCTS_DESC,
  },
};

export default function ProductsReservePage() {
  return (
    <div className="pt-20 md:pt-24">
      <script
        type="application/ld+json"
        dangerouslySetInnerHTML={{ __html: JSON.stringify(buildIncaProductsJsonLd()) }}
      />
      <B2BReserveClient mode="full" />
    </div>
  );
}
