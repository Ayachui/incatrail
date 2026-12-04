"use client";

import Link from "next/link";

const linkClass =
  "text-xs font-light tracking-wide text-neutral-400 hover:text-[#c39bd3] transition-colors";

export function SiteFooter() {
  return (
    <footer className="py-12 border-t border-[#3b1c4a]/30 bg-[#010002]">
      <div className="max-w-6xl mx-auto px-6">
        <div className="grid grid-cols-1 sm:grid-cols-3 gap-8 pb-8 border-b border-[#3b1c4a]/20 text-left">
          <div>
            <p className="text-sm font-serif text-white mb-2">The Inca Trail Foods</p>
            <p className="text-xs font-light leading-relaxed text-neutral-500">
              Unfermented heirloom Cacao Nacional from Zamora-Chinchipe, Ecuador. FMAD 7-hour
              stabilization with verifiable Base L2 traceability.
            </p>
          </div>

          <div className="space-y-2">
            <p className="text-[11px] uppercase tracking-[0.2em] text-[#c39bd3]/80">
              Explore &amp; Ecosystem
            </p>
            <div className="flex flex-col gap-1.5">
              <Link href="/#philosophy" className={linkClass}>
                Philosophy &amp; Color
              </Link>
              <Link href="/#process" className={linkClass}>
                7-Hour FMAD Process
              </Link>
              <Link href="/#comparison" className={linkClass}>
                Biochemical Matrix
              </Link>
              <Link href="/products" className={linkClass}>
                Live Lot Reserve (B2B)
              </Link>
              <a
                href="https://oropurpura.incatrailfoods.com/"
                target="_blank"
                rel="noopener noreferrer"
                className={linkClass}
              >
                ORO PÚRPURA (Retail Ecuador) ↗
              </a>
              <a
                href="https://www.tzunki.com/"
                target="_blank"
                rel="noopener noreferrer"
                className={linkClass}
              >
                Familia Tzunki ↗
              </a>
            </div>
          </div>

          <div className="space-y-2">
            <p className="text-[11px] uppercase tracking-[0.2em] text-[#c39bd3]/80">
              Direct &amp; Social
            </p>
            <div className="flex flex-col gap-1.5">
              <a href="mailto:info@incatrailfoods.com" className={linkClass}>
                info@incatrailfoods.com
              </a>
              <a
                href="https://wa.me/593982873007"
                target="_blank"
                rel="noopener noreferrer"
                className={linkClass}
              >
                WhatsApp (+593 98 287 3007) ↗
              </a>
              <a
                href="https://tiktok.com/@ayachui.ec"
                target="_blank"
                rel="noopener noreferrer"
                className={linkClass}
              >
                TikTok (@ayachui.ec) ↗
              </a>
              <a
                href="https://facebook.com/eugenio.ec"
                target="_blank"
                rel="noopener noreferrer"
                className={linkClass}
              >
                Facebook (@eugenio.ec) ↗
              </a>
              <a
                href="https://www.youtube.com/@hermanosdelabuelo"
                target="_blank"
                rel="noopener noreferrer"
                className={linkClass}
              >
                YouTube (@hermanosdelabuelo) ↗
              </a>
            </div>
          </div>
        </div>

        <p className="pt-8 text-center text-neutral-600 text-xs font-light">
          © {new Date().getFullYear()} The Inca Trail Foods. Ecuador, Zamora Chinchipe.
        </p>
      </div>
    </footer>
  );
}
