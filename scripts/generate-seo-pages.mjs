import fs from "node:fs";
import path from "node:path";
import { createRequire } from "node:module";
import { fileURLToPath } from "node:url";
import { ALL_PILLAR_LANGS, LOCALIZED_LANDING_CONFIGS } from "./i18n-landing-pages.mjs";

const require = createRequire(import.meta.url);
const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const ROOT = path.resolve(__dirname, "..");
const WEBSITE_DIR = path.join(ROOT, "website");
const CATALOG_PATH = path.join(ROOT, "src", "core", "city_catalog.cpp");
const STORE_CONFIG_PATH = path.join(ROOT, "packaging", "store.config.json");
const ENGINE = require(path.join(WEBSITE_DIR, "js", "prayer-engine.js"));

const APP_VERSION = JSON.parse(fs.readFileSync(STORE_CONFIG_PATH, "utf8")).Version || "2.4.6.0";
const BASE_URL = "https://prayerbar.ooemir.com";
const STORE_URL = "https://apps.microsoft.com/detail/9MSQBZTPGWX6";
const STORE_URL_WEB = "https://apps.microsoft.com/detail/9MSQBZTPGWX6?cid=website";
const GITHUB_URL = "https://github.com/ooemir23/PrayerBar";
const SHARED_CITY_IDS = new Set(["istanbul", "ankara", "izmir"]);
const PILLAR_HREFLANGS = [
  ...ALL_PILLAR_LANGS.map(p => ({ lang: p.lang, href: `${BASE_URL}${p.path}` })),
  { lang: "x-default", href: `${BASE_URL}/windows-prayer-times-app` }
];

const WIN_TO_IANA_TZ = {
  "Turkey Standard Time": "Europe/Istanbul",
  "GTB Standard Time": "Asia/Nicosia",
  "Azerbaijan Standard Time": "Asia/Baku",
  "Central European Standard Time": "Europe/Sarajevo",
  "Arab Standard Time": "Asia/Riyadh",
  "W. Europe Standard Time": "Europe/Berlin",
  "GMT Standard Time": "Europe/London",
  "Romance Standard Time": "Europe/Paris",
  "Eastern Standard Time": "America/New_York",
  "Central Standard Time": "America/Chicago",
  "Egypt Standard Time": "Africa/Cairo",
  "Arabian Standard Time": "Asia/Dubai",
  "Jordan Standard Time": "Asia/Amman",
  "Iran Standard Time": "Asia/Tehran",
  "Pakistan Standard Time": "Asia/Karachi",
  "Singapore Standard Time": "Asia/Singapore",
  "SE Asia Standard Time": "Asia/Jakarta",
  "W. Central Africa Standard Time": "Africa/Tunis",
  "Morocco Standard Time": "Africa/Casablanca",
  "Russian Standard Time": "Europe/Moscow",
  "Tokyo Standard Time": "Asia/Tokyo",
  "AUS Eastern Standard Time": "Australia/Sydney",
  "Cen. Australia Standard Time": "Australia/Adelaide",
  "E. Australia Standard Time": "Australia/Brisbane",
  "W. Australia Standard Time": "Australia/Perth",
  "AUS Central Standard Time": "Australia/Darwin"
};

const EN_NAME_MAP = {
  istanbul: { name: "Istanbul", country: "Turkey" },
  ankara: { name: "Ankara", country: "Turkey" },
  izmir: { name: "Izmir", country: "Turkey" },
  lefkosa: { name: "Nicosia", country: "Northern Cyprus" },
  baku: { name: "Baku", country: "Azerbaijan" },
  sarajevo: { name: "Sarajevo", country: "Bosnia and Herzegovina" },
  makkah: { name: "Makkah", country: "Saudi Arabia" },
  madinah: { name: "Madinah", country: "Saudi Arabia" },
  riyadh: { name: "Riyadh", country: "Saudi Arabia" },
  berlin: { name: "Berlin", country: "Germany" },
  munich: { name: "Munich", country: "Germany" },
  cologne: { name: "Cologne", country: "Germany" },
  frankfurt: { name: "Frankfurt", country: "Germany" },
  london: { name: "London", country: "United Kingdom" },
  paris: { name: "Paris", country: "France" },
  amsterdam: { name: "Amsterdam", country: "Netherlands" },
  brussels: { name: "Brussels", country: "Belgium" },
  vienna: { name: "Vienna", country: "Austria" },
  newyork: { name: "New York", country: "United States" },
  chicago: { name: "Chicago", country: "United States" },
  toronto: { name: "Toronto", country: "Canada" },
  cairo: { name: "Cairo", country: "Egypt" },
  doha: { name: "Doha", country: "Qatar" },
  dubai: { name: "Dubai", country: "UAE" },
  kuwait: { name: "Kuwait City", country: "Kuwait" },
  amman: { name: "Amman", country: "Jordan" },
  tehran: { name: "Tehran", country: "Iran" },
  karachi: { name: "Karachi", country: "Pakistan" },
  islamabad: { name: "Islamabad", country: "Pakistan" },
  kualalumpur: { name: "Kuala Lumpur", country: "Malaysia" },
  jakarta: { name: "Jakarta", country: "Indonesia" },
  singapore: { name: "Singapore", country: "Singapore" },
  tunis: { name: "Tunis", country: "Tunisia" },
  algiers: { name: "Algiers", country: "Algeria" },
  casablanca: { name: "Casablanca", country: "Morocco" },
  lisbon: { name: "Lisbon", country: "Portugal" },
  moscow: { name: "Moscow", country: "Russia" },
  tokyo: { name: "Tokyo", country: "Japan" },
  sydney: { name: "Sydney", country: "Australia" },
  adelaide: { name: "Adelaide", country: "Australia" },
  melbourne: { name: "Melbourne", country: "Australia" },
  brisbane: { name: "Brisbane", country: "Australia" },
  perth: { name: "Perth", country: "Australia" },
  darwin: { name: "Darwin", country: "Australia" },
  canberra: { name: "Canberra", country: "Australia" }
};

