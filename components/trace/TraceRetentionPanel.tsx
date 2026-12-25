"use client";

import { useEffect, useMemo, useState } from "react";
import Link from "next/link";

type Locale = "es" | "en" | "ru";
type TasterRole = "chocolatier" | "cafe" | "retreat" | "distributor" | "home";

type LotStats = {
  claimsCount: number;
  reviewCount: number;
  avgRating: number;
  topTags: Array<{ tag: string; count: number }>;
};

type PassportReview = {
  id: string;
  authorName: string;
  city?: string;
  role?: string;
  rating: number;
  tastingTags: string[];
  comment: string;
  verifiedPurchase: boolean;
  createdAt: number;
};

type Props = {
  batchId: string;
  lotTitle: string;
  exclusiveBuyerName?: string;
};

const API_BASE = "/api/ecosystem/passport";

const TAGS: Record<Locale, string[]> = {
  es: ["Mora / fruto rojo", "Notas florales", "Cero acidez", "Energía limpia", "Cuerpo sedoso", "Ideal para bean-to-bar"],
  en: ["Red berry notes", "Floral aroma", "Zero acidity", "Clean energy", "Velvety body", "Great for bean-to-bar"],
  ru: ["Ягодный профиль", "Цветочный аромат", "Без кислинки", "Чистая энергия", "Бархатное тело", "Отлично для bean-to-bar"],
};

const COPY: Record<
  Locale,
  {
    eyebrow: string;
    title: string;
    subtitle: string;
    addNote: string;
    close: string;
    name: string;
    role: string;
    city: string;
    emailOptional: string;
    rating: string;
    tagsLabel: string;
    comment: string;
    submitNote: string;
    submitting: string;
    noteSuccess: string;
    noNotes: string;
    verified: string;
    alertEyebrow: string;
    alertTitle: string;
    alertSub: string;
    company: string;
    whatsapp: string;
    estKg: string;
    alertBtn: string;
    alertDone: string;
    reserveLink: string;
    shareEyebrow: string;
    shareTitle: string;
    copyLink: string;
    copied: string;
    shareWa: string;
    roles: Record<TasterRole, string>;
  }
