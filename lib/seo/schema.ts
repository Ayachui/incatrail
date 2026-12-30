export const INCA_SITE_URL = "https://incatrailfoods.com";

export function buildIncaRootJsonLd() {
  return {
    "@context": "https://schema.org",
    "@graph": [
      {
        "@type": "Organization",
        "@id": `${INCA_SITE_URL}/#organization`,
        name: "The Inca Trail Foods",
        alternateName: ["The Inca Trail Foods / Cacao Zamora", "Cacao Zamora"],
        description:
          "B2B producer and exporter of unfermented heirloom Cacao Nacional from Zamora-Chinchipe, Ecuador. FMAD 7-hour tree-to-bean stabilization, 0% fermentation, preserved anthocyanins, and Base L2 NFT lot traceability.",
        url: `${INCA_SITE_URL}/`,
        logo: `${INCA_SITE_URL}/logo-tit-mark.png`,
        email: "info@incatrailfoods.com",
        telephone: "+593982873007",
        areaServed: "Worldwide",
        knowsAbout: [
          "Unfermented heirloom Cacao Nacional",
          "FMAD (Fast Modified Atmosphere Dehydration)",
          "High-anthocyanin and polyphenol-rich cacao",
          "Zamora-Chinchipe Ecuadorian cacao terroir",
          "Base L2 NFT agricultural lot traceability",
          "B2B wholesale ceremonial and specialty cacao",
        ],
        contactPoint: {
          "@type": "ContactPoint",
          contactType: "sales",
          email: "info@incatrailfoods.com",
          telephone: "+593982873007",
          availableLanguage: ["en", "es", "ru"],
          url: `${INCA_SITE_URL}/products`,
        },
        hasOfferCatalog: {
          "@type": "OfferCatalog",
          name: "Purple Gold Cacao B2B Catalog & Portfolios",
          url: `${INCA_SITE_URL}/products`,
          itemListElement: [
            {
              "@type": "Offer",
              itemOffered: {
                "@type": "Product",
                name: "Purple Gold — Unfermented Heirloom Nacional Cacao (FMAD)",
                url: `${INCA_SITE_URL}/products`,
              },
            },
            {
              "@type": "Offer",
              itemOffered: {
                "@type": "DigitalDocument",
                name: "The Inca Trail Foods B2B Portfolio v4 (English)",
                url: `${INCA_SITE_URL}/the-inca-trail-b2b-portfolio-v4-en.pdf`,
              },
            },
            {
              "@type": "Offer",
              itemOffered: {
                "@type": "DigitalDocument",
                name: "The Inca Trail Foods B2B Portfolio v4 (Español)",
                url: `${INCA_SITE_URL}/the-inca-trail-b2b-portfolio-v4-es.pdf`,
              },
            },
            {
              "@type": "Offer",
              itemOffered: {
                "@type": "DigitalDocument",
                name: "The Inca Trail Foods B2B Portfolio v4 (Русский)",
                url: `${INCA_SITE_URL}/the-inca-trail-b2b-portfolio-v4-ru.pdf`,
              },
            },
          ],
        },
        address: {
          "@type": "PostalAddress",
          addressLocality: "Zamora",
          addressRegion: "Zamora-Chinchipe",
          addressCountry: "EC",
        },
        brand: {
          "@type": "Brand",
          name: "ORO PÚRPURA",
          url: "https://oropurpura.incatrailfoods.com/",
        },
        sameAs: [
          "https://oropurpura.incatrailfoods.com/",
          "https://www.tzunki.com/",
          "https://facebook.com/eugenio.ec",
          "https://tiktok.com/@ayachui.ec",
          "https://www.youtube.com/@hermanosdelabuelo",
        ],
      },
      {
        "@type": "WebSite",
        "@id": `${INCA_SITE_URL}/#website`,
        name: "The Inca Trail Foods — Purple Gold Cacao",
        description:
          "Original Nacional cacao from Zamora-Chinchipe, Ecuador with 7-hour FMAD stabilization, zero fermentation, and public Base L2 lot traceability passports.",
        url: `${INCA_SITE_URL}/`,
        inLanguage: ["es", "en", "ru"],
        publisher: {
          "@id": `${INCA_SITE_URL}/#organization`,
        },
      },
    ],
  };
}

