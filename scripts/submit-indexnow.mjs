import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const ROOT = path.resolve(__dirname, "..");
const SITEMAP_PATH = path.join(ROOT, "website", "sitemap.xml");

const HOST = "prayerbar.ooemir.com";
const KEY = "f4c8a29d71e64b0c9a3e52d81b7f40c6";
const KEY_LOCATION = `https://${HOST}/${KEY}.txt`;
const ENDPOINT = "https://api.indexnow.org/indexnow";

function extractSitemapUrls(xmlContent) {
  const urls = [];
  const locRegex = /<loc>([^<]+)<\/loc>/g;
  let match;
  while ((match = locRegex.exec(xmlContent)) !== null) {
    const url = match[1].trim();
    if (url) urls.push(url);
  }
  return urls;
}

async function main() {
  const dryRun = process.argv.includes("--dry-run");
  const xml = fs.readFileSync(SITEMAP_PATH, "utf8");
  const urlList = extractSitemapUrls(xml);

  if (urlList.length === 0) {
    console.error("No <loc> URLs found in website/sitemap.xml");
    process.exit(1);
  }

  const payload = {
    host: HOST,
    key: KEY,
    keyLocation: KEY_LOCATION,
    urlList
  };

  if (dryRun) {
    console.log(JSON.stringify({
      mode: "dry-run",
      endpoint: ENDPOINT,
      host: HOST,
      keyLocation: KEY_LOCATION,
      urlCount: urlList.length,
      sampleUrls: urlList.slice(0, 10)
    }, null, 2));
    return;
  }

  const response = await fetch(ENDPOINT, {
    method: "POST",
    headers: {
      "Content-Type": "application/json; charset=utf-8"
    },
    body: JSON.stringify(payload)
  });

  const bodyText = await response.text();
  console.log(`IndexNow HTTP ${response.status}: ${bodyText || "(empty body)"}`);
  console.log(`Submitted ${urlList.length} URLs for ${HOST}`);

  if (response.status !== 200 && response.status !== 202) {
    process.exit(1);
  }
}

main().catch(err => {
  console.error("IndexNow submission failed:", err);
  process.exit(1);
});
