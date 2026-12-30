import { describe, it } from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import robots from "../../app/robots";
import { buildIncaHomeJsonLd, buildIncaRootJsonLd, INCA_SITE_URL } from "./schema";

describe("Inca Trail SEO, robots.txt, JSON-LD, and llms.txt", () => {
  it("configures robots.ts with explicit AI crawlers and internal blocks", () => {
    const r = robots();
    assert.equal(r.sitemap, `${INCA_SITE_URL}/sitemap.xml`);
    const rules = Array.isArray(r.rules) ? r.rules : [r.rules];
    assert.ok(rules.length >= 2);
    for (const rule of rules) {
      const disallow = Array.isArray(rule.disallow) ? rule.disallow : [];
      for (const blocked of ["/admin", "/api/", "/life", "/pastacalc", "/lab"]) {
        assert.ok(disallow.includes(blocked), `Expected ${blocked} in robots disallow`);
      }
    }
    const aiRule = rules.find(
      (entry) => Array.isArray(entry.userAgent) && entry.userAgent.includes("GPTBot"),
    );
    assert.ok(aiRule, "Expected explicit AI crawler rule");
    assert.ok(Array.isArray(aiRule.allow) && aiRule.allow.includes("/llms.txt"));
  });

  it("emits enriched Organization and Product JSON-LD graphs", () => {
    const root = JSON.stringify(buildIncaRootJsonLd());
    assert.match(root, /hasOfferCatalog/);
    assert.match(root, /contactPoint/);
    assert.match(root, /the-inca-trail-b2b-portfolio-v4-en\.pdf/);
    assert.match(root, /oropurpura\.incatrailfoods\.com/);
    assert.match(root, /www\.tzunki\.com/);

    const home = buildIncaHomeJsonLd();
    const product = home["@graph"][0];
    assert.equal(product["@type"], "Product");
    assert.ok("additionalProperty" in product && Array.isArray(product.additionalProperty));
  });

  it("ships grounded public/llms.txt and public/llms-full.txt", () => {
    const rootDir = path.resolve(process.cwd());
    const llms = fs.readFileSync(path.join(rootDir, "public", "llms.txt"), "utf8");
    const llmsFull = fs.readFileSync(path.join(rootDir, "public", "llms-full.txt"), "utf8");
    assert.match(llms, /info@incatrailfoods\.com/);
    assert.match(llms, /the-inca-trail-b2b-portfolio-v4-en\.pdf/);
    assert.match(llmsFull, /FMAD/);
    assert.match(llmsFull, /oropurpura\.incatrailfoods\.com/);
  });
});