> = {
  es: {
    eyebrow: "Pasaporte Vivo · Comunidad de Cata",
    title: "Notas de cata de este lote",
    subtitle: "Comparte tu experiencia sensorial o check-in como chocolatero, cafetería, retiro o catador.",
    addNote: "+ Dejar nota de cata",
    close: "Cerrar",
    name: "Nombre *",
    role: "Perfil",
    city: "Ciudad / País",
    emailOptional: "Email (opcional, desbloquea tu código de enlace)",
    rating: "Calificación",
    tagsLabel: "Descriptores (hasta 4)",
    comment: "Tu nota de cata *",
    submitNote: "Publicar nota de cata",
    submitting: "Guardando…",
    noteSuccess: "Gracias. Tu nota de cata ya está visible en este pasaporte.",
    noNotes: "Sé el primero en registrar la cata de esta cosecha.",
    verified: "Verificado",
    alertEyebrow: "Próxima cosecha · Zamora-Chinchipe",
    alertTitle: "Avísame del próximo micro-lote",
    alertSub: "Recibe prioridad cuando estabilicemos la siguiente cosecha FMAD o un lote similar.",
    company: "Empresa / Estudio (opcional)",
    whatsapp: "WhatsApp (opcional)",
    estKg: "Volumen estimado kg (opcional)",
    alertBtn: "Activar alerta prioritaria",
    alertDone: "Alerta registrada. Te avisaremos en cuanto se libere el próximo micro-lote.",
    reserveLink: "Ver stock vivo en B2B Reserve →",
    shareEyebrow: "Compartir origen verificado",
    shareTitle: "Difunde este pasaporte de cosecha",
    copyLink: "Copiar enlace del pasaporte",
    copied: "✓ Enlace copiado",
    shareWa: "Compartir por WhatsApp",
    roles: {
      chocolatier: "Chocolatero / Maker",
      cafe: "Cafetería / Chef",
      retreat: "Centro de retiro",
      distributor: "Distribuidor / Comprador",
      home: "Catador",
    },
  },
  en: {
    eyebrow: "Living Passport · Tasting Wall",
    title: "Lot tasting notes",
    subtitle: "Log your sensory impression or check in as a chocolatier, café, retreat host, or taster.",
    addNote: "+ Log tasting note",
    close: "Close",
    name: "Name *",
    role: "Role",
    city: "City / Country",
    emailOptional: "Email (optional, unlocks your share code)",
    rating: "Rating",
    tagsLabel: "Sensory tags (up to 4)",
    comment: "Tasting note *",
    submitNote: "Publish tasting note",
    submitting: "Saving…",
    noteSuccess: "Thank you. Your tasting note is now live on this passport.",
    noNotes: "Be the first to log a tasting note for this harvest batch.",
    verified: "Verified",
    alertEyebrow: "Next harvest · Zamora-Chinchipe",
    alertTitle: "Alert me on the next micro-lot",
    alertSub: "Get priority notice when our next FMAD harvest batch is stabilized and ready.",
    company: "Company / Studio (optional)",
    whatsapp: "WhatsApp (optional)",
    estKg: "Estimated volume kg (optional)",
    alertBtn: "Activate priority alert",
    alertDone: "Priority alert confirmed. We will notify you on the next harvest release.",
    reserveLink: "View live stock in B2B Reserve →",
    shareEyebrow: "Share verified origin",
    shareTitle: "Share this lot passport",
    copyLink: "Copy passport link",
    copied: "✓ Link copied",
    shareWa: "Share on WhatsApp",
    roles: {
      chocolatier: "Chocolatier / Maker",
      cafe: "Café / Chef",
      retreat: "Retreat Center",
      distributor: "Distributor / Buyer",
      home: "Taster",
    },
  },
  ru: {
    eyebrow: "Живой паспорт · Дегустация",
    title: "Заметки о дегустации лота",
    subtitle: "Поделитесь впечатлениями о вкусе и аромате этой партии или отметьтесь как шоколатье / бариста / гость.",
    addNote: "+ Оставить заметку",
    close: "Закрыть",
    name: "Имя *",
    role: "Роль",
    city: "Город / Страна",
    emailOptional: "Email (необязательно, откроет персональный код)",
    rating: "Оценка",
    tagsLabel: "Дескрипторы (до 4)",
    comment: "Впечатления о вкусе *",
    submitNote: "Опубликовать заметку",
    submitting: "Сохранение…",
    noteSuccess: "Спасибо! Ваша дегустационная заметка опубликована в паспорте лота.",
    noNotes: "Станьте первым, кто оставит отзыв об этом урожае.",
    verified: "Проверено",
    alertEyebrow: "Новый урожай · Самора-Чинчипе",
    alertTitle: "Уведомить о следующей партии",
    alertSub: "Получите приоритетное уведомление, когда мы стабилизируем следующий микро-лот FMAD.",
    company: "Компания / Студия (необязательно)",
    whatsapp: "WhatsApp (необязательно)",
    estKg: "Ориентир объёма, кг (необязательно)",
    alertBtn: "Подписаться на урожай",
    alertDone: "Готово! Мы сообщим вам, как только выйдет новая партия.",
    reserveLink: "Смотреть лоты в наличии (B2B Reserve) →",
    shareEyebrow: "Поделиться происхождением",
    shareTitle: "Поделитесь этим паспортом лота",
    copyLink: "Скопировать ссылку",
    copied: "✓ Скопировано",
    shareWa: "Поделиться в WhatsApp",
    roles: {
      chocolatier: "Шоколатье / Мейкер",
      cafe: "Кофейня / Шеф",
      retreat: "Ретрит-центр",
      distributor: "Дистрибьютор",
      home: "Ценитель / Гость",
    },
  },
};

