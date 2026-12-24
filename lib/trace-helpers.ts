export type TraceProductType = "purple_gold" | "fermented";

export type TraceBurnStage =
  | "intake"
  | "fmad_thermal_shock"
  | "drying_stabilized"
  | "packaging"
  | "almacen_nft";

export type TraceGeo = {
  lat: number;
  lng: number;
  accuracyM?: number;
  altitudeM?: number;
  capturedAt?: number;
};

export type TraceBurnEvent = {
  stage: TraceBurnStage;
  txHash: string;
  amountTznk: number;
  timestamp: number;
  testMode?: boolean;
};

export type TraceIntake = {
  farmerId?: string;
  communityId?: string;
  farmerName: string;
  farmerWallet?: string;
  community: string;
  harvestDate: string;
  rawWeightKg: number;
  variety: string;
  chakraLocationGeo?: TraceGeo;
  photos?: string[];
  recoleccion?: {
    farmerId?: string;
    communityId?: string;
    location?: TraceGeo;
    capturedAt?: number;
    photos?: string[];
  };
  pesaje?: {
    netWeightKg?: number;
    grossWeightKg?: number;
    tareKg?: number;
    location?: TraceGeo;
    capturedAt?: number;
    transitDurationMinutes?: number;
    photos?: string[];
    receiptPhotos?: string[];
  };
};

export type TraceFmadProtocol = {
  operatorName: string;
  dryingOperatorName?: string;
  thermalShockTempC: number;
  vacuumPressureMbar?: number;
  vacuumPressureMbarMin?: number;
  vacuumPressureMbarMax?: number;
  purpleCutConfirmation: boolean;
  secondaryDryingTempC: number;
  finalMoisturePercent: number;
  dryWeightKg: number;
  photos?: string[];
  purpleCutPhotos?: string[];
  warehouseDelivery?: {
    arrivalTimestamp?: number;
    arrivalLocation?: TraceGeo;
    coldRoomConfirmed?: boolean;
    storagePhotos?: string[];
  };
};

export type TracePackaging = {
  packageNetWeightKg: number;
  totalPackages: number;
  productPackagingTempC: number;
  productPackagingTempPhotos?: string[];
  sampleRetained: boolean;
  vacuumSeal: boolean;
  vacuumSealPhotos?: string[];
  shelfLifeDays?: number;
  packagedAt?: number;
};

export type TracePhotoLedgerEntry = {
  stage: string;
  url: string;
  capturedAt: number;
  storyNote?: string;
};

export type TraceNftAssetRecord = {
  tokenId: string;
  contract?: string;
  txHash?: string;
  metadataUri?: string;
  recipientWallet?: string;
  mintedAt?: number;
  metadata?: Record<string, string | number | boolean>;
};

export type TraceExclusiveBuyer = {
  displayName: string;
  websiteUrl: string;
  websiteLabel: string;
  walletAddress: string;
  photoUrl: string;
  nftContract?: string;
  baseProfileUrl?: string;
  basescanWalletUrl?: string;
  openseaWalletUrl?: string;
};

export type TracePhytosanitaryCertificate = {
  certificateNumber: string;
  authority: string;
  issueDate: string;
  originPlace: string;
  destinationCountry: string;
  entryPoint: string;
  transportMode: string;
  botanicalName: string;
  packagesSummary: string;
  verificationUrl: string;
  imageUrl: string;
};

export type TraceBatchLot = {
  id: string;
  productType?: TraceProductType;
  status: string;
  traceSubStatus?: string;
  updatedAt?: number;
  timelineEditedAt?: number;
  intake?: TraceIntake;
  fmadProtocol?: TraceFmadProtocol;
  packaging?: TracePackaging;
  burnEvents?: TraceBurnEvent[];
  totalTznkBurned?: number;
  pendingBurnStages?: TraceBurnStage[];
  easAttestations?: {
    harvestUid?: string;
    fmadUid?: string;
    finalLotUid?: string;
  };
  nftTokenId?: string;
  nftAsset?: TraceNftAssetRecord;
  exclusiveBuyer?: TraceExclusiveBuyer;
  phytosanitaryCertificate?: TracePhytosanitaryCertificate;
  qrCodeUrl?: string;
  stickerImageUrl?: string;
  buyerStory?: string;
  protocolViolation?: boolean;
  photoLedger?: TracePhotoLedgerEntry[];
};

