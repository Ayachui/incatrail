import type { MetadataRoute } from "next";

const DISALLOW_PATHS = [
  "/admin",
  "/admin/",
  "/api/",
  "/life",
  "/life/",
  "/pastacalc",
  "/pastacalc/",
  "/lab",
  "/lab/",
];

const AI_CRAWLERS = [
  "GPTBot",
  "OAI-SearchBot",
  "ChatGPT-User",
  "ClaudeBot",
  "Claude-Web",
  "anthropic-ai",
  "PerplexityBot",
  "Google-Extended",
  "Applebot-Extended",
  "Bingbot",
];

export default function robots(): MetadataRoute.Robots {
  return {
    rules: [
      {
        userAgent: "*",
        allow: "/",
        disallow: DISALLOW_PATHS,
      },
      {
        userAgent: AI_CRAWLERS,
        allow: ["/", "/llms.txt", "/llms-full.txt"],
        disallow: DISALLOW_PATHS,
      },
    ],
    sitemap: "https://incatrailfoods.com/sitemap.xml",
    host: "https://incatrailfoods.com",
  };
}
