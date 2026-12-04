import type { MetadataRoute } from "next";

export default function robots(): MetadataRoute.Robots {
  return {
    rules: {
      userAgent: "*",
      allow: "/",
      disallow: [
        "/admin",
        "/admin/",
        "/api/",
        "/life",
        "/life/",
        "/pastacalc",
        "/pastacalc/",
        "/lab",
        "/lab/",
      ],
    },
    sitemap: "https://incatrailfoods.com/sitemap.xml",
    host: "https://incatrailfoods.com",
  };
}
