import type { Metadata } from "next";
import Link from "next/link";
import TraceBatchClient from "@/components/trace/TraceBatchClient";
import { buildIncaTraceJsonLd } from "@/lib/seo/schema";
import { displayTraceLotId } from "@/lib/trace-helpers";

type Props = { params: { batchId: string[] } };

function decodeBatchId(parts: string[] | string): string {
  const arr = Array.isArray(parts) ? parts : [parts];
  return arr
    .map((part) => {
      try {
        return decodeURIComponent(part);
      } catch {
        return part;
      }
    })
    .join("/");
}

export async function generateMetadata({ params }: Props): Promise<Metadata> {
  const decoded = decodeBatchId(params.batchId);
  const id = displayTraceLotId(decoded);
  const canonicalPath = `/trace/${encodeURIComponent(decoded)}`;
  const description = `Verified farm origin in Zamora-Chinchipe, 0% fermentation FMAD telemetry, moisture report, and Base L2 NFT traceability passport for cacao lot ${id}.`;

  return {
    title: `Lot ${id} Traceability Passport`,
    description,
    alternates: {
      canonical: canonicalPath,
    },
    openGraph: {
      title: `Lot ${id} Traceability Passport | The Inca Trail Foods`,
      description,
      url: canonicalPath,
      type: "article",
    },
    twitter: {
      card: "summary_large_image",
      title: `Lot ${id} Traceability Passport | The Inca Trail Foods`,
      description,
    },
  };
}

export default function TracePage({ params }: Props) {
  const decoded = decodeBatchId(params.batchId);
  const displayId = displayTraceLotId(decoded);
  return (
    <div>
      <script
        type="application/ld+json"
        dangerouslySetInnerHTML={{
          __html: JSON.stringify(buildIncaTraceJsonLd(decoded, displayId)),
        }}
      />
      <div className="mx-auto max-w-lg px-4 pt-8 sm:px-6">
        <Link
          href="/products"
          className="text-sm font-medium text-[var(--itf-accent)] hover:underline"
        >
          ← Products
        </Link>
        <p className="mt-4 text-[11px] font-semibold uppercase tracking-[0.2em] text-[var(--itf-accent)]">
          Inca Trail Foods · Trace
        </p>
      </div>
      <div className="mt-2 overflow-hidden rounded-t-3xl bg-[#0B2E1A]">
        <TraceBatchClient batchId={decoded} />
      </div>
    </div>
  );
}
