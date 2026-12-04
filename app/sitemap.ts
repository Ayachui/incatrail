import type { MetadataRoute } from "next";

export const revalidate = 3600;

const SITE_URL = "https://incatrailfoods.com";

function resolveApiOrigin(): string {
  const raw = (process.env.CAMPO_API_ORIGIN || "https://www.tzunki.com").trim().replace(/\/$/, "");
  return raw.replace(/^https:\/\/tzunki\.com$/i, "https://www.tzunki.com");
}

export default async function sitemap(): Promise<MetadataRoute.Sitemap> {
  const now = new Date();
  const entries: MetadataRoute.Sitemap = [
    {
      url: `${SITE_URL}/`,
      lastModified: now,
      changeFrequency: "weekly",
      priority: 1.0,
    },
    {
      url: `${SITE_URL}/products`,
      lastModified: now,
      changeFrequency: "daily",
      priority: 0.9,
    },
  ];

  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), 3000);
  try {
    const res = await fetch(`${resolveApiOrigin()}/api/itf/showcase`, {
      signal: controller.signal,
      next: { revalidate: 3600 },
    });
    if (res.ok) {
      const json = (await res.json()) as {
        ok?: boolean;
        items?: Array<{ sourceBatchId?: unknown }>;
      };
      if (json.ok && Array.isArray(json.items)) {
        const seen = new Set<string>();
        for (const item of json.items) {
          const batchId =
            typeof item?.sourceBatchId === "string" ? item.sourceBatchId.trim() : "";
          if (!batchId || seen.has(batchId)) continue;
          seen.add(batchId);
          entries.push({
            url: `${SITE_URL}/trace/${encodeURIComponent(batchId)}`,
            lastModified: now,
            changeFrequency: "weekly",
            priority: 0.7,
          });
        }
      }
    }
  } catch {
    // Graceful fallback: static sitemap entries remain intact when upstream is unavailable
  } finally {
    clearTimeout(timer);
  }

  return entries;
}