export function TraceRetentionPanel({ batchId, lotTitle, exclusiveBuyerName }: Props) {
  const [locale, setLocale] = useState<Locale>("es");
  const [stats, setStats] = useState<LotStats>({
    claimsCount: 0,
    reviewCount: 0,
    avgRating: 0,
    topTags: [],
  });
  const [reviews, setReviews] = useState<PassportReview[]>([]);
  const [loading, setLoading] = useState(true);

  const [myRefCode, setMyRefCode] = useState<string>("");
  const [noteOpen, setNoteOpen] = useState(false);
  const [authorName, setAuthorName] = useState("");
  const [role, setRole] = useState<TasterRole>("chocolatier");
  const [city, setCity] = useState("");
  const [email, setEmail] = useState("");
  const [rating, setRating] = useState(5);
  const [selectedTags, setSelectedTags] = useState<string[]>([]);
  const [comment, setComment] = useState("");
  const [noteBusy, setNoteBusy] = useState(false);
  const [noteError, setNoteError] = useState("");
  const [noteSuccess, setNoteSuccess] = useState(false);

  const [alertName, setAlertName] = useState("");
  const [alertCompany, setAlertCompany] = useState("");
  const [alertEmail, setAlertEmail] = useState("");
  const [alertWhatsapp, setAlertWhatsapp] = useState("");
  const [alertKg, setAlertKg] = useState("");
  const [alertBusy, setAlertBusy] = useState(false);
  const [alertError, setAlertError] = useState("");
  const [alertDone, setAlertDone] = useState(false);
  const [copied, setCopied] = useState(false);

  useEffect(() => {
    const isCacaoLovers = Boolean(exclusiveBuyerName && /cacao\s*lovers/i.test(exclusiveBuyerName));
    if (isCacaoLovers) {
      setLocale("ru");
      return;
    }
    if (typeof navigator !== "undefined") {
      const lang = (navigator.language || "").toLowerCase();
      if (lang.startsWith("ru")) setLocale("ru");
      else if (lang.startsWith("en")) setLocale("en");
      else setLocale("es");
    }
  }, [exclusiveBuyerName]);

  useEffect(() => {
    if (typeof window === "undefined") return;
    const params = new URLSearchParams(window.location.search);
    const ref = (params.get("ref") || "").trim().toUpperCase();
    if (/^(ORO|ITF)-[A-Z0-9]{4,8}$/.test(ref)) {
      const key = `itf_ref_seen_${ref}`;
      if (!window.sessionStorage.getItem(key)) {
        window.sessionStorage.setItem(key, "1");
        void fetch(`${API_BASE}/referral`, {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({ code: ref }),
        }).catch(() => {});
      }
    }
  }, []);

  useEffect(() => {
    let cancelled = false;
    setLoading(true);
    void fetch(`${API_BASE}/lot?brand=incatrail&lotId=${encodeURIComponent(batchId)}`, {
      cache: "no-store",
    })
      .then((r) => r.json())
      .then((data: { ok?: boolean; stats?: LotStats; reviews?: PassportReview[] }) => {
        if (cancelled) return;
        if (data.ok && data.stats) {
          setStats(data.stats);
          setReviews(Array.isArray(data.reviews) ? data.reviews : []);
        }
      })
      .catch(() => {})
      .finally(() => {
        if (!cancelled) setLoading(false);
      });
    return () => {
      cancelled = true;
    };
  }, [batchId]);

  const t = COPY[locale];

  const shareUrl = useMemo(() => {
    const base = `https://incatrailfoods.com/trace/${encodeURIComponent(batchId)}`;
    return myRefCode ? `${base}?ref=${encodeURIComponent(myRefCode)}` : base;
  }, [batchId, myRefCode]);

  const toggleTag = (tag: string) => {
    setSelectedTags((prev) => {
      if (prev.includes(tag)) return prev.filter((x) => x !== tag);
      if (prev.length >= 4) return prev;
      return [...prev, tag];
    });
  };

  const handleSubmitNote = async (e: React.FormEvent) => {
    e.preventDefault();
    setNoteError("");
    setNoteSuccess(false);
    if (!authorName.trim() || comment.trim().length < 4) {
      setNoteError(locale === "ru" ? "Заполните имя и текст заметки." : locale === "en" ? "Please fill in your name and tasting note." : "Completa tu nombre y nota de cata.");
      return;
    }
    setNoteBusy(true);
    try {
      let claimId: string | undefined;
      let claimSecret: string | undefined;

      if (email.trim() || authorName.trim()) {
        const claimRes = await fetch(`${API_BASE}/claim`, {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({
            brand: "incatrail",
            lotId: batchId,
            lotTitle,
            buyerName: authorName.trim(),
            city: city.trim() || undefined,
            email: email.trim() || undefined,
            role,
            locale,
            emailReminderOptIn: false,
            harvestAlertOptIn: false,
          }),
        });
        const claimData = (await claimRes.json().catch(() => ({}))) as {
          ok?: boolean;
          claim?: { id: string; referralCode: string };
          claimSecret?: string;
        };
        if (claimRes.ok && claimData.ok && claimData.claim) {
          claimId = claimData.claim.id;
          claimSecret = claimData.claimSecret;
          if (claimData.claim.referralCode) {
            setMyRefCode(claimData.claim.referralCode);
          }
        }
      }

      const revRes = await fetch(`${API_BASE}/review`, {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          brand: "incatrail",
          lotId: batchId,
          claimId,
          claimSecret,
          authorName: authorName.trim(),
          city: city.trim() || undefined,
          role,
          rating,
          tastingTags: selectedTags,
          comment: comment.trim(),
          locale,
        }),
      });
      const revData = (await revRes.json().catch(() => ({}))) as {
        ok?: boolean;
        review?: PassportReview;
        stats?: LotStats;
        error?: string;
      };
      if (!revRes.ok || !revData.ok || !revData.review) {
        setNoteError(revData.error || "Error");
        return;
      }
      setReviews((prev) => [revData.review!, ...prev]);
      if (revData.stats) setStats(revData.stats);
      setComment("");
      setSelectedTags([]);
      setNoteOpen(false);
      setNoteSuccess(true);
    } catch {
      setNoteError("Network error");
    } finally {
      setNoteBusy(false);
    }
  };

  const handleSubmitAlert = async (e: React.FormEvent) => {
    e.preventDefault();
    setAlertError("");
    if (!alertName.trim() || (!alertEmail.trim() && !alertWhatsapp.trim())) {
      setAlertError(
        locale === "ru"
          ? "Укажите имя и email или WhatsApp."
          : locale === "en"
            ? "Provide your name and email or WhatsApp."
            : "Indica tu nombre y un email o WhatsApp.",
      );
      return;
    }
    setAlertBusy(true);
    try {
      const res = await fetch(`${API_BASE}/harvest-alert`, {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          brand: "incatrail",
          lotId: batchId,
          lotTitle,
          name: alertName.trim(),
          company: alertCompany.trim() || undefined,
          email: alertEmail.trim() || undefined,
          whatsapp: alertWhatsapp.trim() || undefined,
          requestedKg: alertKg.trim() ? Number(alertKg) : undefined,
          locale,
        }),
      });
      const data = (await res.json().catch(() => ({}))) as { ok?: boolean; error?: string };
      if (!res.ok || !data.ok) {
        setAlertError(data.error || "Error");
        return;
      }
      setAlertDone(true);
    } catch {
      setAlertError("Network error");
    } finally {
      setAlertBusy(false);
    }
  };

  const handleCopyShare = async () => {
    try {
      await navigator.clipboard.writeText(shareUrl);
      setCopied(true);
      window.setTimeout(() => setCopied(false), 2000);
    } catch {
      // ignore
    }
  };

  const card = "rounded-2xl border border-white/10 bg-black/35 p-4 pb-5";

  return (
    <div id="tasting-passport" className="mt-8 space-y-4">
      <div className="flex items-center justify-between gap-2">
        <span className="text-[11px] font-semibold uppercase tracking-[0.2em] text-emerald-300/80">
          {t.eyebrow}
        </span>
        <div className="inline-flex overflow-hidden rounded-lg border border-white/15 bg-black/30 text-[11px]">
          {(["es", "en", "ru"] as const).map((code) => (
            <button
              key={code}
              type="button"
              onClick={() => setLocale(code)}
              className={`px-2.5 py-1 font-mono uppercase transition ${
                locale === code ? "bg-teal-500/30 text-teal-100" : "text-white/55 hover:text-white"
              }`}
            >
              {code}
            </button>
          ))}
        </div>
      </div>

      {/* 1. Tasting Wall */}
      <section className={card}>
        <div className="flex flex-wrap items-start justify-between gap-3">
          <div>
            <h2 className="font-serif text-xl text-teal-50">{t.title}</h2>
            <p className="mt-1 text-xs text-white/65">{t.subtitle}</p>
            {stats.reviewCount > 0 && (
              <p className="mt-2 font-mono text-xs text-amber-200">
                ★ {stats.avgRating.toFixed(1)} · {stats.reviewCount} · {stats.claimsCount} check-ins
              </p>
            )}
          </div>
          <button
            type="button"
            onClick={() => {
              setNoteOpen((o) => !o);
              setNoteSuccess(false);
            }}
            className="rounded-xl border border-teal-400/35 bg-teal-950/40 px-3 py-2 text-xs font-semibold text-teal-100 hover:bg-teal-900/50"
          >
            {noteOpen ? t.close : t.addNote}
          </button>
        </div>

        {stats.topTags.length > 0 && (
          <div className="mt-3 flex flex-wrap gap-1.5">
            {stats.topTags.map((tag) => (
              <span
                key={tag.tag}
                className="rounded-full border border-emerald-400/25 bg-emerald-950/35 px-2.5 py-0.5 font-mono text-[11px] text-emerald-200"
              >
                {tag.tag} · {tag.count}
              </span>
            ))}
          </div>
        )}

        {noteSuccess && (
          <p className="mt-3 rounded-xl border border-emerald-400/35 bg-emerald-950/40 p-3 text-xs text-emerald-100">
            {t.noteSuccess}
          </p>
        )}

        {noteOpen && (
          <form onSubmit={(e) => void handleSubmitNote(e)} className="mt-4 space-y-3 border-t border-white/10 pt-4">
            <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
              <label className="block text-xs text-white/75">
                {t.name}
                <input
                  required
                  value={authorName}
                  onChange={(e) => setAuthorName(e.target.value)}
                  className="mt-1 w-full rounded-xl border border-white/15 bg-black/40 px-3 py-2 text-sm text-white"
                  maxLength={60}
                />
              </label>
              <label className="block text-xs text-white/75">
                {t.role}
                <select
                  value={role}
                  onChange={(e) => setRole(e.target.value as TasterRole)}
                  className="mt-1 w-full rounded-xl border border-white/15 bg-[#091c12] px-3 py-2 text-sm text-white"
                >
                  {(Object.keys(t.roles) as TasterRole[]).map((key) => (
                    <option key={key} value={key}>
                      {t.roles[key]}
                    </option>
                  ))}
                </select>
              </label>
              <label className="block text-xs text-white/75">
                {t.city}
                <input
                  value={city}
                  onChange={(e) => setCity(e.target.value)}
                  className="mt-1 w-full rounded-xl border border-white/15 bg-black/40 px-3 py-2 text-sm text-white"
                  maxLength={80}
                />
              </label>
              <label className="block text-xs text-white/75">
                {t.emailOptional}
                <input
                  type="email"
                  value={email}
                  onChange={(e) => setEmail(e.target.value)}
                  className="mt-1 w-full rounded-xl border border-white/15 bg-black/40 px-3 py-2 text-sm text-white"
                  maxLength={160}
                />
              </label>
            </div>

            <div className="flex items-center gap-2">
              <span className="text-xs text-white/75">{t.rating}:</span>
              {[1, 2, 3, 4, 5].map((star) => (
                <button
                  key={star}
                  type="button"
                  onClick={() => setRating(star)}
                  className={`text-xl leading-none ${rating >= star ? "text-amber-300" : "text-white/25"}`}
                >
                  ★
                </button>
              ))}
            </div>

            <div>
              <p className="text-xs text-white/75">{t.tagsLabel}</p>
              <div className="mt-1.5 flex flex-wrap gap-1.5">
                {TAGS[locale].map((tag) => (
                  <button
                    key={tag}
                    type="button"
                    onClick={() => toggleTag(tag)}
                    className={`rounded-full border px-2.5 py-1 text-[11px] transition ${
                      selectedTags.includes(tag)
                        ? "border-teal-300 bg-teal-500/30 text-teal-50"
                        : "border-white/15 bg-black/25 text-white/65 hover:text-white"
                    }`}
                  >
                    {tag}
                  </button>
                ))}
              </div>
            </div>

            <label className="block text-xs text-white/75">
              {t.comment}
              <textarea
                rows={3}
                required
                value={comment}
                onChange={(e) => setComment(e.target.value)}
                className="mt-1 w-full rounded-xl border border-white/15 bg-black/40 px-3 py-2 text-sm text-white"
                maxLength={600}
              />
            </label>

            {noteError && <p className="text-xs text-red-300">{noteError}</p>}

            <button
              type="submit"
              disabled={noteBusy}
              className="rounded-xl bg-emerald-600 px-4 py-2 text-xs font-semibold text-white hover:bg-emerald-500 disabled:opacity-50"
            >
              {noteBusy ? t.submitting : t.submitNote}
            </button>
          </form>
        )}

        <div className="mt-4 space-y-2.5">
          {loading ? (
            <p className="text-xs text-white/50">…</p>
          ) : reviews.length === 0 ? (
            <p className="text-xs text-white/55">{t.noNotes}</p>
          ) : (
            reviews.map((rev) => (
              <article
                key={rev.id}
                className="rounded-xl border border-white/10 bg-black/25 p-3 text-xs text-white/85"
              >
                <div className="flex flex-wrap items-center justify-between gap-2">
                  <div>
                    <span className="font-semibold text-white">{rev.authorName}</span>
                    {rev.city ? <span className="text-white/50"> · {rev.city}</span> : null}
                    {rev.verifiedPurchase && (
                      <span className="ml-2 rounded bg-emerald-500/20 px-1.5 py-0.5 font-mono text-[10px] text-emerald-200">
                        ✓ {t.verified}
                      </span>
                    )}
                  </div>
                  <span className="text-amber-300">
                    {"★".repeat(rev.rating)}
                    {"☆".repeat(Math.max(0, 5 - rev.rating))}
                  </span>
                </div>
                <p className="mt-1.5 leading-relaxed text-white/80">{rev.comment}</p>
                {rev.tastingTags.length > 0 && (
                  <div className="mt-2 flex flex-wrap gap-1">
                    {rev.tastingTags.map((tag) => (
                      <span
                        key={tag}
                        className="rounded bg-white/10 px-2 py-0.5 font-mono text-[10px] text-teal-100"
                      >
                        {tag}
                      </span>
                    ))}
                  </div>
                )}
              </article>
            ))
          )}
        </div>
      </section>

      {/* 2. Next-Harvest Priority Alert */}
      <section className={card}>
        <p className="text-[11px] font-semibold uppercase tracking-wider text-amber-300">
          {t.alertEyebrow}
        </p>
        <h3 className="mt-1 font-serif text-xl text-amber-50">{t.alertTitle}</h3>
        <p className="mt-1 text-xs text-white/65">{t.alertSub}</p>

        {alertDone ? (
          <div className="mt-3 rounded-xl border border-emerald-400/35 bg-emerald-950/35 p-3 text-xs text-emerald-100">
            <p>{t.alertDone}</p>
            <Link href="/products" className="mt-2 inline-block font-semibold text-teal-300 underline">
              {t.reserveLink}
            </Link>
          </div>
        ) : (
          <form onSubmit={(e) => void handleSubmitAlert(e)} className="mt-3 space-y-2.5">
            <div className="grid grid-cols-1 gap-2.5 sm:grid-cols-2">
              <input
                required
                placeholder={t.name}
                value={alertName}
                onChange={(e) => setAlertName(e.target.value)}
                className="rounded-xl border border-white/15 bg-black/40 px-3 py-2 text-xs text-white placeholder:text-white/40"
              />
              <input
                placeholder={t.company}
                value={alertCompany}
                onChange={(e) => setAlertCompany(e.target.value)}
                className="rounded-xl border border-white/15 bg-black/40 px-3 py-2 text-xs text-white placeholder:text-white/40"
              />
              <input
                type="email"
                placeholder="Email"
                value={alertEmail}
                onChange={(e) => setAlertEmail(e.target.value)}
                className="rounded-xl border border-white/15 bg-black/40 px-3 py-2 text-xs text-white placeholder:text-white/40"
              />
              <input
                placeholder={t.whatsapp}
                value={alertWhatsapp}
                onChange={(e) => setAlertWhatsapp(e.target.value)}
                className="rounded-xl border border-white/15 bg-black/40 px-3 py-2 text-xs text-white placeholder:text-white/40"
              />
            </div>
            <div className="flex flex-wrap items-center gap-2.5">
              <input
                type="number"
                min="0"
                step="0.5"
                placeholder={t.estKg}
                value={alertKg}
                onChange={(e) => setAlertKg(e.target.value)}
                className="w-52 rounded-xl border border-white/15 bg-black/40 px-3 py-2 text-xs text-white placeholder:text-white/40"
              />
              <button
                type="submit"
                disabled={alertBusy}
                className="rounded-xl bg-amber-500/85 px-4 py-2 text-xs font-semibold text-black hover:bg-amber-400 disabled:opacity-50"
              >
                {alertBusy ? t.submitting : t.alertBtn}
              </button>
            </div>
            {alertError && <p className="text-xs text-red-300">{alertError}</p>}
          </form>
        )}
      </section>

      {/* 3. Share Verified Origin Passport */}
      <section className={card}>
        <p className="text-[11px] font-semibold uppercase tracking-wider text-teal-300">
          {t.shareEyebrow}
        </p>
        <h3 className="mt-1 font-serif text-lg text-teal-50">{t.shareTitle}</h3>
        {myRefCode && (
          <p className="mt-1 font-mono text-xs text-amber-200">
            Code: {myRefCode}
          </p>
        )}
        <div className="mt-3 flex flex-wrap gap-2">
          <button
            type="button"
            onClick={() => void handleCopyShare()}
            className="rounded-xl border border-teal-400/35 bg-teal-950/35 px-3.5 py-2 text-xs font-medium text-teal-100 hover:bg-teal-900/50"
          >
            {copied ? t.copied : t.copyLink}
          </button>
          <a
            href={`https://wa.me/?text=${encodeURIComponent(`${lotTitle} (${batchId}): ${shareUrl}`)}`}
            target="_blank"
            rel="noopener noreferrer"
            className="rounded-xl border border-emerald-400/35 bg-emerald-950/35 px-3.5 py-2 text-xs font-medium text-emerald-100 hover:bg-emerald-900/50"
          >
            {t.shareWa} ↗
          </a>
        </div>
      </section>
    </div>
  );
}