export function buildIncaHomeJsonLd() {
  return {
    "@context": "https://schema.org",
    "@graph": [
      {
        "@type": "Product",
        name: "Purple Gold — Unfermented Heirloom Nacional Cacao (FMAD)",
        category: "B2B Raw Cacao / Unfermented Heirloom Cacao",
        image: `${INCA_SITE_URL}/opengraph-image`,
        description:
          "0% fermented unroasted heirloom Cacao Nacional from Zamora-Chinchipe, Ecuador stabilized within 7 hours tree-to-bean via FMAD technology to preserve native anthocyanins, epicatechin, and living polyphenols for B2B wholesale, chocolatiers, functional nutrition, and ceremonial supply.",
        brand: {
          "@type": "Brand",
          name: "The Inca Trail Foods",
        },
        countryOfOrigin: {
          "@type": "Country",
          name: "Ecuador",
        },
        additionalProperty: [
          {
            "@type": "PropertyValue",
            name: "Fermentation",
            value: "0%",
          },
          {
            "@type": "PropertyValue",
            name: "Processing Technology",
            value: "FMAD (Fast Modified Atmosphere Dehydration)",
          },
          {
            "@type": "PropertyValue",
            name: "Tree-to-Bean Cycle",
            value: "7 hours",
          },
          {
            "@type": "PropertyValue",
            name: "Target Moisture",
            value: "6–7%",
          },
          {
            "@type": "PropertyValue",
            name: "Origin Elevation",
            value: "Zamora-Chinchipe Amazon highlands, Ecuador",
          },
          {
            "@type": "PropertyValue",
            name: "Lot Traceability",
            value: "Public QR + Base L2 NFT passport (incatrailfoods.com/trace)",
          },
        ],
        offers: {
          "@type": "AggregateOffer",
          priceCurrency: "USD",
          lowPrice: "18.00",
          highPrice: "240.00",
          availability: "https://schema.org/InStock",
          url: `${INCA_SITE_URL}/products`,
          seller: {
            "@id": `${INCA_SITE_URL}/#organization`,
          },
        },
      },
      {
        "@type": "FAQPage",
        mainEntity: [
          {
            "@type": "Question",
            name: "How does FMAD 0% fermentation cacao differ from conventional fermented cacao?",
            acceptedAnswer: {
              "@type": "Answer",
              text: "Conventional cacao ferments for 5–10 days, destroying purple anthocyanins through oxidation and generating acetic and lactic acids. FMAD (Fast Modified Atmosphere Dehydration) stabilizes fresh Nacional beans within 7 hours from harvest, preserving full purple anthocyanin pigment and native flavanols.",
            },
          },
          {
            "@type": "Question",
            name: "How are native anthocyanins and polyphenols preserved?",
            acceptedAnswer: {
              "@type": "Answer",
              text: "Chilled field transport within 3 hours followed by low-temperature thermal shock denatures polyphenol oxidase (PPO) and peroxidase (POD) before enzymatic browning occurs, locking in native anthocyanins, epicatechin, and theobromine at 6–7% moisture.",
            },
          },
          {
            "@type": "Question",
            name: "How does Base L2 NFT lot traceability work for B2B buyers?",
            acceptedAnswer: {
              "@type": "Answer",
              text: "Every finished harvest batch receives a public traceability passport with farm coordinates in Zamora-Chinchipe, FMAD processing telemetry, moisture readings, and an anchored Base L2 NFT proof accessible via QR code at incatrailfoods.com/trace.",
            },
          },
          {
            "@type": "Question",
            name: "Can B2B partners request evaluation samples or wholesale MOQs?",
            acceptedAnswer: {
              "@type": "Answer",
              text: "Yes. Specialty chocolatiers, wellness brands, cafés, and functional food formulators can inspect live warehouse kilogram availability and submit sample, lot reservation, or recurring wholesale inquiries directly at incatrailfoods.com/products or via WhatsApp (+593 98 287 3007).",
            },
          },
        ],
      },
    ],
  };
}

export function buildIncaProductsJsonLd() {
  return {
    "@context": "https://schema.org",
    "@graph": [
      {
        "@type": "CollectionPage",
        name: "Live Lot Reserve — Traceable Unfermented Purple Cacao",
        url: `${INCA_SITE_URL}/products`,
        description:
          "Live B2B warehouse inventory of unfermented FMAD Purple Gold Cacao lots from Zamora-Chinchipe, Ecuador with Base L2 NFT traceability.",
        isPartOf: {
          "@id": `${INCA_SITE_URL}/#website`,
        },
      },
      {
        "@type": "BreadcrumbList",
        itemListElement: [
          {
            "@type": "ListItem",
            position: 1,
            name: "Home",
            item: `${INCA_SITE_URL}/`,
          },
          {
            "@type": "ListItem",
            position: 2,
            name: "Live Lot Reserve",
            item: `${INCA_SITE_URL}/products`,
          },
        ],
      },
    ],
  };
}

export function buildIncaTraceJsonLd(batchId: string, displayId: string) {
  const canonicalUrl = `${INCA_SITE_URL}/trace/${encodeURIComponent(batchId)}`;
  return {
    "@context": "https://schema.org",
    "@graph": [
      {
        "@type": "WebPage",
        name: `Lot ${displayId} Traceability Passport`,
        url: canonicalUrl,
        description: `Verified farm origin, FMAD processing telemetry, and Base L2 blockchain traceability passport for cacao lot ${displayId} by The Inca Trail Foods.`,
        isPartOf: {
          "@id": `${INCA_SITE_URL}/#website`,
        },
      },
      {
        "@type": "BreadcrumbList",
        itemListElement: [
          {
            "@type": "ListItem",
            position: 1,
            name: "Home",
            item: `${INCA_SITE_URL}/`,
          },
          {
            "@type": "ListItem",
            position: 2,
            name: "Live Lot Reserve",
            item: `${INCA_SITE_URL}/products`,
          },
          {
            "@type": "ListItem",
            position: 3,
            name: `Lot ${displayId}`,
            item: canonicalUrl,
          },
        ],
      },
    ],
  };
}