export type TraceEntity = {
  id: string;
  kind: "farmer" | "operator" | "community";
  name: string;
  photoUrl?: string;
  photoUrls?: string[];
  biography?: string;
  socialUrl?: string;
  walletAddress?: string;
  walletLink?: string;
  geo?: TraceGeo;
  isGeoLocked?: boolean;
};

export type TraceLotStickerThumb = {
  id: string;
  stickerImageUrl?: string;
  status: string;
};

export const TRACE_PRODUCT_LABEL: Record<TraceProductType, string> = {
  purple_gold: "Purple Gold (sin fermentar)",
  fermented: "Cacao Fermentado",
};

export const TRACE_BASESCAN_URL = "https://basescan.org";
export const TRACE_EAS_EXPLORER_URL = "https://base.easscan.org";
export const TRACE_BURN_TZNK = 500;

export const OCTOBER_2026_BUYER_WALLET = "0x830a5dbeCcf2cc94a0Ac995000e1b316186def09";
export const OCTOBER_2026_NFT_CONTRACT = "0x65BE637362fE8f2B12907CdfAdEe5c14d2DF93C3";
export const OCTOBER_2026_BUYER_WEBSITE = "https://cacao-lovers.ru/";
export const OCTOBER_2026_BUYER_PHOTO_LOCAL = "/media/cacao/cacao-lovers-buyer.jpg";
export const OCTOBER_2026_PHYTO_IMAGE_LOCAL = "/media/cacao/certificado-fitosanitario-oct-2026.png";
export const OCTOBER_2026_BRAND_PACK_PDF = "/cacao-lovers-octubre-2026-brand-pack-ru.pdf";
export const OCTOBER_2026_CLIENT_GUIDE_PDF = "/cacao-lovers-client-guide-ru.pdf";

export const OCTOBER_2026_EXCLUSIVE_BUYER: TraceExclusiveBuyer = {
  displayName: "Cacao Lovers",
  websiteUrl: OCTOBER_2026_BUYER_WEBSITE,
  websiteLabel: "cacao-lovers.ru",
  walletAddress: OCTOBER_2026_BUYER_WALLET,
  photoUrl: OCTOBER_2026_BUYER_PHOTO_LOCAL,
  nftContract: OCTOBER_2026_NFT_CONTRACT,
  baseProfileUrl: `https://base.app/profile/${OCTOBER_2026_BUYER_WALLET}`,
  basescanWalletUrl: `https://basescan.org/address/${OCTOBER_2026_BUYER_WALLET}`,
  openseaWalletUrl: `https://opensea.io/${OCTOBER_2026_BUYER_WALLET}`,
};

export const OCTOBER_2026_PHYTO_CERT: TracePhytosanitaryCertificate = {
  certificateNumber: "17566799630012614661P",
  authority: "Agencia de Regulación y Control Fito y Zoosanitario (Agrocalidad · Gobierno del Ecuador)",
  issueDate: "2026-11-01",
  originPlace: "Ecuador, Guayas",
  destinationCountry: "Russian Federation",
  entryPoint: "Saint Petersburg",
  transportMode: "Maritime",
  botanicalName: "Theobroma cacao",
  packagesSummary: "Cocoa beans whole dried · 38 Box · 570 kg net",
  verificationUrl: "https://guia.agrocalidad.gob.ec/agrodb/aplicaciones/publico/",
  imageUrl: OCTOBER_2026_PHYTO_IMAGE_LOCAL,
};

const OCTOBER_2026_LOT_ID_RE = /(?:^|[-_\s/])(\d{1,2})[_/-]10[_/-]2026(?:\b|-|$)/i;
const OCTOBER_2026_DATE_RE = /(?:^|\b)2026-10(?:-\d{2})?(?:\b|$)/;