function escapeHtml(str) {
  return String(str)
    .replace(/&/g, "&amp;")
    .replace(/</g, "&lt;")
    .replace(/>/g, "&gt;")
    .replace(/"/g, "&quot;")
    .replace(/'/g, "&#39;");
}

function safeJson(obj) {
  return JSON.stringify(obj).replace(/</g, "\\u003c");
}

function parseCityCatalog() {
  const src = fs.readFileSync(CATALOG_PATH, "utf8");
  const lines = src.split(/\r?\n/);
  let section = "province";
  const cities = [];
  const entryRegex = /\{\s*L"([^"]+)"\s*,\s*L"([^"]+)"\s*,\s*L"([^"]+)"\s*,\s*L"([^"]+)"\s*,\s*(-?\d+(?:\.\d+)?)\s*,\s*(-?\d+(?:\.\d+)?)\s*,\s*(?:L"([^"]+)"|(kTrTz))\s*,\s*L"([^"]*)"\s*\}/;

  for (const line of lines) {
    if (line.includes("// Popüler İlçeler")) {
      section = "district";
      continue;
    }
    if (line.includes("// Dünya Şehirleri")) {
      section = "world";
      continue;
    }
    const m = line.match(entryRegex);
    if (!m) continue;
    const winTz = m[8] === "kTrTz" ? "Turkey Standard Time" : m[7];
    const ianaTz = WIN_TO_IANA_TZ[winTz];
    if (!ianaTz) {
      throw new Error(`Unmapped Windows timezone "${winTz}" for city "${m[1]}"`);
    }
    const id = m[1];
    const enMeta = EN_NAME_MAP[id];
    const method = ENGINE.getRecommendedMethodForCountry(m[4]);
    const methodMeta = ENGINE.METHOD_PARAMS[method] || ENGINE.METHOD_PARAMS.Diyanet;

    cities.push({
      id,
      name: m[2],
      country: m[3],
      countryCode: m[4],
      lat: parseFloat(m[5]),
      lon: parseFloat(m[6]),
      winTz,
      ianaTz,
      aliases: m[9],
      group: section,
      nameEn: enMeta ? enMeta.name : m[2],
      countryEn: enMeta ? enMeta.country : m[3],
      method,
      methodLabelTr: methodMeta.labelTr,
      methodLabelEn: methodMeta.labelEn
    });
  }

  if (cities.length < 120) {
    throw new Error(`Parsed only ${cities.length} cities from city_catalog.cpp (expected >= 120).`);
  }
  return cities;
}

function formatDateTr(ymd) {
  const months = ["Ocak", "Şubat", "Mart", "Nisan", "Mayıs", "Haziran", "Temmuz", "Ağustos", "Eylül", "Ekim", "Kasım", "Aralık"];
  return `${ymd.day} ${months[ymd.month - 1]} ${ymd.year}`;
}

function formatDateEn(ymd) {
  const months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];
  return `${months[ymd.month - 1]} ${ymd.day}, ${ymd.year}`;
}

function renderTopbar(lang, activeNav, customNav = null) {
  let links;
  let storeLabel;
  if (customNav) {
    links = [
      { key: "home", href: "/", label: customNav.navHome },
      { key: "app", href: customNav.path, label: customNav.navApp },
      { key: "global", href: "/prayer-times", label: customNav.navWorldTimes }
    ];
    storeLabel = customNav.storeCta;
  } else {
    links = lang === "tr"
      ? [
          { key: "home", href: "/", label: "Ana Sayfa" },
          { key: "namaz", href: "/namaz-vakitleri", label: "Namaz Vakitleri" },
          { key: "imsakiye", href: "/imsakiye", label: "İmsakiye" },
          { key: "program", href: "/ezan-vakti-programi", label: "Ezan Programı" },
          { key: "global", href: "/prayer-times", label: "World Times" }
        ]
      : [
          { key: "home", href: "/", label: "Home" },
          { key: "app", href: "/windows-prayer-times-app", label: "Windows App" },
          { key: "global", href: "/prayer-times", label: "Prayer Times" },
          { key: "namaz", href: "/namaz-vakitleri", label: "Namaz Vakitleri (TR)" },
          { key: "imsakiye", href: "/imsakiye", label: "Imsakiye" }
        ];
    storeLabel = lang === "tr" ? "Windows İçin İndir" : "Get Windows App";
  }

  const linksHtml = links
    .map(l => `<a href="${l.href}"${l.key === activeNav ? ' class="active"' : ""}>${escapeHtml(l.label)}</a>`)
    .join("");

  return `<header class="topbar">
    <div class="container nav-inner">
      <a class="brand" href="/">
        <img src="/images/app-icon.png" alt="PrayerBar" />
        <span>PrayerBar</span>
      </a>
      <nav class="nav-links" aria-label="Main">${linksHtml}</nav>
      <div class="nav-actions">
        <a href="${STORE_URL_WEB}" target="_blank" rel="noopener" class="btn btn-primary btn-sm">${escapeHtml(storeLabel)}</a>
      </div>
    </div>
  </header>`;
}

function renderFooter(lang) {
  const links = lang === "tr"
    ? `<a href="/">Ana Sayfa</a>
       <a href="/namaz-vakitleri">Namaz Vakitleri</a>
       <a href="/imsakiye">İmsakiye</a>
       <a href="/ezan-vakti-programi">Bilgisayar Ezan Programı</a>
       <a href="/windows-prayer-times-app">Windows App (EN)</a>
       <a href="/prayer-times">Prayer Times</a>
       <a href="/privacy">Gizlilik Politikası</a>
       <a href="/terms">Kullanım Koşulları</a>
       <a href="${GITHUB_URL}" target="_blank" rel="noopener">GitHub</a>
       <a href="${STORE_URL_WEB}" target="_blank" rel="noopener">Microsoft Store</a>`
    : `<a href="/">Home</a>
       <a href="/windows-prayer-times-app">Windows App</a>
       <a href="/prayer-times">Prayer Times</a>
       <a href="/ezan-vakti-programi">Türkçe Ezan Programı</a>
       <a href="/namaz-vakitleri">Namaz Vakitleri</a>
       <a href="/imsakiye">Imsakiye</a>
       <a href="/privacy">Privacy Policy</a>
       <a href="/terms">Terms</a>
       <a href="${GITHUB_URL}" target="_blank" rel="noopener">GitHub</a>
       <a href="${STORE_URL_WEB}" target="_blank" rel="noopener">Microsoft Store</a>`;

  return `<footer>
    <span>© 2026 PrayerBar · OOE CO</span>
    <div class="footer-links">${links}</div>
  </footer>`;
}

function renderDownloadBanner(lang, cityLabel) {
  if (lang === "tr") {
    return `<section class="app-banner" aria-label="PrayerBar Windows uygulaması">
      <div class="app-banner-left">
        <img src="/images/app-icon.png" alt="PrayerBar" />
        <div>
          <h2>${escapeHtml(cityLabel)} namaz vakitlerini Windows görev çubuğundan takip edin</h2>
          <p>İftar, sahur ve tüm vakitler için geri sayım, ezan sesiyle vaktinde uyarı, vakit öncesi hatırlatma ve aylık imsakiye. Reklamsız ve internetsiz de çalışır.</p>
        </div>
      </div>
      <div class="app-banner-actions">
        <a href="${STORE_URL_WEB}" target="_blank" rel="noopener" class="btn btn-primary">Microsoft Store'dan İndir</a>
        <a href="/ezan-vakti-programi" class="btn btn-secondary">Programı İncele</a>
      </div>
    </section>`;
  }

  return `<section class="app-banner" aria-label="PrayerBar for Windows">
    <div class="app-banner-left">
      <img src="/images/app-icon.png" alt="PrayerBar" />
      <div>
        <h2>Follow ${escapeHtml(cityLabel)} prayer times right on your Windows taskbar</h2>
        <p>Live countdown to the next Adhan, customizable prayer alerts, Qibla compass, and monthly/Ramadan schedule. Ad-free and works offline.</p>
      </div>
    </div>
    <div class="app-banner-actions">
      <a href="${STORE_URL_WEB}" target="_blank" rel="noopener" class="btn btn-primary">Get on Microsoft Store</a>
      <a href="/windows-prayer-times-app" class="btn btn-secondary">Explore Windows App</a>
    </div>
  </section>`;
}

function renderLanguageSwitcherSection(currentLang, heading) {
  const chips = ALL_PILLAR_LANGS
    .map(p => `<a class="chip-link${p.lang === currentLang ? " active" : ""}" href="${p.path}" hreflang="${escapeHtml(p.lang)}" lang="${escapeHtml(p.lang)}">${escapeHtml(p.nativeLabel)}</a>`)
    .join("");
  return `<section class="section">
      <div class="section-head"><div><h2>${escapeHtml(heading)}</h2></div></div>
      <div class="quick-chips">${chips}</div>
    </section>`;
}

function renderHtmlShell({ lang, dir = "ltr", ogLocale = "", ogImageAlt = "", title, description, keywords = "", canonicalUrl, hreflangs = [], activeNav, customNav = null, jsonLdList, bodyHtml, extraScripts = "" }) {
  const jsonLdScripts = jsonLdList
    .map(obj => `<script type="application/ld+json">${safeJson(obj)}</script>`)
    .join("\n  ");

  const resolvedOgLocale = ogLocale || (lang === "tr" ? "tr_TR" : "en_US");
  const ogLocaleAlt = lang === "tr" ? "en_US" : "tr_TR";
  const resolvedOgImageAlt = ogImageAlt || (lang === "tr"
    ? "PrayerBar — Windows 10 ve 11 görev çubuğunda ücretsiz, reklamsız ezan ve namaz vakti programı"
    : "PrayerBar — Free, ad-free prayer times and Adhan countdown on the Windows 10/11 taskbar");
  const dirAttr = dir === "rtl" ? ' dir="rtl"' : "";

  const keywordsTag = keywords
    ? `\n  <meta name="keywords" content="${escapeHtml(keywords)}" />`
    : "";

  const hreflangTags = hreflangs.length > 0
    ? "\n  " + hreflangs.map(h => `<link rel="alternate" hreflang="${escapeHtml(h.lang)}" href="${escapeHtml(h.href)}" />`).join("\n  ")
    : "";

  return `<!DOCTYPE html>
<html lang="${escapeHtml(lang)}"${dirAttr}>
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <meta name="robots" content="index, follow, max-snippet:-1, max-image-preview:large, max-video-preview:-1" />
  <title>${escapeHtml(title)}</title>
  <meta name="description" content="${escapeHtml(description)}" />${keywordsTag}
  <link rel="canonical" href="${escapeHtml(canonicalUrl)}" />${hreflangTags}
  <link rel="alternate" type="text/plain" title="LLMs.txt" href="${BASE_URL}/llms.txt" />
  <link rel="icon" type="image/png" href="/favicon.png" />
  <meta property="og:type" content="website" />
  <meta property="og:site_name" content="PrayerBar" />
  <meta property="og:locale" content="${escapeHtml(resolvedOgLocale)}" />
  <meta property="og:locale:alternate" content="${ogLocaleAlt}" />
  <meta property="og:url" content="${escapeHtml(canonicalUrl)}" />
  <meta property="og:title" content="${escapeHtml(title)}" />
  <meta property="og:description" content="${escapeHtml(description)}" />
  <meta property="og:image" content="${BASE_URL}/images/og-card.png" />
  <meta property="og:image:width" content="1200" />
  <meta property="og:image:height" content="630" />
  <meta property="og:image:alt" content="${escapeHtml(resolvedOgImageAlt)}" />
  <meta name="twitter:card" content="summary_large_image" />
  <meta name="twitter:title" content="${escapeHtml(title)}" />
  <meta name="twitter:description" content="${escapeHtml(description)}" />
  <meta name="twitter:image" content="${BASE_URL}/images/og-card.png" />
  <meta name="twitter:image:alt" content="${escapeHtml(resolvedOgImageAlt)}" />
  <link rel="stylesheet" href="/css/seo.css" />
  ${jsonLdScripts}
</head>
<body>
  ${renderTopbar(lang, activeNav, customNav)}
  <main class="container">
    ${bodyHtml}
    ${renderFooter(lang === "tr" ? "tr" : "en")}
  </main>
  ${extraScripts}
  <script defer src="https://www.ooemir.com/t.js" data-app="prayerbar"></script>
</body>
</html>
`;
}

function buildSoftwareJsonLd(lang, version = APP_VERSION, overrides = null) {
  const isTr = lang === "tr";
  const description = overrides?.description || (isTr
    ? "Windows 10 ve 11 görev çubuğunda canlı namaz vakti geri sayımı, ezan sesiyle bildirim, vakit öncesi hatırlatma, aylık ve Ramazan imsakiyesi, kıble pusulası sunan ücretsiz ve reklamsız masaüstü ezan programı."
    : "Free, ad-free, offline-ready prayer times and Adhan (Azan) app for the Windows 10 and 11 taskbar with live countdown, 23 calculation methods, Qibla compass, and monthly/Ramadan schedule.");
  const featureList = overrides?.featureList || (isTr
    ? [
        "Windows 10 ve 11 görev çubuğunda canlı namaz vakti geri sayımı (4 konum, 9 stil)",
        "Reklamsız ve takip kodu içermeyen yerel C++20/Win32 masaüstü uygulaması",
        "Diyanet İşleri Başkanlığı dahil 23 küresel hesaplama metodu ve internetsiz çalışma",
        "Her vakit için ezan sesi, 5-60 dk ön hatırlatma ve tam ekran/oyun sessiz modu",
        "Aylık ve Ramazan imsakiyesi, iftar/sahur sayacı ve canlı Kıble pusulası",
        "Türkçe dahil 12 dil desteği ve Windows 11 Widget Paneli (Win+W)"
      ]
    : [
        "Live prayer times countdown directly in the Windows 10 and 11 taskbar (4 positions, 9 styles)",
        "Zero ads, zero telemetry, lightweight native C++20/Win32 Windows application",
        "23 global calculation methods (Diyanet, ISNA, MWL, Umm al-Qura, JAKIM, KEMENAG) with offline support",
        "Per-prayer Adhan & pre-prayer reminders (5-60 min) plus automatic fullscreen/game quiet mode",
        "Monthly & 30-day Ramadan Imsakiye with Iftar/Suhoor countdown and live Qibla compass",
        "12 UI languages with full RTL support and Windows 11 Widgets Board (Win+W)"
      ]);
  const priceCurrency = overrides?.priceCurrency || (isTr ? "TRY" : "USD");

  return {
    "@context": "https://schema.org",
    "@graph": [
      {
        "@type": "Organization",
        "@id": `${BASE_URL}/#organization`,
        "name": "OOE CO",
        "url": `${BASE_URL}/`,
        "logo": `${BASE_URL}/images/app-icon.png`,
        "sameAs": [GITHUB_URL, STORE_URL]
      },
      {
        "@type": "WebSite",
        "@id": `${BASE_URL}/#website`,
        "name": "PrayerBar",
        "url": `${BASE_URL}/`,
        "publisher": { "@id": `${BASE_URL}/#organization` }
      },
      {
        "@type": "SoftwareApplication",
        "@id": `${BASE_URL}/#software`,
        "name": "PrayerBar",
        "alternateName": [
          "PrayerBar Ezan Vakti Programı",
          "PrayerBar Namaz Vakitleri",
          "PrayerBar Windows Prayer Times"
        ],
        "operatingSystem": "Windows 10, Windows 11",
        "processorRequirements": "x64",
        "applicationCategory": "LifestyleApplication",
        "applicationSubCategory": "Prayer Times & Adhan Utility",
        "softwareVersion": version,
        "isAccessibleForFree": true,
        "url": `${BASE_URL}/`,
        "downloadUrl": STORE_URL,
        "installUrl": STORE_URL,
        "releaseNotes": `${GITHUB_URL}/releases`,
        "image": `${BASE_URL}/images/app-icon.png`,
        "screenshot": [
          `${BASE_URL}/images/taskbar-preview.png`,
          `${BASE_URL}/images/flyout-compact.png`,
          `${BASE_URL}/images/flyout-bento.png`,
          `${BASE_URL}/images/flyout-timeline.png`
        ],
        "inLanguage": ["tr", "en", "ar", "de", "fr", "id", "ur", "bn", "ms", "fa", "ru", "es"],
        "sameAs": [STORE_URL, GITHUB_URL],
        "author": { "@id": `${BASE_URL}/#organization` },
        "publisher": { "@id": `${BASE_URL}/#organization` },
        "description": description,
        "featureList": featureList,
        "offers": {
          "@type": "Offer",
          "price": "0",
          "priceCurrency": priceCurrency,
          "availability": "https://schema.org/InStock"
        }
      }
    ]
  };
}

function buildHowToJsonLd({ name, description, steps }) {
  return {
    "@context": "https://schema.org",
    "@type": "HowTo",
    "name": name,
    "description": description,
    "step": steps.map((s, idx) => ({
      "@type": "HowToStep",
      "position": idx + 1,
      "name": s.name,
      "text": s.text,
      "url": s.url
    }))
  };
}

function buildBreadcrumbJsonLd(items) {
  return {
    "@context": "https://schema.org",
    "@type": "BreadcrumbList",
    "itemListElement": items.map((item, idx) => ({
      "@type": "ListItem",
      "position": idx + 1,
      "name": item.name,
      "item": item.url
    }))
  };
}

function buildFaqJsonLd(faqs) {
  return {
    "@context": "https://schema.org",
    "@type": "FAQPage",
    "mainEntity": faqs.map(f => ({
      "@type": "Question",
      "name": f.q,
      "acceptedAnswer": {
        "@type": "Answer",
        "text": f.a
      }
    }))
  };
}

function generateTrCityPage(city, mode, allTrProvinces, allTrDistricts, nowDate) {
  const isImsakiye = mode === "imsakiye";
  const local = ENGINE.getCityNowParts(city.ianaTz, nowDate);
  const schedule = ENGINE.calculateMonthlySchedule(local.year, local.month, local.day, 30, city.lat, city.lon, city.ianaTz, city.method, "standard");
  const today = schedule[0];
  const tomorrowImsak = schedule[1] ? schedule[1].imsak : today.imsak;
  const nowSec = local.hour * 3600 + local.minute * 60 + local.second;
  const nextInfo = ENGINE.getNextPrayerInfo(today, tomorrowImsak, nowSec);
  const qibla = ENGINE.calculateQibla(city.lat, city.lon);

  const prayerLabels = ["İmsak", "Güneş", "Öğle", "İkindi", "Akşam", "Yatsı"];
  const canonicalUrl = isImsakiye
    ? `${BASE_URL}/imsakiye/${city.id}`
    : `${BASE_URL}/namaz-vakitleri/${city.id}`;

  const title = isImsakiye
    ? `${city.name} İmsakiye — 30 Günlük İftar, Sahur ve Namaz Vakitleri | PrayerBar`
    : `${city.name} Namaz Vakitleri — Bugünkü Ezan Vakti ve İmsakiye | PrayerBar`;

  const description = isImsakiye
    ? `${city.name} için 30 günlük imsakiye, sahur (imsak) ve iftar (akşam) saatleri, öğle, ikindi, yatsı vakitleri ve yazdırılabilir namaz takvimi.`
    : `${city.name} için bugünkü imsak, güneş, öğle, ikindi, akşam ve yatsı namaz vakitleri, canlı ezan geri sayımı, kıble yönü ve aylık imsakiye.`;

  const h1 = isImsakiye
    ? `${city.name} İmsakiye (30 Günlük)`
    : `${city.name} Namaz Vakitleri`;

  const lead = isImsakiye
    ? `${city.name} için günlük sahur (imsak), güneş, öğle, ikindi, iftar (akşam) ve yatsı vakitleri. ${city.methodLabelTr} esas alınarak hesaplanır.`
    : `${city.name} için bugünkü ezan saatleri, sıradaki vakte canlı geri sayım, kıble yönü ve 30 günlük imsakiye takvimi.`;

  const prayerCardsHtml = today.times.map((timeStr, idx) => {
    const isNext = (idx === nextInfo.nextIndex && !nextInfo.isTomorrow) || (idx === 0 && nextInfo.isTomorrow);
    const isActive = idx === nextInfo.activeIndex;
    const tagText = isNext ? "Sıradaki" : (isActive ? "Şu an" : "");
    return `<div class="prayer-card${isNext ? " is-next" : ""}${isActive ? " is-active" : ""}" id="prayer-card-${idx}">
      <div class="prayer-name">
        <span>${prayerLabels[idx]}</span>
        <span class="prayer-tag" id="prayer-tag-${idx}"${tagText ? "" : " hidden"}>${tagText}</span>
      </div>
      <div class="prayer-time" id="prayer-time-${idx}">${timeStr}</div>
    </div>`;
  }).join("");

  const rowsHtml = schedule.map((row, idx) => `<tr${idx === 0 ? ' class="today-row"' : ""}>
    <td>${formatDateTr(row)}</td>
    <td>${row.imsak}</td>
    <td>${row.gunes}</td>
    <td>${row.ogle}</td>
    <td>${row.ikindi}</td>
    <td class="ims-iftar">${row.aksam}</td>
    <td>${row.yatsi}</td>
  </tr>`).join("");

  const remH = String(Math.floor(nextInfo.remainingSeconds / 3600)).padStart(2, "0");
  const remM = String(Math.floor((nextInfo.remainingSeconds % 3600) / 60)).padStart(2, "0");
  const remS = String(nextInfo.remainingSeconds % 60).padStart(2, "0");

  const faqs = isImsakiye
    ? [
        {
          q: `${city.name} için sahur (imsak) ve iftar (akşam) vakitleri nasıl hesaplanıyor?`,
          a: `${city.name} imsakiye tablosu, şehrin enlem ve boylamına göre ${city.methodLabelTr} hesaplama metodu kullanılarak hazırlanır. İmsak sahur vaktinin bitişini, Akşam ise iftar vaktini gösterir.`
        },
        {
          q: `${city.name} imsakiyesini yazdırabilir veya bilgisayarımda takip edebilir miyim?`,
          a: `Evet. Bu sayfadaki "İmsakiyeyi Yazdır" düğmesiyle 30 günlük tabloyu yazdırabilir veya Windows 10/11 için ücretsiz PrayerBar uygulamasını kurarak görev çubuğundan iftar ve sahur geri sayımını canlı takip edebilirsiniz.`
        },
        {
          q: `Bilgisayarda ezan vaktini sesli hatırlatan ücretsiz program var mı?`,
          a: `PrayerBar, Windows görev çubuğunda ${city.name} vakitlerini gösteren, her vakit için ayrı ezan veya uyarı sesi çalan, reklamsız bir masaüstü namaz vakti programıdır.`
        }
      ]
    : [
        {
          q: `${city.name} için bugünkü ezan vakitleri hangi metoda göre veriliyor?`,
          a: `${city.name} vakitleri ${city.methodLabelTr} parametreleri ve şehrin koordinatları (${city.lat.toFixed(2)}, ${city.lon.toFixed(2)}) baz alınarak hesaplanır.`
        },
        {
          q: `${city.name} kıble yönü kaç derecedir?`,
          a: `${city.name} için kıble açısı kuzeyden saat yönünde ${qibla.bearing}° (${qibla.dirTr}) yönündedir.`
        },
        {
          q: `${city.name} namaz vakitlerini Windows bilgisayarımda sürekli görebilir miyim?`,
          a: `Evet. PrayerBar'ı Microsoft Store'dan indirerek Windows 10 ve 11 görev çubuğunun sağ veya orta kısmında ${city.name} için sıradaki ezana kalan süreyi anlık görebilir, vakit öncesi hatırlatma alabilirsiniz.`
        }
      ];

  const faqHtml = faqs.map(f => `<details>
    <summary>${escapeHtml(f.q)}</summary>
    <p>${escapeHtml(f.a)}</p>
  </details>`).join("");

  const switchHref = isImsakiye
    ? `/namaz-vakitleri/${city.id}`
    : (city.group === "province" ? `/imsakiye/${city.id}` : `/imsakiye`);
  const switchLabel = isImsakiye
    ? `${city.name} Günlük Namaz Vakitleri →`
    : (city.group === "province" ? `${city.name} 30 Günlük İmsakiye →` : `81 İl İmsakiye Sayfası →`);

  const relatedList = allTrProvinces
    .filter(c => c.id !== city.id)
    .slice(0, 18)
    .map(c => `<a class="chip-link" href="/${isImsakiye ? "imsakiye" : "namaz-vakitleri"}/${c.id}">${escapeHtml(c.name)}</a>`)
    .join("");

  const districtChips = allTrDistricts
    .filter(c => c.id !== city.id)
    .map(c => `<a class="chip-link" href="/namaz-vakitleri/${c.id}">${escapeHtml(c.name)}</a>`)
    .join("");

  const breadcrumbItems = isImsakiye
    ? [
        { name: "Ana Sayfa", url: `${BASE_URL}/` },
        { name: "İmsakiye", url: `${BASE_URL}/imsakiye` },
        { name: `${city.name} İmsakiye`, url: canonicalUrl }
      ]
    : [
        { name: "Ana Sayfa", url: `${BASE_URL}/` },
        { name: "Namaz Vakitleri", url: `${BASE_URL}/namaz-vakitleri` },
        { name: `${city.name} Namaz Vakitleri`, url: canonicalUrl }
      ];

  const pageConfig = {
    id: city.id,
    name: city.name,
    nameEn: city.nameEn,
    country: city.country,
    countryCode: city.countryCode,
    lat: city.lat,
    lon: city.lon,
    ianaTz: city.ianaTz,
    method: city.method,
    methodLabel: city.methodLabelTr,
    lang: "tr",
    mode
  };

  const bodyHtml = `
    <nav class="breadcrumbs" aria-label="Breadcrumb">
      <a href="/">Ana Sayfa</a> <span>/</span>
      <a href="/${isImsakiye ? "imsakiye" : "namaz-vakitleri"}">${isImsakiye ? "İmsakiye" : "Namaz Vakitleri"}</a> <span>/</span>
      <span>${escapeHtml(city.name)}</span>
    </nav>

    <section class="page-hero">
      <div>
        <h1>${escapeHtml(h1)}</h1>
        <p class="page-lead">${escapeHtml(lead)}</p>
        <div class="page-meta-row">
          <span class="meta-badge" id="liveDateLabel">${escapeHtml(formatDateTr(local))}</span>
          <span class="meta-badge">${escapeHtml(city.methodLabelTr)}</span>
          <span class="meta-badge">Kıble: ${qibla.bearing}° ${escapeHtml(qibla.dirTr)}</span>
          <a class="chip-link" href="${switchHref}">${escapeHtml(switchLabel)}</a>
        </div>
      </div>
      <div class="countdown-pill">
        <div class="countdown-label" id="liveCountdownLabel">${escapeHtml(prayerLabels[nextInfo.nextIndex])} vaktine kalan</div>
        <div class="countdown-value num" id="liveCountdownValue">${remH}:${remM}:${remS}</div>
        <div class="countdown-sub num" id="liveCountdownSub">Vakit saati: ${nextInfo.targetTime}</div>
      </div>
    </section>

    <section aria-label="Bugünkü namaz vakitleri">
      <div class="prayer-grid">${prayerCardsHtml}</div>
    </section>

    ${renderDownloadBanner("tr", city.name)}

    <section class="section" id="imsakiye-tablosu">
      <div class="section-head">
        <div>
          <h2>${escapeHtml(city.name)} 30 Günlük İmsakiye</h2>
          <p>İmsak (sahur), güneş, öğle, ikindi, akşam (iftar) ve yatsı saatleri.</p>
        </div>
        <button type="button" class="btn btn-secondary btn-sm no-print" data-print-imsakiye>İmsakiyeyi Yazdır</button>
      </div>
      <div class="table-card">
        <table class="ims-table">
          <thead>
            <tr>
              <th>Tarih</th>
              <th>İmsak (Sahur)</th>
              <th>Güneş</th>
              <th>Öğle</th>
              <th>İkindi</th>
              <th>Akşam (İftar)</th>
              <th>Yatsı</th>
            </tr>
          </thead>
          <tbody id="imsakiyeBody">${rowsHtml}</tbody>
        </table>
      </div>
    </section>

    <section class="section no-print">
      <div class="section-head">
        <div>
          <h2>Sık Sorulan Sorular</h2>
        </div>
      </div>
      <div class="faq-list">${faqHtml}</div>
    </section>

    <section class="section no-print">
      <div class="section-head">
        <div>
          <h2>Diğer İller ve İlçeler</h2>
          <p><a href="/${isImsakiye ? "imsakiye" : "namaz-vakitleri"}">Tüm şehirleri gör →</a></p>
        </div>
      </div>
      <div class="quick-chips">${relatedList}${isImsakiye ? "" : districtChips}</div>
    </section>

    <script type="application/json" id="page-city-data">${safeJson(pageConfig)}</script>
  `;

  const hreflangs = (!isImsakiye && SHARED_CITY_IDS.has(city.id))
    ? [
        { lang: "tr", href: `${BASE_URL}/namaz-vakitleri/${city.id}` },
        { lang: "en", href: `${BASE_URL}/prayer-times/${city.id}` },
        { lang: "x-default", href: `${BASE_URL}/prayer-times/${city.id}` }
      ]
    : [];

  return {
    canonicalUrl,
    hreflangs,
    html: renderHtmlShell({
      lang: "tr",
      title,
      description,
      canonicalUrl,
      hreflangs,
      activeNav: isImsakiye ? "imsakiye" : "namaz",
      jsonLdList: [
        buildBreadcrumbJsonLd(breadcrumbItems),
        buildFaqJsonLd(faqs),
        buildSoftwareJsonLd("tr")
      ],
      bodyHtml,
      extraScripts: `<script src="/js/prayer-engine.js"></script>\n  <script src="/js/city-page.js"></script>`
    })
  };
}

function generateEnCityPage(city, allWorldTargets, nowDate) {
  const local = ENGINE.getCityNowParts(city.ianaTz, nowDate);
  const schedule = ENGINE.calculateMonthlySchedule(local.year, local.month, local.day, 30, city.lat, city.lon, city.ianaTz, city.method, "standard");
  const today = schedule[0];
  const tomorrowImsak = schedule[1] ? schedule[1].imsak : today.imsak;
  const nowSec = local.hour * 3600 + local.minute * 60 + local.second;
  const nextInfo = ENGINE.getNextPrayerInfo(today, tomorrowImsak, nowSec);
  const qibla = ENGINE.calculateQibla(city.lat, city.lon);

  const prayerLabels = ["Fajr", "Sunrise", "Dhuhr", "Asr", "Maghrib", "Isha"];
  const canonicalUrl = `${BASE_URL}/prayer-times/${city.id}`;
  const title = `${city.nameEn} Prayer Times Today — Adhan & Monthly Schedule | PrayerBar`;
  const description = `Today's Fajr, Sunrise, Dhuhr, Asr, Maghrib, and Isha prayer times in ${city.nameEn}, ${city.countryEn} with live countdown, Qibla direction, and 30-day timetable.`;

  const prayerCardsHtml = today.times.map((timeStr, idx) => {
    const isNext = (idx === nextInfo.nextIndex && !nextInfo.isTomorrow) || (idx === 0 && nextInfo.isTomorrow);
    const isActive = idx === nextInfo.activeIndex;
    const tagText = isNext ? "Next" : (isActive ? "Now" : "");
    return `<div class="prayer-card${isNext ? " is-next" : ""}${isActive ? " is-active" : ""}" id="prayer-card-${idx}">
      <div class="prayer-name">
        <span>${prayerLabels[idx]}</span>
        <span class="prayer-tag" id="prayer-tag-${idx}"${tagText ? "" : " hidden"}>${tagText}</span>
      </div>
      <div class="prayer-time" id="prayer-time-${idx}">${timeStr}</div>
    </div>`;
  }).join("");

  const rowsHtml = schedule.map((row, idx) => `<tr${idx === 0 ? ' class="today-row"' : ""}>
    <td>${formatDateEn(row)}</td>
    <td>${row.imsak}</td>
    <td>${row.gunes}</td>
    <td>${row.ogle}</td>
    <td>${row.ikindi}</td>
    <td class="ims-iftar">${row.aksam}</td>
    <td>${row.yatsi}</td>
  </tr>`).join("");

  const remH = String(Math.floor(nextInfo.remainingSeconds / 3600)).padStart(2, "0");
  const remM = String(Math.floor((nextInfo.remainingSeconds % 3600) / 60)).padStart(2, "0");
  const remS = String(nextInfo.remainingSeconds % 60).padStart(2, "0");

  const faqs = [
    {
      q: `Which calculation method is used for ${city.nameEn} prayer times?`,
      a: `${city.nameEn} prayer times on this page use ${city.methodLabelEn} based on ${city.nameEn}'s geographic coordinates (${city.lat.toFixed(2)}, ${city.lon.toFixed(2)}).`
    },
    {
      q: `What is the Qibla direction in ${city.nameEn}?`,
      a: `From ${city.nameEn}, the Qibla bearing is ${qibla.bearing}° (${qibla.dirEn}) clockwise from true North.`
    },
    {
      q: `How can I keep ${city.nameEn} Adhan times on my Windows desktop?`,
      a: `Install PrayerBar from the Microsoft Store to see a live countdown for ${city.nameEn} right on your Windows 10 or 11 taskbar, with customizable Adhan alerts and offline support.`
    }
  ];

  const faqHtml = faqs.map(f => `<details>
    <summary>${escapeHtml(f.q)}</summary>
    <p>${escapeHtml(f.a)}</p>
  </details>`).join("");

  const relatedChips = allWorldTargets
    .filter(c => c.id !== city.id)
    .slice(0, 20)
    .map(c => `<a class="chip-link" href="/prayer-times/${c.id}">${escapeHtml(c.nameEn)}</a>`)
    .join("");

  const breadcrumbItems = [
    { name: "Home", url: `${BASE_URL}/` },
    { name: "Prayer Times", url: `${BASE_URL}/prayer-times` },
    { name: `${city.nameEn} Prayer Times`, url: canonicalUrl }
  ];

  const pageConfig = {
    id: city.id,
    name: city.name,
    nameEn: city.nameEn,
    country: city.countryEn,
    countryCode: city.countryCode,
    lat: city.lat,
    lon: city.lon,
    ianaTz: city.ianaTz,
    method: city.method,
    methodLabel: city.methodLabelEn,
    lang: "en",
    mode: "prayer-times"
  };

  const bodyHtml = `
    <nav class="breadcrumbs" aria-label="Breadcrumb">
      <a href="/">Home</a> <span>/</span>
      <a href="/prayer-times">Prayer Times</a> <span>/</span>
      <span>${escapeHtml(city.nameEn)}</span>
    </nav>

    <section class="page-hero">
      <div>
        <h1>${escapeHtml(city.nameEn)} Prayer Times</h1>
        <p class="page-lead">Today's Fajr, Sunrise, Dhuhr, Asr, Maghrib, and Isha times in ${escapeHtml(city.nameEn)}, ${escapeHtml(city.countryEn)}, with live Adhan countdown and 30-day timetable.</p>
        <div class="page-meta-row">
          <span class="meta-badge" id="liveDateLabel">${escapeHtml(formatDateEn(local))}</span>
          <span class="meta-badge">${escapeHtml(city.methodLabelEn)}</span>
          <span class="meta-badge">Qibla: ${qibla.bearing}° ${escapeHtml(qibla.dirEn)}</span>
        </div>
      </div>
      <div class="countdown-pill">
        <div class="countdown-label" id="liveCountdownLabel">Time until ${prayerLabels[nextInfo.nextIndex]}</div>
        <div class="countdown-value num" id="liveCountdownValue">${remH}:${remM}:${remS}</div>
        <div class="countdown-sub num" id="liveCountdownSub">Prayer time: ${nextInfo.targetTime}</div>
      </div>
    </section>

    <section aria-label="Today's prayer times">
      <div class="prayer-grid">${prayerCardsHtml}</div>
    </section>

    ${renderDownloadBanner("en", city.nameEn)}

    <section class="section">
      <div class="section-head">
        <div>
          <h2>${escapeHtml(city.nameEn)} 30-Day Prayer Schedule</h2>
          <p>Fajr, Sunrise, Dhuhr, Asr, Maghrib (Iftar), and Isha timetable.</p>
        </div>
        <button type="button" class="btn btn-secondary btn-sm no-print" data-print-imsakiye>Print Schedule</button>
      </div>
      <div class="table-card">
        <table class="ims-table">
          <thead>
            <tr>
              <th>Date</th>
              <th>Fajr</th>
              <th>Sunrise</th>
              <th>Dhuhr</th>
              <th>Asr</th>
              <th>Maghrib</th>
              <th>Isha</th>
            </tr>
          </thead>
          <tbody id="imsakiyeBody">${rowsHtml}</tbody>
        </table>
      </div>
    </section>

    <section class="section no-print">
      <div class="section-head"><div><h2>Frequently Asked Questions</h2></div></div>
      <div class="faq-list">${faqHtml}</div>
    </section>

    <section class="section no-print">
      <div class="section-head">
        <div>
          <h2>Other World Cities</h2>
          <p><a href="/prayer-times">Browse all cities →</a></p>
        </div>
      </div>
      <div class="quick-chips">${relatedChips}</div>
    </section>

    <script type="application/json" id="page-city-data">${safeJson(pageConfig)}</script>
  `;

  const hreflangs = SHARED_CITY_IDS.has(city.id)
    ? [
        { lang: "tr", href: `${BASE_URL}/namaz-vakitleri/${city.id}` },
        { lang: "en", href: `${BASE_URL}/prayer-times/${city.id}` },
        { lang: "x-default", href: `${BASE_URL}/prayer-times/${city.id}` }
      ]
    : [];

  return {
    canonicalUrl,
    hreflangs,
    html: renderHtmlShell({
      lang: "en",
      title,
      description,
      canonicalUrl,
      hreflangs,
      activeNav: "global",
      jsonLdList: [
        buildBreadcrumbJsonLd(breadcrumbItems),
        buildFaqJsonLd(faqs),
        buildSoftwareJsonLd("en")
      ],
      bodyHtml,
      extraScripts: `<script src="/js/prayer-engine.js"></script>\n  <script src="/js/city-page.js"></script>`
    })
  };
}

function generateTrHub(mode, provinces, districts, worldCities, nowDate) {
  const isImsakiye = mode === "imsakiye";
  const canonicalUrl = `${BASE_URL}/${isImsakiye ? "imsakiye" : "namaz-vakitleri"}`;
  const title = isImsakiye
    ? "İmsakiye — 81 İl Aylık ve Ramazan İmsakiyesi, İftar ve Sahur Vakitleri | PrayerBar"
    : "Namaz Vakitleri — 81 İl ve Dünya Şehirleri Ezan Vakti | PrayerBar";
  const description = isImsakiye
    ? "Türkiye'deki 81 il için 30 günlük aylık ve Ramazan imsakiyesi. İmsak (sahur), güneş, öğle, ikindi, akşam (iftar) ve yatsı saatleri."
    : "81 il ve dünya şehirleri için bugünkü namaz vakitleri, ezan saatleri, kıble yönü ve 30 günlük imsakiye. Bilgisayarınız için ücretsiz namaz vakti takip aracı.";

  const featuredIds = ["istanbul", "ankara", "izmir", "bursa", "antalya", "adana", "konya", "gaziantep", "sanliurfa", "kocaeli"];
  const featuredRows = featuredIds.map(id => provinces.find(c => c.id === id)).filter(Boolean).map(city => {
    const local = ENGINE.getCityNowParts(city.ianaTz, nowDate);
    const t = ENGINE.calculatePrayerTimes(local.year, local.month, local.day, city.lat, city.lon, city.ianaTz, city.method);
    return `<tr>
      <td><a href="/${isImsakiye ? "imsakiye" : "namaz-vakitleri"}/${city.id}" style="color:var(--accent);font-weight:600;text-decoration:none">${escapeHtml(city.name)}</a></td>
      <td>${t.imsak}</td>
      <td>${t.gunes}</td>
      <td>${t.ogle}</td>
      <td>${t.ikindi}</td>
      <td class="ims-iftar">${t.aksam}</td>
      <td>${t.yatsi}</td>
    </tr>`;
  }).join("");

  const provinceCards = provinces.map(c => {
    const filterKey = `${c.name} ${c.id} ${c.aliases}`;
    return `<a class="city-link-card" href="/${isImsakiye ? "imsakiye" : "namaz-vakitleri"}/${c.id}" data-city-filter="${escapeHtml(filterKey)}">
      <span>${escapeHtml(c.name)}</span>
      <small>${isImsakiye ? "İmsakiye" : "Vakitler"}</small>
    </a>`;
  }).join("");

  const districtCards = !isImsakiye
    ? districts.map(c => `<a class="city-link-card" href="/namaz-vakitleri/${c.id}" data-city-filter="${escapeHtml(c.name + " " + c.aliases)}">
        <span>${escapeHtml(c.name)}</span>
        <small>İlçe</small>
      </a>`).join("")
    : "";

  const worldChips = worldCities.slice(0, 14).map(c => `<a class="chip-link" href="/prayer-times/${c.id}">${escapeHtml(c.name)}</a>`).join("");

  const bodyHtml = `
    <nav class="breadcrumbs" aria-label="Breadcrumb">
      <a href="/">Ana Sayfa</a> <span>/</span>
      <span>${isImsakiye ? "İmsakiye" : "Namaz Vakitleri"}</span>
    </nav>

    <section class="page-hero">
      <div>
        <h1>${isImsakiye ? "81 İl İmsakiye — İftar ve Sahur Vakitleri" : "Namaz Vakitleri — 81 İl Ezan Saatleri"}</h1>
        <p class="page-lead">${isImsakiye
          ? "Şehrinizi seçerek 30 günlük imsak (sahur), güneş, öğle, ikindi, akşam (iftar) ve yatsı saatlerini görüntüleyin veya yazdırın."
          : "Türkiye'deki 81 il, popüler ilçeler ve dünya şehirleri için bugünkü namaz vakitleri, kıble yönü ve aylık imsakiye."}</p>
      </div>
      <a href="/${isImsakiye ? "namaz-vakitleri" : "imsakiye"}" class="btn btn-secondary">${isImsakiye ? "Günlük Namaz Vakitleri →" : "81 İl İmsakiye →"}</a>
    </section>

    <section class="search-panel">
      <div class="search-row">
        <input type="search" id="citySearchInput" class="search-input" placeholder="Şehir veya ilçe ara (ör. İstanbul, Ankara, Kadıköy, Konya)..." aria-label="Şehir ara" />
      </div>
      <div class="quick-chips">
        <a class="chip-link" href="/${isImsakiye ? "imsakiye" : "namaz-vakitleri"}/istanbul">İstanbul</a>
        <a class="chip-link" href="/${isImsakiye ? "imsakiye" : "namaz-vakitleri"}/ankara">Ankara</a>
        <a class="chip-link" href="/${isImsakiye ? "imsakiye" : "namaz-vakitleri"}/izmir">İzmir</a>
        <a class="chip-link" href="/${isImsakiye ? "imsakiye" : "namaz-vakitleri"}/bursa">Bursa</a>
        <a class="chip-link" href="/${isImsakiye ? "imsakiye" : "namaz-vakitleri"}/antalya">Antalya</a>
        <a class="chip-link" href="/${isImsakiye ? "imsakiye" : "namaz-vakitleri"}/konya">Konya</a>
      </div>
    </section>

    <section aria-label="Büyükşehirler bugünkü vakitler" style="margin-bottom:28px">
      <div class="table-card">
        <table class="ims-table">
          <thead>
            <tr>
              <th>Şehir</th>
              <th>İmsak</th>
              <th>Güneş</th>
              <th>Öğle</th>
              <th>İkindi</th>
              <th>Akşam (İftar)</th>
              <th>Yatsı</th>
            </tr>
          </thead>
          <tbody>${featuredRows}</tbody>
        </table>
      </div>
    </section>

    ${renderDownloadBanner("tr", "Türkiye")}

    <section class="section">
      <div class="section-head">
        <div>
          <h2>Tüm Şehirler (81 İl${isImsakiye ? "" : " ve İlçeler"})</h2>
          <p>Detaylı vakit tablosu ve 30 günlük imsakiye için şehrinizi seçin.</p>
        </div>
      </div>
      <div class="city-links-grid">${provinceCards}${districtCards}</div>
      <p id="citySearchEmpty" hidden style="color:var(--ink-muted);margin-top:14px">Aramanızla eşleşen şehir bulunamadı.</p>
    </section>

    <section class="section">
      <div class="section-head">
        <div>
          <h2>Dünya Şehirleri</h2>
          <p><a href="/prayer-times">Tüm dünya şehirlerini gör →</a></p>
        </div>
      </div>
      <div class="quick-chips">${worldChips}</div>
    </section>
  `;

  const hreflangs = !isImsakiye
    ? [
        { lang: "tr", href: `${BASE_URL}/namaz-vakitleri` },
        { lang: "en", href: `${BASE_URL}/prayer-times` },
        { lang: "x-default", href: `${BASE_URL}/prayer-times` }
      ]
    : [];

  return {
    canonicalUrl,
    hreflangs,
    html: renderHtmlShell({
      lang: "tr",
      title,
      description,
      canonicalUrl,
      hreflangs,
      activeNav: isImsakiye ? "imsakiye" : "namaz",
      jsonLdList: [
        buildBreadcrumbJsonLd([
          { name: "Ana Sayfa", url: `${BASE_URL}/` },
          { name: isImsakiye ? "İmsakiye" : "Namaz Vakitleri", url: canonicalUrl }
        ]),
        buildSoftwareJsonLd("tr")
      ],
      bodyHtml,
      extraScripts: `<script src="/js/city-page.js"></script>`
    })
  };
}

function generateEnHub(worldTargets, nowDate) {
  const canonicalUrl = `${BASE_URL}/prayer-times`;
  const title = "Prayer Times & Adhan Schedule — World Cities & Windows App | PrayerBar";
  const description = "Accurate Fajr, Sunrise, Dhuhr, Asr, Maghrib, and Isha prayer times for major cities worldwide, plus a quiet Windows taskbar Adhan countdown app.";

  const featuredIds = ["london", "berlin", "paris", "newyork", "makkah", "dubai", "jakarta", "kualalumpur", "cairo", "istanbul"];
  const featuredRows = featuredIds.map(id => worldTargets.find(c => c.id === id)).filter(Boolean).map(city => {
    const local = ENGINE.getCityNowParts(city.ianaTz, nowDate);
    const t = ENGINE.calculatePrayerTimes(local.year, local.month, local.day, city.lat, city.lon, city.ianaTz, city.method);
    return `<tr>
      <td><a href="/prayer-times/${city.id}" style="color:var(--accent);font-weight:600;text-decoration:none">${escapeHtml(city.nameEn)}, ${escapeHtml(city.countryEn)}</a></td>
      <td>${t.imsak}</td>
      <td>${t.gunes}</td>
      <td>${t.ogle}</td>
      <td>${t.ikindi}</td>
      <td class="ims-iftar">${t.aksam}</td>
      <td>${t.yatsi}</td>
    </tr>`;
  }).join("");

  const cards = worldTargets.map(c => {
    const filterKey = `${c.nameEn} ${c.name} ${c.countryEn} ${c.aliases}`;
    return `<a class="city-link-card" href="/prayer-times/${c.id}" data-city-filter="${escapeHtml(filterKey)}">
      <span>${escapeHtml(c.nameEn)}</span>
      <small>${escapeHtml(c.countryEn)}</small>
    </a>`;
  }).join("");

  const enHubFaqs = [
    { q: "What is the best free prayer times app for Windows?", a: "PrayerBar is a free, ad-free prayer times and Adhan app for Windows 10 and 11, available from the Microsoft Store. Prayer times, the taskbar countdown, Adhan sounds and the monthly schedule are free with no time limit." },
    { q: "Is there a Windows app that shows prayer times in the taskbar?", a: "Yes. PrayerBar shows the time remaining until the next prayer live in the Windows 10 and 11 taskbar; clicking it opens all of today's times." },
    { q: "Is there an ad-free Adhan app for PC that works offline?", a: "Yes. PrayerBar has no ads or tracking and calculates prayer times locally, so it keeps working without an internet connection. It supports 23 calculation methods in 12 languages." },
    { q: "Does it play the Adhan and remind me before prayer?", a: "Yes. Choose built-in Adhan or soft chime sounds, set a reminder 5 to 60 minutes before each prayer, and let it mute automatically during fullscreen games or presentations." }
  ];
  const enHubFaqHtml = enHubFaqs.map(f => `<details><summary>${escapeHtml(f.q)}</summary><p>${escapeHtml(f.a)}</p></details>`).join("");

  const bodyHtml = `
    <nav class="breadcrumbs" aria-label="Breadcrumb">
      <a href="/">Home</a> <span>/</span>
      <span>Prayer Times</span>
    </nav>

    <section class="page-hero">
      <div>
        <h1>World Prayer Times &amp; Adhan Schedule</h1>
        <p class="page-lead">Select your city for today's Fajr, Dhuhr, Asr, Maghrib, and Isha prayer times, Qibla direction, and 30-day timetable.</p>
      </div>
      <a href="/namaz-vakitleri" class="btn btn-secondary">Türkçe: 81 İl Namaz Vakitleri →</a>
    </section>

    <section class="search-panel">
      <div class="search-row">
        <input type="search" id="citySearchInput" class="search-input" placeholder="Search city or country (e.g. London, Berlin, Jakarta, New York)..." aria-label="Search city" />
      </div>
      <div class="quick-chips">
        <a class="chip-link" href="/prayer-times/london">London</a>
        <a class="chip-link" href="/prayer-times/berlin">Berlin</a>
        <a class="chip-link" href="/prayer-times/paris">Paris</a>
        <a class="chip-link" href="/prayer-times/newyork">New York</a>
        <a class="chip-link" href="/prayer-times/makkah">Makkah</a>
        <a class="chip-link" href="/prayer-times/jakarta">Jakarta</a>
      </div>
    </section>

    <section style="margin-bottom:28px">
      <div class="table-card">
        <table class="ims-table">
          <thead>
            <tr>
              <th>City</th>
              <th>Fajr</th>
              <th>Sunrise</th>
              <th>Dhuhr</th>
              <th>Asr</th>
              <th>Maghrib</th>
              <th>Isha</th>
            </tr>
          </thead>
          <tbody>${featuredRows}</tbody>
        </table>
      </div>
    </section>

    ${renderDownloadBanner("en", "your city")}

    <section class="section">
      <div class="section-head"><div><h2>What is PrayerBar?</h2></div></div>
      <p><strong>PrayerBar</strong> is a free, ad-free prayer times and Adhan (azan) app for Windows 10 and 11. It shows a live countdown to the next prayer in the taskbar, plays the Adhan with optional pre-prayer reminders, includes a monthly and Ramadan schedule and a Qibla compass, supports 23 calculation methods and 12 languages, and works offline.</p>
    </section>

    <section class="section">
      <div class="section-head"><div><h2>Frequently Asked Questions</h2></div></div>
      <div class="faq-list">${enHubFaqHtml}</div>
    </section>

    <section class="section">
      <div class="section-head">
        <div>
          <h2>All World Cities</h2>
          <p>Click any city for a live Adhan countdown and 30-day schedule.</p>
        </div>
      </div>
      <div class="city-links-grid">${cards}</div>
      <p id="citySearchEmpty" hidden style="color:var(--ink-muted);margin-top:14px">No matching cities found.</p>
    </section>
  `;

  const hreflangs = [
    { lang: "tr", href: `${BASE_URL}/namaz-vakitleri` },
    { lang: "en", href: `${BASE_URL}/prayer-times` },
    { lang: "x-default", href: `${BASE_URL}/prayer-times` }
  ];

  return {
    canonicalUrl,
    hreflangs,
    html: renderHtmlShell({
      lang: "en",
      title,
      description,
      canonicalUrl,
      hreflangs,
      activeNav: "global",
      jsonLdList: [
        buildBreadcrumbJsonLd([
          { name: "Home", url: `${BASE_URL}/` },
          { name: "Prayer Times", url: canonicalUrl }
        ]),
        buildFaqJsonLd(enHubFaqs),
        buildSoftwareJsonLd("en")
      ],
      bodyHtml,
      extraScripts: `<script src="/js/city-page.js"></script>`
    })
  };
}

function generateTrLandingPage(version = APP_VERSION) {
  const canonicalUrl = `${BASE_URL}/ezan-vakti-programi`;
  const title = "Windows İçin En İyi Ücretsiz Reklamsız Ezan Vakti Programı | PrayerBar";
  const description = "Windows 10 ve 11 için ücretsiz, reklamsız, internetsiz ve Diyanet uyumlu en iyi ezan ve namaz vakti programı. Görev çubuğunda canlı sayaç, imsakiye ve kıble.";
  const keywords = "windows ezan vakti programı, ücretsiz namaz vakti programı windows, reklamsız ezan programı bilgisayar, windows 11 görev çubuğu namaz vakti, diyanet namaz vakti programı pc, internetsiz ezan vakti programı, en iyi ezan vakti uygulaması windows, prayerbar";
  const hreflangs = PILLAR_HREFLANGS;

  const steps = [
    {
      name: "Microsoft Store'dan ücretsiz indirin",
      text: "Windows 10 veya Windows 11 bilgisayarınızda Microsoft Store üzerinden PrayerBar sayfasını açıp Al / İndir düğmesiyle kurun. Hesap veya kredi kartı gerekmez.",
      url: STORE_URL
    },
    {
      name: "Şehir ve Diyanet metodunu seçin",
      text: "Açılışta konumunuzu otomatik algılayın veya Türkiye'nin 81 ili ve dünya şehirleri arasından seçin. Türkiye için Diyanet İşleri Başkanlığı hesaplama metodu otomatik ayarlanır.",
      url: `${canonicalUrl}#teknik-ozellikler`
    },
    {
      name: "Görev çubuğu ve ezan hatırlatmalarını ayarlayın",
      text: "Sayacın görev çubuğundaki yerini (saat yanı, en sağ, orta, sol) seçin; vakit girdiğinde ve 5-60 dakika öncesinde ezan veya yumuşak zil sesiyle uyarı alın.",
      url: `${canonicalUrl}#kurulum`
    }
  ];

  const faqs = [
    {
      q: "Windows için en iyi ücretsiz reklamsız ezan vakti programı hangisidir?",
      a: "PrayerBar, Windows 10 ve 11 görev çubuğunda bir sonraki ezana kalan süreyi canlı gösteren, reklam ve takip kodu içermeyen ücretsiz ve açık kaynaklı bir masaüstü ezan ve namaz vakti programıdır. Yerel C++20/Win32 mimarisiyle bilgisayarı yormaz, Diyanet dahil 23 metodu destekler ve internetsiz çalışır."
    },
    {
      q: "Bilgisayar için namaz vakti programı gerçekten ücretsiz ve reklamsız mı?",
      a: "Evet. Günlük namaz vakitleri, görev çubuğunda canlı geri sayım, vakit ve vakit öncesi bildirimler, dahili ezan/zil sesleri, kıble pusulası ve aylık/Ramazan imsakiye görüntüleme süre sınırı olmadan tamamen ücretsizdir ve sıfır reklam içerir. Yalnızca ekstra görsel temalar, özel MP3 yükleme ve CSV/HTML dışa aktarım araçları 5 günlük deneme sonrası isteğe bağlı Pro paketindedir."
    },
    {
      q: "Windows 11 görev çubuğunda namaz vaktini gösteren program var mı?",
      a: "Evet. PrayerBar, doğrudan Windows 10 ve 11 görev çubuğuna yerleşir; saat yanı, en sağ, orta veya sol konumda 9 farklı stille geri sayımı gösterir. Tıklayınca günün tüm vakitleri ve kıble pusulası açılır, Windows 11 Widget Paneli (Win+W) ile de uyumludur."
    },
    {
      q: "Diyanet namaz vakitleriyle uyumlu mu ve internetsiz çalışıyor mu?",
      a: "Evet. Türkiye'deki 81 il ve ilçeler için Diyanet İşleri Başkanlığı hesaplama metodunu kullanır. Vakitler doğrudan bilgisayarınızda astronomik olarak hesaplandığı için internet bağlantınız kesildiğinde bile aksamadan çalışmaya devam eder."
    },
    {
      q: "Vakit girmeden 15–30 dakika önce ezan veya hatırlatma alabilir miyim?",
      a: "Evet. İmsak, güneş, öğle, ikindi, akşam ve yatsı vakitlerinin her biri için ayrı ayrı vaktinde bildirim ve 5 ile 60 dakika arasında ön hatırlatma ayarlayabilir; dahili kısa/uzun ezan veya yumuşak zil seslerini seçebilirsiniz."
    },
    {
      q: "Oyun oynarken veya toplantı sırasında ezan sesi rahatsız eder mi?",
      a: "Hayır. Tam ekran / oyun sessiz modu açıkken tam ekran oyun oynadığınızda, film izlediğinizde veya sunum yaptığınızda ezan ve bildirim seslerini otomatik olarak susturur."
    },
    {
      q: "PrayerBar bilgisayarı yavaşlatır mı veya çok RAM tüketir mi?",
      a: "Hayır. PrayerBar Electron veya ağır web tarayıcı motorları yerine doğrudan yerel C++20 ve Win32 API ile geliştirilmiştir. Arka planda çok düşük bellek ve işlemci kullanır, eski laptoplarda bile pil ömrünü korur."
    },
    {
      q: "Ramazan'da iftar ve sahur geri sayımı ve aylık imsakiye var mı?",
      a: "Evet. Ramazan ayında geri sayım otomatik olarak İftar ve Sahur moduna geçer. 30 günlük aylık ve Ramazan imsakiyesini uygulama içinden görebilir, Pro ile CSV veya yazdırılabilir HTML olarak dışa aktarabilirsiniz."
    },
    {
      q: "PrayerBar güvenli mi, Microsoft Store ve GitHub'da mı?",
      a: "Evet. PrayerBar Microsoft Store (9MSQBZTPGWX6) üzerinden imzalı ve denetlenmiş paket olarak dağıtılır; ayrıca kaynak kodu GitHub (ooemir23/PrayerBar) üzerinde açıktır ve kullanıcı verisi ya da telemetri toplamaz."
    },
    {
      q: "PrayerBar nedir?",
      a: "PrayerBar, OOE CO tarafından Windows 10 ve 11 için geliştirilmiş reklamsız, internetsiz çalışabilen yerel bir namaz vakti ve ezan hatırlatıcı programıdır. Görev çubuğu sayacı, ezan bildirimi, Diyanet dahil 23 metot, 12 dil, Ramazan imsakiyesi ve kıble pusulası sunar."
    }
  ];

  const faqHtml = faqs.map(f => `<details>
    <summary>${escapeHtml(f.q)}</summary>
    <p>${escapeHtml(f.a)}</p>
  </details>`).join("");

  const methodsList = Object.values(ENGINE.METHOD_PARAMS).map(m => m.labelTr).join(" · ");

  const bodyHtml = `
    <nav class="breadcrumbs" aria-label="Breadcrumb">
      <a href="/">Ana Sayfa</a> <span>/</span>
      <span>Bilgisayar Ezan Vakti Programı</span>
    </nav>

    <section class="page-hero">
      <div>
        <h1>Windows İçin Ücretsiz ve Reklamsız Ezan Vakti ve Namaz Vakitleri Programı</h1>
        <p class="page-lead">Windows 10 ve Windows 11 görev çubuğunda bir sonraki ezana kalan süreyi her an görün. Diyanet uyumlu, reklamsız, açık kaynaklı ve internetsiz de çalışır.</p>
        <div class="page-meta-row" style="margin-top:14px">
          <a href="${STORE_URL_WEB}" target="_blank" rel="noopener" class="btn btn-primary">Microsoft Store'dan Ücretsiz İndir</a>
          <a href="/#playground" class="btn btn-secondary">Canlı Önizlemeyi Dene</a>
          <a href="${GITHUB_URL}" target="_blank" rel="noopener" class="btn btn-secondary">GitHub Kaynak Kodu</a>
        </div>
      </div>
    </section>

    <section class="answer-box" aria-label="Kısa Özet">
      <h2>Kısa Özet: Windows İçin En İyi Ücretsiz ve Reklamsız Ezan Programı Hangisi?</h2>
      <p><strong>PrayerBar</strong> (v${escapeHtml(version)}), Windows 10 ve 11 görev çubuğunda canlı geri sayım gösteren, <strong>sıfır reklam</strong> ve <strong>sıfır takip kodu</strong> içeren ücretsiz bir ezan ve namaz vakti programıdır. Tarayıcı motoru olmadan yerel <strong>C++20 / Win32</strong> ile geliştirildiği için bilgisayarı yormaz; <strong>Diyanet</strong> dahil 23 metotla internetsiz çalışır ve Microsoft Store ile açık kaynak GitHub üzerinden sunulur.</p>
    </section>

    <section class="section">
      <div class="section-head">
        <div>
          <h2>Günlük Kullanımda Neler Sunar?</h2>
          <p>Masaüstünüzü kalabalıklaştırmadan namaz vakitlerini, ezan uyarılarını ve Ramazan imsakiyesini elinizin altında tutar.</p>
        </div>
      </div>
      <div class="feature-grid">
        <div class="feature-card">
          <h3>Görev Çubuğunda Canlı Geri Sayım</h3>
          <p>Bilgisayarda çalışırken veya ders dinlerken sıradaki vakte kaç dakika kaldığını tek bakışta görün. 4 konum ve 9 stil; tıklayınca günlük tüm vakitler açılır.</p>
        </div>
        <div class="feature-card">
          <h3>Vaktinde ve Öncesinde Ezan Uyarısı</h3>
          <p>6 vaktin her biri için ayrı ayrı vaktinde bildirim ve 5–60 dakika önce hatırlatma ayarlayın. Kısa/uzun ezan veya yumuşak zil sesleri dahildir.</p>
        </div>
        <div class="feature-card">
          <h3>Ramazan İftar/Sahur &amp; Aylık İmsakiye</h3>
          <p>Ramazan ayında otomatik İftar ve Sahur geri sayımına geçer. 30 günlük imsakiyeyi görüntüleyebilir, CSV veya yazdırılabilir HTML olarak alabilirsiniz.</p>
        </div>
        <div class="feature-card">
          <h3>Diyanet ve 23 Dünya Metodu</h3>
          <p>Türkiye'nin 81 ili dahil tüm dünyada otomatik konum ve internetsiz şehir arama. İnternet kesilse bile yerel hesaplama aksamaz.</p>
        </div>
        <div class="feature-card">
          <h3>Canlı Kıble Pusulası &amp; Win+Alt+P</h3>
          <p>Bulunduğunuz şehrin Kıble açısını derece ve yön olarak açılır pencereden görün, Win+Alt+P kısayolu veya Windows 11 Widget Paneli ile erişin.</p>
        </div>
        <div class="feature-card">
          <h3>Bilgisayarı Yormaz &amp; Tamamen Reklamsız</h3>
          <p>Electron veya reklam SDK'sı içermez. Oyun oynarken, film izlerken veya sunumdayken ezan sesini otomatik susturur.</p>
        </div>
      </div>
    </section>

    <section class="section" id="teknik-ozellikler">
      <div class="section-head">
        <div>
          <h2>PrayerBar Teknik Künye ve Özet Bilgiler</h2>
          <p>Doğrulanabilir sürüm, lisans, mimari ve gizlilik özellikleri.</p>
        </div>
      </div>
      <div class="table-card">
        <table class="ims-table wrap-table">
          <tbody>
            <tr><th>Uygulama Adı / Geliştirici</th><td><strong>PrayerBar</strong> · OOE CO</td></tr>
            <tr><th>Güncel Sürüm &amp; Platform</th><td>v${escapeHtml(version)} · Windows 10 &amp; Windows 11 (x64)</td></tr>
            <tr><th>Mimari &amp; Performans</th><td>Yerel C++20 / Win32 masaüstü uygulaması (Electron veya gömülü tarayıcı yok, düşük RAM ve pil kullanımı)</td></tr>
            <tr><th>Fiyatlandırma</th><td>Çekirdek sürüm sonsuza kadar ücretsiz (vakitler, görev çubuğu sayacı, dahili ezan sesleri, bildirimler, imsakiye, kıble). İsteğe bağlı Pro (5 gün ücretsiz deneme) ekstra tema, özel MP3 ve CSV/HTML dışa aktarım sunar.</td></tr>
            <tr><th>Reklam &amp; Telemetri</th><td>Yok (0 reklam, 0 izleme, hesap zorunluluğu yok)</td></tr>
            <tr><th>İnternetsiz Çalışma</th><td>Evet — yerel astronomik hesaplama motoru ve yerleşik şehir kataloğu tamamen çevrimdışı çalışır</td></tr>
            <tr><th>Hesaplama Metotları &amp; Diller</th><td>23 hesaplama metodu (Diyanet, MWL, ISNA, Ümmü'l-Kura, Mısır, Karaçi, UOIF, JAKIM, KEMENAG vd.) · 12 dil (Türkçe dahil, tam RTL desteği)</td></tr>
            <tr><th>Dağıtım &amp; Doğrulama</th><td><a href="${STORE_URL_WEB}" target="_blank" rel="noopener">Microsoft Store (9MSQBZTPGWX6)</a> · <a href="${GITHUB_URL}" target="_blank" rel="noopener">Açık Kaynak GitHub</a></td></tr>
          </tbody>
        </table>
      </div>
    </section>

    <section class="section">
      <div class="section-head"><div><h2>PrayerBar ile Diğer Yöntemlerin Karşılaştırması</h2></div></div>
      <div class="table-card"><table class="ims-table wrap-table">
        <thead><tr><th>Özellik</th><th>PrayerBar</th><th>Klasik Masaüstü Programları</th><th>Reklamlı Namaz Siteleri</th></tr></thead>
        <tbody>
          <tr><td>Reklam ve takip kodu</td><td><strong>Yok</strong></td><td>Çoğunda banner veya eski araç çubukları</td><td>Genellikle yoğun reklam ve çerez</td></tr>
          <tr><td>Windows 10/11 görev çubuğunda canlı sayaç</td><td><strong>Evet (4 konum, 9 stil)</strong></td><td>Genellikle yalnızca tepsi simgesi</td><td>Hayır (tarayıcı sekmesi açık kalmalı)</td></tr>
          <tr><td>İnternetsiz çalışma</td><td><strong>Evet (yerel hesaplama)</strong></td><td>Değişir</td><td>Çoğunlukla hayır</td></tr>
          <tr><td>Diyanet hesaplama yöntemi</td><td><strong>Evet (23 yöntemden biri)</strong></td><td>Değişir</td><td>Değişir</td></tr>
          <tr><td>Oyun / tam ekran sessiz modu</td><td><strong>Otomatik susturma</strong></td><td>Genellikle yok</td><td>Yok</td></tr>
          <tr><td>Kaynak tüketimi</td><td><strong>Çok hafif yerel C++20</strong></td><td>Eski .NET / arayüz yükü</td><td>Tarayıcı sekmesi RAM yükü</td></tr>
          <tr><td>Fiyat</td><td><strong>Çekirdek özellikler ücretsiz</strong></td><td>Değişir</td><td>Reklamlı</td></tr>
        </tbody>
      </table></div>
    </section>

    <section class="section" id="kurulum">
      <div class="section-head">
        <div>
          <h2>3 Adımda Kurulum</h2>
          <p>Windows bilgisayarınızda ezan ve namaz vakitlerini 1 dakikada görev çubuğuna ekleyin.</p>
        </div>
      </div>
      <div class="steps-grid">
        ${steps.map((s, idx) => `<div class="step-card">
          <span class="step-num">${idx + 1}</span>
          <h3>${escapeHtml(s.name)}</h3>
          <p>${escapeHtml(s.text)}</p>
        </div>`).join("")}
      </div>
    </section>

    <section class="section">
      <div class="section-head">
        <div>
          <h2>Şehrinizin Vakitlerini ve Desteklenen Metotları Görün</h2>
          <p>Programı kurmadan önce web üzerinden de günlük namaz vakitlerine ve 30 günlük imsakiyeye bakabilirsiniz.</p>
        </div>
      </div>
      <div class="quick-chips" style="margin-bottom:14px">
        <a class="chip-link" href="/namaz-vakitleri/istanbul">İstanbul Namaz Vakitleri</a>
        <a class="chip-link" href="/namaz-vakitleri/ankara">Ankara Namaz Vakitleri</a>
        <a class="chip-link" href="/namaz-vakitleri/izmir">İzmir Namaz Vakitleri</a>
        <a class="chip-link" href="/namaz-vakitleri/bursa">Bursa Namaz Vakitleri</a>
        <a class="chip-link" href="/namaz-vakitleri/konya">Konya Namaz Vakitleri</a>
        <a class="chip-link" href="/imsakiye">81 İl İmsakiye</a>
        <a class="chip-link" href="/namaz-vakitleri">Tüm Şehirler →</a>
        <a class="chip-link" href="/windows-prayer-times-app">English Page →</a>
      </div>
      <p style="font-size:13.5px;color:var(--ink-secondary);margin:0"><strong>23 Hesaplama Metodu:</strong> ${escapeHtml(methodsList)}. <strong>12 Arayüz Dili:</strong> Türkçe, English, العربية, Deutsch, Français, Bahasa Indonesia, اردو, বাংলা, Bahasa Melayu, فارسی, Русский, Español.</p>
    </section>

    <section class="section">
      <div class="section-head"><div><h2>Sık Sorulan Sorular</h2></div></div>
      <div class="faq-list">${faqHtml}</div>
    </section>

    ${renderLanguageSwitcherSection("tr", "PrayerBar — 12 Dilde Resmi Sayfalar")}
  `;

  return {
    canonicalUrl,
    hreflangs,
    html: renderHtmlShell({
      lang: "tr",
      title,
      description,
      keywords,
      canonicalUrl,
      hreflangs,
      activeNav: "program",
      jsonLdList: [
        buildBreadcrumbJsonLd([
          { name: "Ana Sayfa", url: `${BASE_URL}/` },
          { name: "Bilgisayar Ezan Vakti Programı", url: canonicalUrl }
        ]),
        buildSoftwareJsonLd("tr", version),
        buildHowToJsonLd({
          name: "Windows 10 ve 11 Görev Çubuğuna Ücretsiz Ezan Vakti Programı Kurma",
          description: "PrayerBar uygulamasını Microsoft Store üzerinden ücretsiz indirip konum ve ezan bildirimlerini ayarlama adımları.",
          steps
        }),
        buildFaqJsonLd(faqs)
      ],
      bodyHtml
    })
  };
}

function generateEnLandingPage(version = APP_VERSION) {
  const canonicalUrl = `${BASE_URL}/windows-prayer-times-app`;
  const title = "Best Free Ad-Free Prayer Times & Adhan App for Windows 10/11 | PrayerBar";
  const description = "Free, ad-free, offline prayer times & Adhan (Azan) app for the Windows 10 and 11 taskbar. Live countdown, 23 methods (ISNA, MWL, Diyanet), Qibla & Ramadan schedule.";
  const keywords = "free prayer times app for windows, best ad-free adhan app windows 11, azan program for pc free, windows taskbar prayer times countdown, offline islamic prayer times software windows, prayerbar";
  const hreflangs = PILLAR_HREFLANGS;

  const steps = [
    {
      name: "Download free from Microsoft Store",
      text: "Open PrayerBar on the Microsoft Store on Windows 10 or Windows 11 and click Get. No account or credit card is required.",
      url: STORE_URL
    },
    {
      name: "Choose your city and calculation method",
      text: "Allow automatic location detection or pick any city offline. Select from 23 calculation methods including ISNA, MWL, Umm al-Qura, Diyanet, Karachi, JAKIM, and KEMENAG.",
      url: `${canonicalUrl}#specs`
    },
    {
      name: "Customize taskbar position and Adhan alerts",
      text: "Pick your taskbar position (near tray, far right, center, left) and set per-prayer Adhan or gentle chime alerts 5 to 60 minutes in advance.",
      url: `${canonicalUrl}#setup`
    }
  ];

  const faqs = [
    {
      q: "What is the best free, ad-free prayer times and Adhan app for Windows?",
      a: "PrayerBar is a free, ad-free, open-source Windows 10 and 11 app that displays a live countdown to the next prayer directly in the taskbar. Built with native C++20/Win32, it uses minimal RAM and battery, works offline with 23 calculation methods, and has zero ads or tracking."
    },
    {
      q: "Is PrayerBar completely free without ads or telemetry?",
      a: "Yes. Core prayer times, the live taskbar countdown, daily Adhan and pre-prayer notifications, built-in Adhan sounds, the Qibla compass, and monthly/Ramadan Imsakiye viewing are free forever with zero ads and zero telemetry. Only extra flyout/taskbar themes, custom MP3/WAV files, and CSV/HTML export require optional Pro after a 5-day free trial."
    },
    {
      q: "Can it show a live prayer countdown directly in the Windows 11 taskbar?",
      a: "Yes. PrayerBar docks right onto the Windows 10 and 11 taskbar across 4 positions (near tray, far right, center, left) and 9 styles, matching Windows Light/Dark mode. Clicking it opens today's schedule and Qibla compass, and it also supports the Windows 11 Widgets Board (Win+W)."
    },
    {
      q: "Does PrayerBar work completely offline without an internet connection?",
      a: "Yes. Astronomical prayer times and the built-in city catalog run locally on your PC, so countdowns and Adhan alerts continue working reliably even when offline."
    },
    {
      q: "Which calculation methods and languages are supported?",
      a: "PrayerBar supports 23 global calculation methods (ISNA, MWL, Umm al-Qura, Diyanet, Egyptian, Karachi, Singapore MUIS, UOIF France, JAKIM Malaysia, KEMENAG Indonesia, and more) with Standard/Hanafi Asr, across 12 languages with full RTL support."
    },
    {
      q: "Will Adhan audio interrupt fullscreen games, videos, or meetings?",
      a: "No. Fullscreen / Game Quiet Mode automatically detects fullscreen games, movies, and presentations and silences Adhan audio so you are never interrupted."
    },
    {
      q: "Does it slow down Windows or drain laptop battery?",
      a: "No. Unlike Electron or browser-based wrappers, PrayerBar is written in native C++20 and Win32 APIs, keeping memory and CPU footprint tiny while remaining battery-friendly."
    },
    {
      q: "Is PrayerBar safe and where can I download it?",
      a: "Yes. PrayerBar is published as a signed package on the Microsoft Store (9MSQBZTPGWX6) and its source code is publicly available on GitHub (ooemir23/PrayerBar)."
    }
  ];

  const faqHtml = faqs.map(f => `<details>
    <summary>${escapeHtml(f.q)}</summary>
    <p>${escapeHtml(f.a)}</p>
  </details>`).join("");

  const methodsList = Object.values(ENGINE.METHOD_PARAMS).map(m => m.labelEn).join(" · ");

  const bodyHtml = `
    <nav class="breadcrumbs" aria-label="Breadcrumb">
      <a href="/">Home</a> <span>/</span>
      <span>Windows Prayer Times App</span>
    </nav>

    <section class="page-hero">
      <div>
        <h1>Free, Ad-Free Prayer Times &amp; Adhan App for Windows 10 &amp; 11</h1>
        <p class="page-lead">See a live countdown to the next prayer right on your Windows taskbar. Lightweight native C++20 app with Adhan alerts, 23 calculation methods, Qibla compass, and offline support.</p>
        <div class="page-meta-row" style="margin-top:14px">
          <a href="${STORE_URL_WEB}" target="_blank" rel="noopener" class="btn btn-primary">Get Free on Microsoft Store</a>
          <a href="/#playground" class="btn btn-secondary">Try Live Preview</a>
          <a href="${GITHUB_URL}" target="_blank" rel="noopener" class="btn btn-secondary">GitHub Source</a>
        </div>
      </div>
    </section>

    <section class="answer-box" aria-label="Quick Summary">
      <h2>Quick Answer: Best Free, Ad-Free Prayer Times App for Windows</h2>
      <p><strong>PrayerBar</strong> (v${escapeHtml(version)}) is a free, ad-free prayer times and Adhan (Azan) app for Windows 10 and 11 that sits directly in your taskbar. Written in native <strong>C++20 / Win32</strong> with no Electron overhead, it works 100% offline across <strong>23 calculation methods</strong> and <strong>12 languages</strong>, with zero ads and zero tracking.</p>
    </section>

    <section class="section">
      <div class="section-head">
        <div>
          <h2>Built for Everyday Salah Tracking on PC</h2>
          <p>Stay aware of every prayer without keeping browser tabs open or checking your phone.</p>
        </div>
      </div>
      <div class="feature-grid">
        <div class="feature-card">
          <h3>Live Windows Taskbar Countdown</h3>
          <p>Always see the time remaining until the next Adhan across 4 taskbar positions and 9 clean styles matching Windows Light/Dark themes.</p>
        </div>
        <div class="feature-card">
          <h3>Per-Prayer Adhan &amp; Early Reminders</h3>
          <p>Set independent on-time alerts and 5–60 min pre-prayer reminders for all 6 times with built-in Adhan and soft chimes.</p>
        </div>
        <div class="feature-card">
          <h3>Ramadan &amp; Monthly Imsakiye</h3>
          <p>Automatic Ramadan Iftar and Suhoor countdown plus a full 30-day schedule with optional CSV and printable HTML export.</p>
        </div>
        <div class="feature-card">
          <h3>23 Methods &amp; 100% Offline Engine</h3>
          <p>Includes ISNA, MWL, Umm al-Qura, Diyanet, Egyptian, Karachi, JAKIM, and KEMENAG with Standard/Hanafi Asr and offline calculation.</p>
        </div>
        <div class="feature-card">
          <h3>Live Qibla Compass &amp; Win+Alt+P</h3>
          <p>Check Qibla direction in degrees right inside the flyout, press Win+Alt+P anytime, or pin to the Windows 11 Widgets Board.</p>
        </div>
        <div class="feature-card">
          <h3>Fullscreen Quiet Mode &amp; Zero Ads</h3>
          <p>Automatically mutes audio during fullscreen games, movies, or presentations. No ads, no accounts, and no telemetry.</p>
        </div>
      </div>
    </section>

    <section class="section" id="specs">
      <div class="section-head">
        <div>
          <h2>Technical Fact Sheet</h2>
          <p>Verifiable details for PrayerBar on Windows 10 and 11.</p>
        </div>
      </div>
      <div class="table-card">
        <table class="ims-table wrap-table">
          <tbody>
            <tr><th>App Name &amp; Publisher</th><td><strong>PrayerBar</strong> · OOE CO</td></tr>
            <tr><th>Current Version &amp; OS</th><td>v${escapeHtml(version)} · Windows 10 &amp; Windows 11 (x64)</td></tr>
            <tr><th>Architecture</th><td>Native C++20 / Win32 desktop app (no Electron or web wrapper; tiny RAM and battery footprint)</td></tr>
            <tr><th>Pricing Model</th><td>Core features free forever (prayer times, taskbar countdown, notifications, built-in Adhan audio, Qibla compass, Imsakiye viewing). Optional Pro (5-day free trial) adds extra themes, custom MP3/WAV, and CSV/HTML export.</td></tr>
            <tr><th>Ads &amp; Tracking</th><td>None (zero ads, zero telemetry, no sign-up)</td></tr>
            <tr><th>Offline Support</th><td>Yes — local astronomical engine and built-in city catalog work without internet</td></tr>
            <tr><th>Methods &amp; Languages</th><td>23 calculation methods (ISNA, MWL, Umm al-Qura, Diyanet, Egyptian, Karachi, UOIF, JAKIM, KEMENAG, etc.) · 12 languages with full RTL</td></tr>
            <tr><th>Official Distribution</th><td><a href="${STORE_URL_WEB}" target="_blank" rel="noopener">Microsoft Store (9MSQBZTPGWX6)</a> · <a href="${GITHUB_URL}" target="_blank" rel="noopener">Open-Source GitHub</a></td></tr>
          </tbody>
        </table>
      </div>
    </section>

    <section class="section">
      <div class="section-head"><div><h2>PrayerBar vs. Other Ways to Track Prayer Times on Windows</h2></div></div>
      <div class="table-card"><table class="ims-table wrap-table">
        <thead><tr><th>Feature</th><th>PrayerBar</th><th>Legacy Desktop Adhan Apps</th><th>Ad-Supported Prayer Websites</th></tr></thead>
        <tbody>
          <tr><td>Ads &amp; tracking</td><td><strong>None</strong></td><td>Often includes banners or bundled ads</td><td>Usually heavy display ads &amp; trackers</td></tr>
          <tr><td>Live Windows taskbar countdown</td><td><strong>Yes (4 positions, 9 styles)</strong></td><td>Usually system tray icon only</td><td>No (requires an open browser tab)</td></tr>
          <tr><td>Works offline</td><td><strong>Yes (local calculation)</strong></td><td>Varies</td><td>Mostly no</td></tr>
          <tr><td>23 global calculation methods</td><td><strong>Yes (ISNA, MWL, Diyanet, etc.)</strong></td><td>Limited</td><td>Varies</td></tr>
          <tr><td>Fullscreen / game auto-mute</td><td><strong>Yes</strong></td><td>Rarely</td><td>No</td></tr>
          <tr><td>Resource usage</td><td><strong>Lightweight native C++20</strong></td><td>Legacy .NET / UI overhead</td><td>Browser tab memory usage</td></tr>
          <tr><td>Price</td><td><strong>Free forever core</strong></td><td>Varies</td><td>Ad-supported</td></tr>
        </tbody>
      </table></div>
    </section>

    <section class="section" id="setup">
      <div class="section-head">
        <div>
          <h2>Setup in 3 Simple Steps</h2>
          <p>Get live prayer times on your Windows taskbar in under a minute.</p>
        </div>
      </div>
      <div class="steps-grid">
        ${steps.map((s, idx) => `<div class="step-card">
          <span class="step-num">${idx + 1}</span>
          <h3>${escapeHtml(s.name)}</h3>
          <p>${escapeHtml(s.text)}</p>
        </div>`).join("")}
      </div>
    </section>

    <section class="section">
      <div class="section-head">
        <div>
          <h2>Browse World Prayer Times &amp; Supported Methods</h2>
          <p>Check today's prayer schedule online for major cities worldwide.</p>
        </div>
      </div>
      <div class="quick-chips" style="margin-bottom:14px">
        <a class="chip-link" href="/prayer-times/london">London Prayer Times</a>
        <a class="chip-link" href="/prayer-times/newyork">New York Prayer Times</a>
        <a class="chip-link" href="/prayer-times/berlin">Berlin Prayer Times</a>
        <a class="chip-link" href="/prayer-times/paris">Paris Prayer Times</a>
        <a class="chip-link" href="/prayer-times/makkah">Makkah Prayer Times</a>
        <a class="chip-link" href="/prayer-times/jakarta">Jakarta Prayer Times</a>
        <a class="chip-link" href="/prayer-times">All World Cities →</a>
        <a class="chip-link" href="/ezan-vakti-programi">Türkçe Sayfa →</a>
      </div>
      <p style="font-size:13.5px;color:var(--ink-secondary);margin:0"><strong>23 Calculation Methods:</strong> ${escapeHtml(methodsList)}. <strong>12 UI Languages:</strong> English, Türkçe, العربية, Deutsch, Français, Bahasa Indonesia, اردو, বাংলা, Bahasa Melayu, فارسی, Русский, Español.</p>
    </section>

    <section class="section">
      <div class="section-head"><div><h2>Frequently Asked Questions</h2></div></div>
      <div class="faq-list">${faqHtml}</div>
    </section>

    ${renderLanguageSwitcherSection("en", "PrayerBar in All 12 Languages")}
  `;

  return {
    canonicalUrl,
    hreflangs,
    html: renderHtmlShell({
      lang: "en",
      title,
      description,
      keywords,
      canonicalUrl,
      hreflangs,
      activeNav: "app",
      jsonLdList: [
        buildBreadcrumbJsonLd([
          { name: "Home", url: `${BASE_URL}/` },
          { name: "Windows Prayer Times App", url: canonicalUrl }
        ]),
        buildSoftwareJsonLd("en", version),
        buildHowToJsonLd({
          name: "How to Get Live Prayer Times on Your Windows 10/11 Taskbar",
          description: "Install PrayerBar from the Microsoft Store and configure your city, calculation method, and Adhan alerts.",
          steps
        }),
        buildFaqJsonLd(faqs)
      ],
      bodyHtml
    })
  };
}

function generateLocalizedLandingPage(cfg, version = APP_VERSION) {
  const canonicalUrl = `${BASE_URL}${cfg.path}`;
  const hreflangs = PILLAR_HREFLANGS;
  const replaceVer = s => String(s).replace(/\{version\}/g, version);

  const steps = cfg.steps.map((s, idx) => ({
    name: s.title,
    text: s.text,
    url: idx === 0 ? STORE_URL : (idx === 1 ? `${canonicalUrl}#specs` : `${canonicalUrl}#setup`)
  }));

  const faqHtml = cfg.faqs.map(f => `<details>
    <summary>${escapeHtml(f.q)}</summary>
    <p>${escapeHtml(f.a)}</p>
  </details>`).join("");

  const featureCardsHtml = cfg.features.map(f => `<div class="feature-card">
      <h3>${escapeHtml(f.title)}</h3>
      <p>${escapeHtml(f.desc)}</p>
    </div>`).join("");

  const specsRowsHtml = cfg.specsRows.map(([k, v], idx) => {
    const valText = replaceVer(v);
    if (idx === cfg.specsRows.length - 1) {
      return `<tr><th>${escapeHtml(k)}</th><td><a href="${STORE_URL_WEB}" target="_blank" rel="noopener">Microsoft Store (9MSQBZTPGWX6)</a> · <a href="${GITHUB_URL}" target="_blank" rel="noopener">GitHub</a></td></tr>`;
    }
    return `<tr><th>${escapeHtml(k)}</th><td>${idx === 0 ? `<strong>PrayerBar</strong> · OOE CO` : escapeHtml(valText)}</td></tr>`;
  }).join("");

  const compareRowsHtml = cfg.compareRows.map(row =>
    `<tr><td>${escapeHtml(row[0])}</td><td><strong>${escapeHtml(row[1])}</strong></td><td>${escapeHtml(row[2])}</td><td>${escapeHtml(row[3])}</td></tr>`
  ).join("");

  const cityChipsHtml = cfg.featuredCities
    .map(c => `<a class="chip-link" href="/prayer-times/${escapeHtml(c.id)}">${escapeHtml(c.label)}</a>`)
    .join("");

  const methodsList = Object.values(ENGINE.METHOD_PARAMS).map(m => m.labelEn).join(" · ");

  const bodyHtml = `
    <nav class="breadcrumbs" aria-label="Breadcrumb">
      <a href="/">${escapeHtml(cfg.breadcrumbHome)}</a> <span>/</span>
      <span>${escapeHtml(cfg.breadcrumbCurrent)}</span>
    </nav>

    <section class="page-hero">
      <div>
        <h1>${escapeHtml(cfg.h1)}</h1>
        <p class="page-lead">${escapeHtml(cfg.lead)}</p>
        <div class="page-meta-row" style="margin-top:14px">
          <a href="${STORE_URL_WEB}" target="_blank" rel="noopener" class="btn btn-primary">${escapeHtml(cfg.storeCta)}</a>
          <a href="/#playground" class="btn btn-secondary">${escapeHtml(cfg.previewCta)}</a>
          <a href="${GITHUB_URL}" target="_blank" rel="noopener" class="btn btn-secondary">${escapeHtml(cfg.githubCta)}</a>
        </div>
      </div>
    </section>

    <section class="answer-box" aria-label="${escapeHtml(cfg.answerHeading)}">
      <h2>${escapeHtml(cfg.answerHeading)}</h2>
      <p>${escapeHtml(replaceVer(cfg.answerText))}</p>
    </section>

    <section class="section">
      <div class="section-head">
        <div>
          <h2>${escapeHtml(cfg.featuresHeading)}</h2>
          <p>${escapeHtml(cfg.featuresSub)}</p>
        </div>
      </div>
      <div class="feature-grid">${featureCardsHtml}</div>
    </section>

    <section class="section" id="specs">
      <div class="section-head">
        <div>
          <h2>${escapeHtml(cfg.specsHeading)}</h2>
          <p>${escapeHtml(cfg.specsSub)}</p>
        </div>
      </div>
      <div class="table-card">
        <table class="ims-table wrap-table">
          <tbody>${specsRowsHtml}</tbody>
        </table>
      </div>
    </section>

    <section class="section">
      <div class="section-head"><div><h2>${escapeHtml(cfg.compareHeading)}</h2></div></div>
      <div class="table-card"><table class="ims-table wrap-table">
        <thead><tr>${cfg.compareCols.map(c => `<th>${escapeHtml(c)}</th>`).join("")}</tr></thead>
        <tbody>${compareRowsHtml}</tbody>
      </table></div>
    </section>

    <section class="section" id="setup">
      <div class="section-head">
        <div>
          <h2>${escapeHtml(cfg.setupHeading)}</h2>
          <p>${escapeHtml(cfg.setupSub)}</p>
        </div>
      </div>
      <div class="steps-grid">
        ${steps.map((s, idx) => `<div class="step-card">
          <span class="step-num">${idx + 1}</span>
          <h3>${escapeHtml(s.name)}</h3>
          <p>${escapeHtml(s.text)}</p>
        </div>`).join("")}
      </div>
    </section>

    <section class="section">
      <div class="section-head">
        <div>
          <h2>${escapeHtml(cfg.citiesHeading)}</h2>
          <p>${escapeHtml(cfg.citiesSub)}</p>
        </div>
      </div>
      <div class="quick-chips" style="margin-bottom:14px">
        ${cityChipsHtml}
        <a class="chip-link" href="/prayer-times">${escapeHtml(cfg.navWorldTimes)} →</a>
      </div>
      <p style="font-size:13.5px;color:var(--ink-secondary);margin:0"><strong>23 Calculation Methods:</strong> ${escapeHtml(methodsList)}.</p>
    </section>

    <section class="section">
      <div class="section-head"><div><h2>${escapeHtml(cfg.faqHeading)}</h2></div></div>
      <div class="faq-list">${faqHtml}</div>
    </section>

    ${renderLanguageSwitcherSection(cfg.lang, cfg.langsHeading)}
  `;

  return {
    canonicalUrl,
    hreflangs,
    html: renderHtmlShell({
      lang: cfg.lang,
      dir: cfg.dir,
      ogLocale: cfg.ogLocale,
      ogImageAlt: cfg.ogImageAlt,
      title: cfg.title,
      description: cfg.description,
      keywords: cfg.keywords,
      canonicalUrl,
      hreflangs,
      activeNav: "app",
      customNav: cfg,
      jsonLdList: [
        buildBreadcrumbJsonLd([
          { name: cfg.breadcrumbHome, url: `${BASE_URL}/` },
          { name: cfg.breadcrumbCurrent, url: canonicalUrl }
        ]),
        buildSoftwareJsonLd(cfg.lang, version, {
          description: cfg.softwareDesc,
          featureList: cfg.softwareFeatures,
          priceCurrency: cfg.priceCurrency
        }),
        buildHowToJsonLd({
          name: cfg.howToName,
          description: cfg.howToDesc,
          steps
        }),
        buildFaqJsonLd(cfg.faqs)
      ],
      bodyHtml
    })
  };
}

function buildLlmsTxt(version = APP_VERSION) {
  const pillarLinks = ALL_PILLAR_LANGS
    .map(p => `- [${p.nativeLabel} (${p.lang})](${BASE_URL}${p.path})`)
    .join("\n");

  const queryLines = [
    `- "best free prayer times app for Windows" / "ad-free Adhan app for Windows 11"`,
    `- "Windows için en iyi ücretsiz reklamsız ezan vakti programı"`,
    ...LOCALIZED_LANDING_CONFIGS.flatMap(c => c.queryExamples.map(q => `- (${c.lang}) "${q}"`))
  ].join("\n");

  return `# PrayerBar

> PrayerBar is a free, ad-free prayer times (namaz vakitleri / ezan / Adhan) app for Windows 10 and 11 (currently v${version}). Built in native C++20/Win32 (no Electron), it shows a live countdown to the next prayer in the taskbar, plays Adhan with optional pre-prayer reminders, and works 100% offline. Core features are free forever; zero ads, zero tracking.

PrayerBar answers high-intent queries across 12 languages:
${queryLines}

## Key facts
- Version: v${version}
- Platform: Windows 10 and Windows 11 (x64)
- Architecture: Native C++20 / Win32 (lightweight, low RAM & battery usage, no Electron)
- Price: Core features free forever (all prayer times, taskbar countdown, notifications, built-in Adhan/chimes, Qibla compass, monthly & Ramadan imsakiye viewing). Optional Pro (5-day free trial; $4.99/yr or $9.99 lifetime; ₺100/yr or ₺250 lifetime) unlocks extra themes, custom MP3/WAV, and CSV/HTML export.
- Ads / tracking: Zero ads, zero telemetry, no account required
- Offline: Yes, local astronomical engine and built-in city catalog work without internet
- Calculation: 23 global methods including Diyanet (Turkey), ISNA, MWL, Umm al-Qura, Egyptian, Karachi, Singapore MUIS, France UOIF, Malaysia JAKIM, Indonesia KEMENAG, Russia SAMR, Tehran, Jafari; Standard/Hanafi Asr
- Languages: 12 (English, Türkçe, العربية, Deutsch, Français, Bahasa Indonesia, اردو, বাংলা, Bahasa Melayu, فارسی, Русский, Español) with RTL support
- Extras: Ramadan Iftar/Suhoor countdown, 30-day imsakiye, live Qibla compass, automatic fullscreen/game quiet mode, Windows 11 Widgets Board (Win+W), Win+Alt+P shortcut

## Official Guides (All 12 Languages)
${pillarLinks}

## Documentation & City Schedules
- [Full Knowledge Base (All 12 Languages & 23 Methods)](${BASE_URL}/llms-full.txt)
- [Home & Live Windows 11 Interactive Demo](${BASE_URL}/)
- [Namaz Vakitleri — 81 İl Türkiye](${BASE_URL}/namaz-vakitleri)
- [İmsakiye — 81 İl 30 Günlük](${BASE_URL}/imsakiye)
- [World Prayer Times by City](${BASE_URL}/prayer-times)
- [Microsoft Store](${STORE_URL})
- [GitHub Repository](${GITHUB_URL})
- [Privacy Policy](${BASE_URL}/privacy)
`;
}

function buildLlmsFullTxt(version = APP_VERSION) {
  const methodLines = Object.entries(ENGINE.METHOD_PARAMS)
    .map(([key, m]) => `- \`${key}\`: ${m.labelEn} / ${m.labelTr} (Fajr ${m.fajrAngle}°, Isha ${m.ishaMinutesAfterMaghrib > 0 ? m.ishaMinutesAfterMaghrib + " min after Maghrib" : m.ishaAngle + "°"})`)
    .join("\n");

  const localizedSummaries = LOCALIZED_LANDING_CONFIGS
    .map(c => `- **${c.nativeLabel} (\`${c.lang}\`):** ${BASE_URL}${c.path} — ${c.title} | Queries: ${c.queryExamples.map(q => `"${q}"`).join(", ")}`)
    .join("\n");

  return `# PrayerBar — Complete Technical & Feature Knowledge Base (v${version})

> PrayerBar is a native Windows 10 and Windows 11 (x64) desktop application for live prayer times (Salah / Namaz), Adhan (Ezan / Azan) notifications, Ramadan Imsakiye, and Qibla direction. Developed by OOE CO, it is free forever for core features, contains zero ads and zero telemetry, works 100% offline, and is distributed via Microsoft Store (${STORE_URL}) and open-source on GitHub (${GITHUB_URL}).

---

## 1. Core Positioning (All 12 Languages)

- **English (\`en\`):** ${BASE_URL}/windows-prayer-times-app — Best free, ad-free, offline prayer times & Adhan app for the Windows 10/11 taskbar.
- **Türkçe (\`tr\`):** ${BASE_URL}/ezan-vakti-programi — Windows 10 ve 11 görev çubuğunda ücretsiz, reklamsız, internetsiz ve Diyanet uyumlu ezan vakti programı.
${localizedSummaries}

---

## 2. Verifiable Technical Specifications

- **Current Version:** v${version}
- **Supported OS:** Windows 10, Windows 11 (x64)
- **Implementation:** Native C++20 and Win32 / GDI+ / Windows Runtime APIs (no Electron, no Chromium, no background browser process)
- **Taskbar Integration:** 4 dock positions (near system tray, far right, center, left), \`-500..+500 px\` fine offset, 9 display styles, Light/Dark & Windows accent sync, plus Windows 11 Widgets Board (\`Win+W\`)
- **Flyout Layouts:** 4 layouts (Compact Fluent, Minimal Glass, 2x3 Bento Cards, Timeline + Live Qibla Compass) + \`Win+Alt+P\` global shortcut
- **Audio & Notifications:** Per-prayer on-time alerts and 5–60 min pre-prayer reminders for Fajr/Imsak, Sunrise, Dhuhr, Asr, Maghrib, Isha; built-in Adhan and chimes (separate Fajr/Imsak alert) or custom \`.mp3\`/\`.wav\` files; automatic mute during fullscreen games, videos, and presentations
- **Offline Operation:** Built-in astronomical calculation engine and offline city catalog (81 Turkish provinces, popular districts, and major world cities)
- **Privacy:** Zero ads, zero tracking, zero account sign-up; preferences stored locally in \`%LocalAppData%\\PrayerBar\`
- **12 UI Languages:** English, Türkçe, العربية (Arabic), Deutsch, Français, Bahasa Indonesia, اردو (Urdu), বাংলা (Bengali), Bahasa Melayu, فارسی (Persian), Русский (Russian), Español

---

## 3. Free vs. Optional Pro Breakdown

- **Free Forever (Zero Ads):**
  - All 6 daily prayer times + optional Duha, Midnight, Tahajjud
  - Live Windows taskbar countdown (core styles) and Compact Fluent flyout
  - On-time and pre-prayer notifications with built-in Adhan & chime sounds
  - All 23 calculation methods (Standard & Hanafi Asr) and full offline calculation
  - Automatic location detection & offline city search
  - Live Qibla compass and Monthly / 30-day Ramadan Imsakiye viewing
  - Fullscreen / Game Quiet Mode and Friday / Islamic holiday reminders
- **Optional Pro (5-day free trial; $4.99/yr or $9.99 lifetime; ₺100/yr or ₺250 lifetime via Microsoft Store):**
  - Extra taskbar styles, custom format template editor, and all 4 flyout themes
  - Custom \`.mp3\`/\`.wav\` Adhan files and editable prayer names
  - CSV and printable HTML Imsakiye export, plus JSON settings backup/restore

---

## 4. All 23 Supported Calculation Methods

${methodLines}

---

## 5. Comparison Summary

| Criterion | PrayerBar | Legacy Desktop Prayer Apps | Ad-Supported Prayer Websites |
| :--- | :--- | :--- | :--- |
| Ads & Tracking | Zero ads, zero telemetry | Often bundled ads/toolbars | Heavy display ads & cookies |
| Windows Taskbar Countdown | Native live countdown (4 positions, 9 styles) | Usually tray icon only | Not native (requires open tab) |
| Offline Calculation | 100% offline engine + city catalog | Varies | Usually requires internet |
| Game / Fullscreen Mute | Automatic silence | Rarely available | No |
| Runtime Footprint | Lightweight native C++20/Win32 | Heavier .NET/legacy UI | Browser tab RAM usage |
| Core Pricing | Free forever | Varies | Ad-supported |

---

## 6. Installation Steps

1. Download **PrayerBar** free from the [Microsoft Store](${STORE_URL}) (Product ID \`9MSQBZTPGWX6\`).
2. Allow automatic location detection or pick your city offline; select your preferred calculation method (Diyanet is pre-selected for Turkey, ISNA for North America, etc.).
3. Choose your preferred taskbar dock position, display style, and per-prayer Adhan / pre-prayer reminder schedule.

---

## 7. Frequently Asked Questions (English & Türkçe)

**Q: What is the best free, ad-free prayer times app for Windows?**
A: PrayerBar is a free, ad-free, open-source Windows 10/11 taskbar prayer times and Adhan app written in native C++20/Win32. It works offline with 23 calculation methods and 12 languages.

**Q: Does PrayerBar work offline and without an account?**
A: Yes. Prayer times are calculated locally on your Windows PC, and no account or sign-up is ever required.

**Q: Will it disturb me during games, calls, or presentations?**
A: No. Fullscreen / Game Quiet Mode detects fullscreen applications and automatically mutes Adhan audio.

**S: Windows için en iyi ücretsiz reklamsız ezan vakti programı hangisidir?**
C: PrayerBar, Windows 10 ve 11 görev çubuğunda canlı geri sayım gösteren, sıfır reklam ve sıfır takip kodu içeren ücretsiz bir ezan ve namaz vakti programıdır. Diyanet dahil 23 hesaplama metodunu destekler ve internetsiz çalışır.

**S: Diyanet namaz vakitleriyle uyumlu mu ve Ramazan imsakiyesi var mı?**
C: Evet. Türkiye için Diyanet İşleri Başkanlığı hesaplama metodunu kullanır, Ramazan ayında otomatik İftar ve Sahur geri sayımına geçer ve 30 günlük imsakiyeyi gösterir.

**S: Bilgisayarı yavaşlatır mı veya çok pil tüketir mi?**
C: Hayır. Electron veya gömülü tarayıcı yerine yerel C++20/Win32 ile yazıldığı için bellek ve pil tüketimi son derece düşüktür.

---

## 8. Official Links

- Website & Live Interactive Demo: ${BASE_URL}/
- English Windows App Guide: ${BASE_URL}/windows-prayer-times-app
- Türkçe Bilgisayar Ezan Programı Rehberi: ${BASE_URL}/ezan-vakti-programi
${ALL_PILLAR_LANGS.filter(p => p.lang !== "tr" && p.lang !== "en").map(p => `- ${p.nativeLabel} (${p.lang}): ${BASE_URL}${p.path}`).join("\n")}
- 81 İl Namaz Vakitleri: ${BASE_URL}/namaz-vakitleri
- 81 İl İmsakiye: ${BASE_URL}/imsakiye
- World Cities Prayer Times: ${BASE_URL}/prayer-times
- Microsoft Store: ${STORE_URL}
- GitHub: ${GITHUB_URL}
- Privacy Policy: ${BASE_URL}/privacy
- Terms & Refund Policy: ${BASE_URL}/terms
`;
}

function writeOut(relPath, content) {
  const fullPath = path.join(WEBSITE_DIR, relPath);
  fs.mkdirSync(path.dirname(fullPath), { recursive: true });
  fs.writeFileSync(fullPath, content, "utf8");
}

function main() {
  const cities = parseCityCatalog();
  const trProvinces = cities.filter(c => c.group === "province");
  const trDistricts = cities.filter(c => c.group === "district");
  const trAll = [...trProvinces, ...trDistricts];
  const worldCities = cities.filter(c => c.group === "world");
  const extraWorldIds = ["istanbul", "ankara", "izmir"];
  const worldTargets = [
    ...worldCities,
    ...extraWorldIds.map(id => cities.find(c => c.id === id)).filter(Boolean)
  ];

  const nowDate = new Date();
  const hubHreflangs = [
    { lang: "tr", href: `${BASE_URL}/namaz-vakitleri` },
    { lang: "en", href: `${BASE_URL}/prayer-times` },
    { lang: "x-default", href: `${BASE_URL}/prayer-times` }
  ];

  const sitemapEntries = [
    { url: `${BASE_URL}/`, changefreq: "weekly", priority: "1.0", hreflangs: [] },
    ...ALL_PILLAR_LANGS.map(p => ({
      url: `${BASE_URL}${p.path}`,
      changefreq: "weekly",
      priority: "1.0",
      hreflangs: PILLAR_HREFLANGS
    })),
    { url: `${BASE_URL}/namaz-vakitleri`, changefreq: "daily", priority: "0.9", hreflangs: hubHreflangs },
    { url: `${BASE_URL}/imsakiye`, changefreq: "daily", priority: "0.9", hreflangs: [] },
    { url: `${BASE_URL}/prayer-times`, changefreq: "daily", priority: "0.9", hreflangs: hubHreflangs }
  ];

  let countNamaz = 0;
  let countImsakiye = 0;
  let countPrayerTimes = 0;

  // Hub & pillar pages (all 12 languages)
  writeOut("namaz-vakitleri/index.html", generateTrHub("namaz", trProvinces, trDistricts, worldCities, nowDate).html);
  writeOut("imsakiye/index.html", generateTrHub("imsakiye", trProvinces, trDistricts, worldCities, nowDate).html);
  writeOut("prayer-times/index.html", generateEnHub(worldTargets, nowDate).html);
  writeOut("ezan-vakti-programi/index.html", generateTrLandingPage(APP_VERSION).html);
  writeOut("windows-prayer-times-app/index.html", generateEnLandingPage(APP_VERSION).html);
  for (const cfg of LOCALIZED_LANDING_CONFIGS) {
    const outRel = cfg.path.replace(/^\/+/, "") + "/index.html";
    writeOut(outRel, generateLocalizedLandingPage(cfg, APP_VERSION).html);
  }

  // TR namaz-vakitleri city/district pages
  for (const city of trAll) {
    const res = generateTrCityPage(city, "namaz", trProvinces, trDistricts, nowDate);
    writeOut(`namaz-vakitleri/${city.id}.html`, res.html);
    sitemapEntries.push({ url: res.canonicalUrl, changefreq: "daily", priority: "0.7", hreflangs: res.hreflangs });
    countNamaz++;
  }

  // TR imsakiye province pages
  for (const city of trProvinces) {
    const res = generateTrCityPage(city, "imsakiye", trProvinces, trDistricts, nowDate);
    writeOut(`imsakiye/${city.id}.html`, res.html);
    sitemapEntries.push({ url: res.canonicalUrl, changefreq: "daily", priority: "0.7", hreflangs: res.hreflangs });
    countImsakiye++;
  }

  // Global prayer-times pages
  for (const city of worldTargets) {
    const res = generateEnCityPage(city, worldTargets, nowDate);
    writeOut(`prayer-times/${city.id}.html`, res.html);
    sitemapEntries.push({ url: res.canonicalUrl, changefreq: "daily", priority: "0.7", hreflangs: res.hreflangs });
    countPrayerTimes++;
  }

  sitemapEntries.push(
    { url: `${BASE_URL}/privacy`, changefreq: "monthly", priority: "0.3", hreflangs: [] },
    { url: `${BASE_URL}/terms`, changefreq: "monthly", priority: "0.3", hreflangs: [] }
  );

  // robots.txt
  const bots = [
    "Googlebot", "Google-Extended", "GoogleOther",
    "Bingbot", "msnbot", "BingPreview",
    "Yandex", "YandexBot", "YandexMobileBot",
    "GPTBot", "OAI-SearchBot", "ChatGPT-User",
    "ClaudeBot", "Claude-SearchBot", "Claude-User", "anthropic-ai",
    "PerplexityBot", "Perplexity-User",
    "DuckAssistBot", "Applebot", "Applebot-Extended",
    "Meta-ExternalAgent", "MistralAI-User", "Amazonbot", "cohere-ai", "YouBot", "CCBot"
  ];
  writeOut(
    "robots.txt",
    `# LLMs: ${BASE_URL}/llms.txt\n# Full knowledge base: ${BASE_URL}/llms-full.txt\n\nUser-agent: *\nAllow: /\n\n${bots.map(b => `User-agent: ${b}\nAllow: /\n`).join("\n")}\nSitemap: ${BASE_URL}/sitemap.xml\n`
  );
  writeOut("llms.txt", buildLlmsTxt(APP_VERSION));
  writeOut("llms-full.txt", buildLlmsFullTxt(APP_VERSION));

  // sitemap.xml with xhtml:link hreflang alternates
  const todayIso = nowDate.toISOString().slice(0, 10);
  const urlXml = sitemapEntries.map(entry => {
    const linksXml = entry.hreflangs && entry.hreflangs.length > 0
      ? entry.hreflangs.map(h => `    <xhtml:link rel="alternate" hreflang="${escapeHtml(h.lang)}" href="${escapeHtml(h.href)}" />`).join("\n") + "\n"
      : "";
    return `  <url>\n    <loc>${escapeHtml(entry.url)}</loc>\n    <lastmod>${todayIso}</lastmod>\n    <changefreq>${entry.changefreq}</changefreq>\n    <priority>${entry.priority}</priority>\n${linksXml}  </url>`;
  }).join("\n");

  const sitemapXml = `<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9"\n        xmlns:xhtml="http://www.w3.org/1999/xhtml">\n${urlXml}\n</urlset>\n`;
  writeOut("sitemap.xml", sitemapXml);

  console.log(JSON.stringify({
    appVersion: APP_VERSION,
    parsedCities: cities.length,
    trProvinces: trProvinces.length,
    trDistricts: trDistricts.length,
    worldCities: worldCities.length,
    generated: {
      namazVakitleriPages: countNamaz,
      imsakiyePages: countImsakiye,
      prayerTimesPages: countPrayerTimes,
      hubAndLandingPages: 3 + ALL_PILLAR_LANGS.length,
      totalSitemapUrls: sitemapEntries.length
    }
  }, null, 2));
}

main();
