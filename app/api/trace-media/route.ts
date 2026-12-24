import { NextRequest, NextResponse } from "next/server";

export const runtime = "nodejs";
export const dynamic = "force-dynamic";

const ALLOWED_PREFIXES = [
  "https://storage.googleapis.com/tzunki-2071c.firebasestorage.app/",
  "https://firebasestorage.googleapis.com/v0/b/tzunki-2071c.firebasestorage.app/",
] as const;

function isAllowedUpstreamUrl(raw: string): boolean {
  if (!raw || raw.length > 2048) return false;
  let parsed: URL;
  try {
    parsed = new URL(raw);
  } catch {
    return false;
  }
  if (parsed.protocol !== "https:") return false;
  const href = parsed.href;
  return ALLOWED_PREFIXES.some((prefix) => href.startsWith(prefix));
}

async function fetchImageWithRetry(url: string): Promise<Response> {
  let lastErr: unknown;
  for (let attempt = 0; attempt < 2; attempt++) {
    const controller = new AbortController();
    const timer = setTimeout(() => controller.abort(), 12_000);
    try {
      const res = await fetch(url, {
        signal: controller.signal,
        headers: {
          Accept: "image/avif,image/webp,image/png,image/jpeg,image/*,*/*;q=0.8",
        },
        cache: "force-cache",
      });
      clearTimeout(timer);
      if (res.ok) return res;
      if (res.status >= 400 && res.status < 500) return res;
      lastErr = new Error(`Upstream HTTP ${res.status}`);
    } catch (err) {
      clearTimeout(timer);
      lastErr = err;
    }
  }
  throw lastErr instanceof Error ? lastErr : new Error("Upstream fetch failed");
}

/**
 * Same-origin image proxy for Campo/Almacén photos stored in Firebase Storage so
 * Russian visitors on incatrailfoods.com load 100% of assets without hitting
 * storage.googleapis.com directly.
 */
export async function GET(request: NextRequest) {
  const rawUrl = request.nextUrl.searchParams.get("url")?.trim() || "";
  if (!isAllowedUpstreamUrl(rawUrl)) {
    return NextResponse.json({ ok: false, error: "Invalid media URL" }, { status: 400 });
  }

  try {
    const upstream = await fetchImageWithRetry(rawUrl);
    if (!upstream.ok) {
      return NextResponse.json(
        { ok: false, error: "Media unavailable" },
        { status: upstream.status === 404 ? 404 : 502 },
      );
    }

    const contentType = (upstream.headers.get("content-type") || "").split(";")[0]?.trim() || "";
    if (!contentType.toLowerCase().startsWith("image/")) {
      return NextResponse.json({ ok: false, error: "Unsupported content type" }, { status: 415 });
    }

    const bytes = await upstream.arrayBuffer();
    if (bytes.byteLength > 12_000_000) {
      return NextResponse.json({ ok: false, error: "Media too large" }, { status: 413 });
    }

    return new NextResponse(bytes, {
      status: 200,
      headers: {
        "Content-Type": contentType,
        "Cache-Control": "public, max-age=31536000, s-maxage=31536000, immutable",
        "X-Content-Type-Options": "nosniff",
      },
    });
  } catch (err) {
    console.error("[trace-media GET]", err);
    return NextResponse.json({ ok: false, error: "Proxy error" }, { status: 502 });
  }
}