export function sanitizeTraceBatchId(raw: string): string {
  return raw
    .trim()
    .toUpperCase()
    .replace(/\//g, "_")
    .replace(/[^A-Z0-9_\-]/g, "")
    .slice(0, 80);
}

export function canonicalTraceUrl(batchId: string): string {
  const safe = sanitizeTraceBatchId(batchId) || batchId.trim();
  return `https://www.incatrailfoods.com/trace/${encodeURIComponent(safe)}`;
}

const TRACE_MEDIA_ALLOWED_PREFIXES = [
  "https://storage.googleapis.com/tzunki-2071c.firebasestorage.app/",
  "https://firebasestorage.googleapis.com/v0/b/tzunki-2071c.firebasestorage.app/",
];

export function proxyTraceMediaUrl(url?: string | null): string {
  const clean = (url || "").trim();
  if (!clean) return "";
  if (clean.startsWith("/")) return clean;
  if (TRACE_MEDIA_ALLOWED_PREFIXES.some((prefix) => clean.startsWith(prefix))) {
    return `/api/trace-media?url=${encodeURIComponent(clean)}`;
  }
  return clean;
}

export function shortWalletAddress(addr: string): string {
  const clean = (addr || "").trim();
  if (clean.length <= 12) return clean;
  return `${clean.slice(0, 6)}…${clean.slice(-4)}`;
}

export function isOctober2026TraceLot(
  lotOrId?: string | Pick<TraceBatchLot, "id" | "intake"> | null,
): boolean {
  if (!lotOrId) return false;
  if (typeof lotOrId === "string") return OCTOBER_2026_LOT_ID_RE.test(lotOrId.trim());
  return (
    OCTOBER_2026_LOT_ID_RE.test((lotOrId.id || "").trim()) ||
    OCTOBER_2026_DATE_RE.test((lotOrId.intake?.harvestDate || "").trim())
  );
}

export function resolveTraceExclusiveBuyer(
  lot?: TraceBatchLot | null,
): TraceExclusiveBuyer | null {
  if (!lot || !isOctober2026TraceLot(lot) && !lot.exclusiveBuyer) return null;
  if (lot.exclusiveBuyer) {
    return {
      ...OCTOBER_2026_EXCLUSIVE_BUYER,
      ...lot.exclusiveBuyer,
      // Always serve local buyer portrait on incatrailfoods.com (never hit tzunki.com).
      photoUrl: isOctober2026TraceLot(lot)
        ? OCTOBER_2026_BUYER_PHOTO_LOCAL
        : proxyTraceMediaUrl(lot.exclusiveBuyer.photoUrl),
    };
  }
  return OCTOBER_2026_EXCLUSIVE_BUYER;
}

export function resolveTracePhytosanitaryCertificate(
  lot?: TraceBatchLot | null,
): TracePhytosanitaryCertificate | null {
  if (!lot || (!isOctober2026TraceLot(lot) && !lot.phytosanitaryCertificate)) return null;
  if (lot.phytosanitaryCertificate) {
    return {
      ...OCTOBER_2026_PHYTO_CERT,
      ...lot.phytosanitaryCertificate,
      // Always serve local certificate scan on incatrailfoods.com.
      imageUrl: isOctober2026TraceLot(lot)
        ? OCTOBER_2026_PHYTO_IMAGE_LOCAL
        : proxyTraceMediaUrl(lot.phytosanitaryCertificate.imageUrl),
    };
  }
  return OCTOBER_2026_PHYTO_CERT;
}

export function buildTraceBuyerLinks(buyer: TraceExclusiveBuyer, nftTokenId?: string | null) {
  const wallet = buyer.walletAddress.trim();
  const contract = buyer.nftContract?.trim() || OCTOBER_2026_NFT_CONTRACT;
  const tid = (nftTokenId || "").trim();
  return {
    websiteUrl: buyer.websiteUrl,
    websiteLabel:
      buyer.websiteLabel || buyer.websiteUrl.replace(/^https?:\/\//i, "").replace(/\/$/, ""),
    basescanWalletUrl: buyer.basescanWalletUrl || `${TRACE_BASESCAN_URL}/address/${wallet}`,
    baseProfileUrl: buyer.baseProfileUrl || `https://base.app/profile/${wallet}`,
    openseaWalletUrl: buyer.openseaWalletUrl || `https://opensea.io/${wallet}`,
    basescanNftUrl: tid
      ? `${TRACE_BASESCAN_URL}/nft/${contract}/${encodeURIComponent(tid)}`
      : null,
    openseaNftUrl: tid
      ? `https://opensea.io/item/base/${contract}/${encodeURIComponent(tid)}`
      : null,
    shortWallet: shortWalletAddress(wallet),
  };
}

export type TraceStoryLocale = "es" | "ru" | "en";

export function buildOctober2026TraceStory(lot: TraceBatchLot, locale: TraceStoryLocale) {
  const lotCode = displayTraceLotId(lot.id);
  const isPurple = (lot.productType || "purple_gold") !== "fermented";
  const community = lot.intake?.community?.trim() || "Zamora-Chinchipe";
  const farmer = lot.intake?.farmerName?.trim() || "";
  const harvestDate = lot.intake?.harvestDate?.trim() || "2026-10";
  const netKg =
    lot.packaging?.totalPackages && lot.packaging?.packageNetWeightKg
      ? Math.round(lot.packaging.totalPackages * lot.packaging.packageNetWeightKg * 10) / 10
      : lot.fmadProtocol?.dryWeightKg;
  const moisture = lot.fmadProtocol?.finalMoisturePercent;
  const nft = (lot.nftTokenId || lot.nftAsset?.tokenId || "").trim();
  const burned = Number(lot.totalTznkBurned || 0);
  const shortWallet = shortWalletAddress(OCTOBER_2026_BUYER_WALLET);
  const certNo = OCTOBER_2026_PHYTO_CERT.certificateNumber;

  if (locale === "ru") {
    const productDesc = isPurple
      ? "живого неферментированного какао Purple Gold (0% ферментации, технология FMAD)"
      : "отборного эквадорского ферментированного какао";
    const originLine = farmer ? `${community} (${farmer})` : community;
    const weightPart = netKg ? `, объём партии ${netKg} кг` : "";
    const moistPart = moisture ? `, влажность ${moisture}%` : "";
    const burnedPart =
      burned > 0
        ? ` На этом лоте безвозвратно сожжено ${burned.toLocaleString("ru-RU")} $TZNK в поддержку семей Шуар и охраны амазонского леса.`
        : "";
    return {
      kicker: "Эксклюзивная партия · Октябрь 2026",
      title: "Cacao Lovers — единственный хранитель этого лота и его NFT",
      paragraphs: [
        `Лот ${lotCode} — часть исторической октябрьской поставки ${productDesc}, собранного ${harvestDate} в экосистеме ${originLine}, провинция Самора-Чинчипе, Эквадор${weightPart}${moistPart}. Весь урожай напрямую перешёл от производителей Амазонии к единственному покупателю — Cacao Lovers (cacao-lovers.ru).`,
        `Право владения и цифровая история лота закреплены в сети Base L2${nft ? ` уникальным NFT #${nft}` : ""} на кошельке ${shortWallet}. Каждый этап — от дерева и GPS-координат сбора до стабилизации и упаковки — открыт для независимой проверки без посредников.${burnedPart}`,
        `Экспортная чистота подтверждена официальным фитосанитарным сертификатом Agrocalidad Эквадора Nº ${certNo} (прямая морская отправка из Эквадора в Санкт-Петербург, 38 коробок / 570 кг нетто). Покупая этот какао у Cacao Lovers, вы держите в руках проверенный дар Амазонии с чистой родословной.`,
      ],
      highlights: [
        { label: "Покупатель", value: "cacao-lovers.ru" },
        { label: "Кошелёк Base", value: shortWallet },
        { label: "NFT лота", value: nft ? `#${nft} · Base L2` : "Base L2" },
        { label: "Сертификат", value: `Nº ${certNo}` },
      ],
      shareText: (pageUrl: string) =>
        [
          `Лот ${lotCode} — эксклюзивное какао из Амазонии (Эквадор, Самора-Чинчипе) для Cacao Lovers (https://cacao-lovers.ru/).`,
          isPurple
            ? "Purple Gold · 0% ферментации · технология бережной стабилизации FMAD."
            : "Отборное ферментированное какао кооперативов Эквадора.",
          `Уникальный NFT${nft ? ` #${nft}` : ""} в сети Base · кошелёк ${shortWallet}.`,
          `Официальный фитосанитарный сертификат Agrocalidad Nº ${certNo}.`,
          `Проверить происхождение онлайн: ${pageUrl}`,
        ].join("\n"),
    };
  }

  if (locale === "en") {
    const productDesc = isPurple
      ? "living unfermented Purple Gold cacao (0% fermentation, FMAD stabilization)"
      : "select Ecuadorian fermented cacao";
    const originLine = farmer ? `${community} (${farmer})` : community;
    const weightPart = netKg ? `, ${netKg} kg lot weight` : "";
    const moistPart = moisture ? `, ${moisture}% moisture` : "";
    const burnedPart =
      burned > 0
        ? ` ${burned.toLocaleString("en-US")} $TZNK were permanently burned on-chain to support Shuar families and Amazon conservation.`
        : "";
    return {
      kicker: "Exclusive Custody · October 2026 Harvest",
      title: "Cacao Lovers — Exclusive Buyer & Unique NFT Holder",
      paragraphs: [
        `Lot ${lotCode} belongs to the October 2026 release of ${productDesc}, harvested on ${harvestDate} in ${originLine}, Zamora-Chinchipe, Ecuador${weightPart}${moistPart}. This harvest moved directly from Amazonian guardians to one exclusive buyer: Cacao Lovers (cacao-lovers.ru).`,
        `Its verified provenance is permanently recorded on Base L2${nft ? ` via unique NFT #${nft}` : ""} linked to wallet ${shortWallet}. Every milestone — from grove coordinates to stabilization and packaging — is publicly auditable on-chain.${burnedPart}`,
        `Export integrity is backed by Ecuador's official Agrocalidad Phytosanitary Export Certificate Nº ${certNo} (direct maritime shipment from Ecuador to Saint Petersburg, 38 boxes / 570 kg net).`,
      ],
      highlights: [
        { label: "Exclusive Buyer", value: "cacao-lovers.ru" },
        { label: "Base Wallet", value: shortWallet },
        { label: "Unique NFT", value: nft ? `#${nft} · Base L2` : "Base L2" },
        { label: "Phyto Cert", value: `Nº ${certNo}` },
      ],
      shareText: (pageUrl: string) =>
        [
          `Lot ${lotCode} — exclusive Ecuadorian Amazon cacao curated for Cacao Lovers (https://cacao-lovers.ru/).`,
          isPurple
            ? "Purple Gold · 0% fermentation · FMAD low-temp stabilization."
            : "Select Ecuadorian fermented origin cacao.",
          `Unique Base L2 NFT${nft ? ` #${nft}` : ""} · wallet ${shortWallet}.`,
          `Agrocalidad Phytosanitary Certificate Nº ${certNo}.`,
          `Verify full origin passport: ${pageUrl}`,
        ].join("\n"),
    };
  }

  const productDesc = isPurple
    ? "cacao vivo sin fermentar Purple Gold (0% fermentación, tecnología FMAD)"
    : "cacao ecuatoriano fermentado de selección";
  const originLine = farmer ? `${community} (${farmer})` : community;
  const weightPart = netKg ? `, volumen de ${netKg} kg` : "";
  const moistPart = moisture ? `, humedad ${moisture}%` : "";
  const burnedPart =
    burned > 0
      ? ` En este lote se quemaron de forma permanente ${burned.toLocaleString("es-EC")} $TZNK en apoyo a las familias Shuar y la conservación de la Amazonía.`
      : "";
  return {
    kicker: "Custodia exclusiva · Cosecha octubre 2026",
    title: "Cacao Lovers — único comprador y titular del NFT de este lote",
    paragraphs: [
      `El lote ${lotCode} forma parte de la edición histórica de octubre 2026 de ${productDesc}, cosechado el ${harvestDate} en ${originLine}, Zamora-Chinchipe, Ecuador${weightPart}${moistPart}. Toda la cosecha pasó directamente desde la Amazonía a un único comprador exclusivo: Cacao Lovers (cacao-lovers.ru).`,
      `La trazabilidad y custodia digital quedan registradas en Base L2${nft ? ` mediante el NFT único #${nft}` : ""} en la billetera ${shortWallet}. Cada etapa — desde la finca y las coordenadas GPS hasta la estabilización y el envasado — puede verificarse de forma pública e independiente.${burnedPart}`,
      `La exportación cuenta con el Certificado Fitosanitario oficial de Agrocalidad (Gobierno del Ecuador) Nº ${certNo}, correspondiente al envío marítimo directo desde Ecuador hacia San Petersburgo (38 cajas / 570 kg netos).`,
    ],
    highlights: [
      { label: "Comprador", value: "cacao-lovers.ru" },
      { label: "Billetera Base", value: shortWallet },
      { label: "NFT del lote", value: nft ? `#${nft} · Base L2` : "Base L2" },
      { label: "Certificado", value: `Nº ${certNo}` },
    ],
    shareText: (pageUrl: string) =>
      [
        `Lote ${lotCode} — cacao exclusivo de la Amazonía ecuatoriana para Cacao Lovers (https://cacao-lovers.ru/).`,
        isPurple
          ? "Purple Gold · 0% fermentación · tecnología FMAD."
          : "Cacao fermentado de origen ecuatoriano.",
        `NFT único${nft ? ` #${nft}` : ''} en Base L2 · wallet ${shortWallet}.`,
        `Certificado fitosanitario Agrocalidad Nº ${certNo}.`,
        `Verificar trazabilidad completa: ${pageUrl}`,
      ].join("\n"),
  };
}

export function displayTraceLotId(raw: string): string {
  return raw.replace(/_/g, "/");
}

export function formatTraceGeo(geo: TraceGeo): string {
  const lat = geo.lat.toFixed(5);
  const lng = geo.lng.toFixed(5);
  const alt =
    typeof geo.altitudeM === "number" && Number.isFinite(geo.altitudeM)
      ? ` · ${Math.round(geo.altitudeM)} m`
      : "";
  return `${lat}, ${lng}${alt}`;
}

export function googleMapsSatelliteUrl(lat: number, lng: number): string {
  return `https://www.google.com/maps/@?api=1&map_action=map&center=${lat},${lng}&zoom=18&basemap=satellite`;
}

export function formatBabaToDryRatio(
  rawKg?: number,
  dryKg?: number,
): string | null {
  if (!rawKg || !dryKg || !Number.isFinite(rawKg) || !Number.isFinite(dryKg) || dryKg <= 0) {
    return null;
  }
  return `${(rawKg / dryKg).toFixed(2)} : 1`;
}

export function formatEcuadorClock(ms: number): string {
  if (!Number.isFinite(ms)) return "—";
  try {
    return new Intl.DateTimeFormat("es-EC", {
      timeZone: "America/Guayaquil",
      day: "2-digit",
      month: "2-digit",
      year: "numeric",
      hour: "2-digit",
      minute: "2-digit",
      second: "2-digit",
      hour12: false,
    }).format(new Date(ms));
  } catch {
    return new Date(ms).toLocaleString("es-EC");
  }
}

export function resolveShelfLifeDays(raw?: number): number {
  if (typeof raw === "number" && Number.isFinite(raw) && raw >= 1 && raw <= 3650) {
    return Math.round(raw);
  }
  return 730;
}

export function formatExpiryDate(packagedAt: number, shelfLifeDays: number): string {
  const d = new Date(packagedAt + shelfLifeDays * 86_400_000);
  return d.toISOString().slice(0, 10);
}

export function burnStageLabel(
  stage: TraceBurnStage,
  product: TraceProductType = "purple_gold",
): string {
  switch (stage) {
    case "intake":
      return product === "fermented" ? "Compra / recepción" : "Origen / cosecha";
    case "fmad_thermal_shock":
      return product === "fermented" ? "Esterilización / dosificado" : "FMAD · termoshock";
    case "drying_stabilized":
      return "Secado estabilizado";
    case "packaging":
      return "Envase y sellado";
    case "almacen_nft":
      return "Almacén · acuñación NFT";
  }
}

export function stagesForProduct(product: TraceProductType = "purple_gold"): TraceBurnStage[] {
  if (product === "fermented") {
    return ["intake", "fmad_thermal_shock", "packaging"];
  }
  return ["intake", "fmad_thermal_shock", "drying_stabilized", "packaging"];
}

export function isSyntheticBurn(e: TraceBurnEvent): boolean {
  if (e.testMode) return true;
  const h = (e.txHash || "").trim().toLowerCase();
  if (!h) return true;
  if (h.startsWith("test:") || h.startsWith("offline:") || h.startsWith("0x0000000000")) {
    return true;
  }
  return false;
}

export function isOnChainBurn(e: TraceBurnEvent): boolean {
  return Boolean(e.txHash?.trim()) && !isSyntheticBurn(e);
}

export function lotBurnProgress(lot: TraceBatchLot) {
  const required = stagesForProduct(lot.productType ?? "purple_gold");
  const onChain: TraceBurnStage[] = [];
  const syntheticOnly: TraceBurnStage[] = [];
  const pending: TraceBurnStage[] = [];
  for (const stage of required) {
    const e = lot.burnEvents?.find((x) => x.stage === stage);
    if (e && isOnChainBurn(e)) onChain.push(stage);
    else if (e && isSyntheticBurn(e)) syntheticOnly.push(stage);
    else pending.push(stage);
  }
  return {
    required,
    onChain,
    syntheticOnly,
    pending,
    allOnChain:
      pending.length === 0 && syntheticOnly.length === 0 && onChain.length === required.length,
  };
}

function uniq(urls: string[] | undefined): string[] {
  return (urls || []).filter((u, i, a) => Boolean(u) && a.indexOf(u) === i);
}

export function stagePhotosFor(lot: TraceBatchLot) {
  const whUrls = uniq(lot.fmadProtocol?.warehouseDelivery?.storagePhotos);
  const warehouseSet = new Set(whUrls);
  const purpleSet = new Set(lot.fmadProtocol?.purpleCutPhotos || []);
  const ledger = (stage: string) =>
    uniq((lot.photoLedger || []).filter((p) => p.stage === stage).map((p) => p.url));

  const rec = uniq(lot.intake?.recoleccion?.photos);
  const recFinal = rec.length ? rec : ledger("intake").slice(0, 12);
  const pes = uniq(lot.intake?.pesaje?.photos);
  const recpt = uniq(lot.intake?.pesaje?.receiptPhotos);
  const intakeCombined = uniq([...recFinal, ...pes, ...recpt]);
  const intake = intakeCombined.length ? intakeCombined : uniq(lot.intake?.photos);

  const fmadProto = uniq(lot.fmadProtocol?.photos).filter(
    (u) => !purpleSet.has(u) && !warehouseSet.has(u),
  );
  const fmad = fmadProto.length
    ? fmadProto
    : ledger("fmad_thermal_shock").filter((u) => !purpleSet.has(u) && !warehouseSet.has(u));

  const specialPack = new Set([
    ...(lot.packaging?.productPackagingTempPhotos || []),
    ...(lot.packaging?.vacuumSealPhotos || []),
  ]);
  const pack = ledger("packaging").filter((u) => !specialPack.has(u));

  return {
    intake,
    warehouse: whUrls,
    fmad,
    purple: uniq(lot.fmadProtocol?.purpleCutPhotos),
    drying: ledger("drying_stabilized"),
    pack,
    packagingTemp: uniq(lot.packaging?.productPackagingTempPhotos),
    vacuum: uniq(lot.packaging?.vacuumSealPhotos),
  };
}

export type TraceMilestone = {
  id: string;
  label: string;
  timestampMs: number;
};

export type TraceSegment = {
  fromId: string;
  toId: string;
  labelFrom: string;
  labelTo: string;
  durationLabel: string;
};

function formatDurationMs(ms: number): string {
  if (!Number.isFinite(ms) || ms < 0) return "—";
  const totalMin = Math.floor(ms / 60_000);
  const days = Math.floor(totalMin / (60 * 24));
  const hours = Math.floor((totalMin % (60 * 24)) / 60);
  const mins = totalMin % 60;
  const parts: string[] = [];
  if (days > 0) parts.push(`${days} d`);
  if (hours > 0) parts.push(`${hours} h`);
  if (mins > 0 || parts.length === 0) parts.push(`${mins} min`);
  return parts.join(" ");
}

export function buildTraceTimeline(lot: TraceBatchLot) {
  const product: TraceProductType = lot.productType || "purple_gold";
  const stages = stagesForProduct(product);
  const milestones: TraceMilestone[] = [];
  const fermented = product === "fermented";

  const push = (id: string, label: string, ts?: number) => {
    if (ts && Number.isFinite(ts)) milestones.push({ id, label, timestampMs: ts });
  };
  const burnTs = (stage: TraceBurnStage) => {
    const e = lot.burnEvents?.find((x) => x.stage === stage);
    return e?.timestamp && Number.isFinite(e.timestamp) ? e.timestamp : undefined;
  };

  if (!fermented) {
    push("recoleccion", "Recolección finca (1A)", lot.intake?.recoleccion?.capturedAt);
  }
  push(
    fermented ? "compra" : "origen_fijado",
    fermented ? "Compra / recepción" : "Origen fijado / pesaje (1B)",
    lot.intake?.pesaje?.capturedAt ?? burnTs("intake"),
  );
  if (!fermented) {
    push(
      "almacen",
      "Entrega almacén · cámara fría 4°C",
      lot.fmadProtocol?.warehouseDelivery?.arrivalTimestamp,
    );
  }
  if (stages.includes("fmad_thermal_shock")) {
    push("fmad_thermal_shock", burnStageLabel("fmad_thermal_shock", product), burnTs("fmad_thermal_shock"));
  }
  if (stages.includes("drying_stabilized")) {
    push("drying_stabilized", burnStageLabel("drying_stabilized"), burnTs("drying_stabilized"));
  }
  if (stages.includes("packaging")) {
    push("packaging", burnStageLabel("packaging"), burnTs("packaging"));
  }

  milestones.sort((a, b) => a.timestampMs - b.timestampMs);

  const segments: TraceSegment[] = [];
  for (let i = 0; i < milestones.length - 1; i++) {
    const a = milestones[i]!;
    const b = milestones[i + 1]!;
    segments.push({
      fromId: a.id,
      toId: b.id,
      labelFrom: a.label,
      labelTo: b.label,
      durationLabel: formatDurationMs(Math.max(0, b.timestampMs - a.timestampMs)),
    });
  }

  const totalDurationLabel =
    milestones.length >= 2
      ? formatDurationMs(
          Math.max(0, milestones[milestones.length - 1]!.timestampMs - milestones[0]!.timestampMs),
        )
      : "—";

  return { milestones, segments, totalDurationLabel };
}

function normalizeName(name: string): string {
  return name
    .trim()
    .toLowerCase()
    .normalize("NFD")
    .replace(/[\u0300-\u036f]/g, "")
    .replace(/\s+/g, " ");
}

export function matchEntity(entities: TraceEntity[], rawName?: string | null): TraceEntity | null {
  const trimmed = (rawName || "").trim();
  if (!trimmed) return null;
  const lower = trimmed.toLowerCase();
  const exact = entities.find((e) => e.name.trim().toLowerCase() === lower);
  if (exact) return exact;
  const norm = normalizeName(trimmed);
  if (!norm) return null;
  return entities.find((e) => normalizeName(e.name) === norm) ?? null;
}

export function resolveFarmerEntity(lot: TraceBatchLot | null, farmers: TraceEntity[]): TraceEntity | null {
  const id = lot?.intake?.farmerId || lot?.intake?.recoleccion?.farmerId;
  if (id) {
    const byId = farmers.find((f) => f.id === id);
    if (byId) return byId;
  }
  return matchEntity(farmers, lot?.intake?.farmerName);
}

export function resolveCommunityEntity(lot: TraceBatchLot | null, communities: TraceEntity[]): TraceEntity | null {
  const id = lot?.intake?.communityId || lot?.intake?.recoleccion?.communityId;
  if (id) {
    const byId = communities.find((c) => c.id === id);
    if (byId) return byId;
  }
  return matchEntity(communities, lot?.intake?.community);
}
