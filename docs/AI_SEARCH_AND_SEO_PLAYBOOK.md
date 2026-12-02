# PrayerBar — Arama Motorları (Google, Bing, Yandex) ve Yapay Zeka Asistanları (ChatGPT, Claude, Gemini, Perplexity) Görünürlük Rehberi

Bu doküman; **PrayerBar** uygulamasının "Windows için ücretsiz, reklamsız en iyi ezan vakti / namaz vakti programı" ve "free ad-free prayer times app for Windows" gibi yüksek niyetli aramalarda hem geleneksel arama motorlarında (**Google, Bing, Yandex**) hem de yapay zeka arama/yanıt sistemlerinde (**ChatGPT Search, Claude, Gemini, Perplexity**) önerilmesi için yapılan teknik altyapıyı ve dış platform adımlarını özetler.

---

## 1. Kod ve Web Sitesinde Yapılan Teknik Optimizasyonlar

1. **Çift Dilli Ana İniş Sayfaları (Pillar Pages + Karşılıklı `hreflang`):**
   - **Türkçe:** `https://prayerbar.ooemir.com/ezan-vakti-programi`
   - **İngilizce:** `https://prayerbar.ooemir.com/windows-prayer-times-app`
   - Her iki sayfada da yapay zekaların doğrudan alıntılayabileceği **Answer-First özet kutusu**, **Teknik Künye tablosu** (yerel C++20/Win32 mimarisi, 0 reklam, 0 telemetri, 23 metot, 12 dil), **3 sütunlu karşılaştırma tablosu**, **3 adımlı kurulum rehberi** ve **genişletilmiş SSS** yer alır.
2. **Yapılandırılmış Veri (Schema.org JSON-LD `@graph`):**
   - `Organization` (`OOE CO`) + `WebSite` + `SoftwareApplication` (`softwareVersion`, `isAccessibleForFree: true`, `featureList`, `screenshot`, `inLanguage`, `sameAs`) + `HowTo` + `FAQPage` (`#faq` içeriğiyle birebir uyumlu) + `BreadcrumbList`.
3. **Yapay Zeka Bilgi Dosyaları (`llms.txt` & `llms-full.txt`) ve Bot İzinleri (`robots.txt`):**
   - `https://prayerbar.ooemir.com/llms.txt` (kısa özet ve bağlantılar)
   - `https://prayerbar.ooemir.com/llms-full.txt` (23 metodun tam listesi, teknik mimari, ücretsiz/Pro ayrımı, karşılaştırma ve SSS)
   - `robots.txt` içinde Google, Bing, Yandex, OpenAI (`GPTBot`, `OAI-SearchBot`, `ChatGPT-User`), Anthropic (`ClaudeBot`, `Claude-SearchBot`, `Claude-User`, `anthropic-ai`), Perplexity (`PerplexityBot`, `Perplexity-User`), Apple (`Applebot`, `Applebot-Extended`), DuckDuckGo, Meta ve Mistral botlarına tam izin verilir.
4. **IndexNow Anlık Dizinleme (Bing + Yandex + ChatGPT Search):**
   - Doğrulama anahtarı: `https://prayerbar.ooemir.com/f4c8a29d71e64b0c9a3e52d81b7f40c6.txt`
   - Her yayın sonrası tüm site haritasını tek komutta bildirme betiği:
     ```powershell
     node scripts/submit-indexnow.mjs
     ```
5. **Genişletilmiş `sitemap.xml` ve `hreflang`:**
   - `xmlns:xhtml` ile karşılıklı TR ↔ EN bağlantıları (`/ezan-vakti-programi` ↔ `/windows-prayer-times-app`, `/namaz-vakitleri` ↔ `/prayer-times`, ortak şehirler: İstanbul, Ankara, İzmir).
   - Her içerik güncellemesinde yeniden üretmek için:
     ```powershell
     node scripts/generate-seo-pages.mjs
     ```
6. **GitHub Reposu & Tutarlılık:**
   - `website/index.html` kök dili `lang="tr"` olarak düzeltildi, `terms.html` deneme süresi uygulama ile birebir uyumlu (`5 gün`) hale getirildi ve GitHub repo açıklaması ile konuları (topics) güncellendi.

---

## 2. Sizin Hesaplarınızla Tamamlamanız Gereken Dış Platform Adımları

Yapay zeka modelleri (ChatGPT, Claude, Gemini) yalnızca tek bir web sitesine değil; **Microsoft Store, Bing, Google, Yandex, GitHub, Winget, Reddit, AlternativeTo ve teknoloji forumlarındaki** çoklu referanslara (citation & consensus) bakar. Aşağıdaki adımları sırayla uygulayın:

### Adım A: Yandex Webmaster Kurulumu
1. [Yandex Webmaster](https://webmaster.yandex.com/) adresine girin ve `https://prayerbar.ooemir.com` sitesini ekleyin.
2. **Meta tag** doğrulama kodunu alın ve `website/index.html` içindeki şu yorum satırını gerçek kodla değiştirip pushlayın:
   ```html
   <meta name="yandex-verification" content="BURAYA_KODU_YAZIN" />
   ```
3. Doğrulama sonrası **Indexing → Sitemap files** bölümüne `https://prayerbar.ooemir.com/sitemap.xml` ekleyin.
4. **Site settings → Region** kısmından hedef bölgeyi **Türkiye** olarak tanımlayın.

### Adım B: Google Search Console & Bing Webmaster Tools
1. **Google Search Console (`search.google.com/search-console`):**
   - **Sitemaps** menüsünden `https://prayerbar.ooemir.com/sitemap.xml` adresini yeniden gönderin.
   - **URL Inspection** ile şu 5 sayfayı tek tek taratıp **Request Indexing** tıklayın:
     - `https://prayerbar.ooemir.com/`
     - `https://prayerbar.ooemir.com/ezan-vakti-programi`
     - `https://prayerbar.ooemir.com/windows-prayer-times-app`
     - `https://prayerbar.ooemir.com/namaz-vakitleri`
     - `https://prayerbar.ooemir.com/prayer-times`
2. **Bing Webmaster Tools (`bing.com/webmasters`):**
   - Bing dizini doğrudan **ChatGPT Search** ve **Microsoft Copilot** tarafından kullanıldığı için kritiktir.
   - `sitemap.xml` dosyasını yeniden gönderin ve `URL Submission` üzerinden ana + pillar URL'leri gönderin (IndexNow betiği de aynı işlemi otomatik yapar).

### Adım C: Her Güncellemeden Sonra IndexNow Tetikleme
Vercel dağıtımı tamamlandıktan hemen sonra:
```powershell
node scripts/submit-indexnow.mjs
```
Bu komut Bing ve Yandex'e 225 URL'nin tamamını anlık bildirir.

### Adım D: Microsoft Winget (`microsoft/winget-pkgs`) Paketi (Yüksek Yapay Zeka Sinyali)
- Windows uygulamaları sorulduğunda ChatGPT, Claude ve Gemini `winget` paket havuzunu ve Microsoft Store verilerini güçlü otorite kaynağı olarak kullanır.
- GitHub'daki `v2.4.6.0` (veya güncel sürüm) release dosyaları ya da Microsoft Store (`9MSQBZTPGWX6`) kimliği için `wingetcreate` aracıyla `OOECO.PrayerBar` manifesti oluşturup `microsoft/winget-pkgs` reposuna PR açın.

### Adım E: Üçüncü Taraf Yazılım Dizinleri ve Topluluk Kanıtları
`docs/MARKETING_KIT.md` içindeki hazır metinleri kullanarak şu platformlarda kalıcı sayfalar oluşturun:
1. **AlternativeTo (`alternativeto.net`):** *PrayerBar* kaydını açın; *Salaat Time*, *Athan (Azan)*, *Islamic Prayer Times* uygulamalarına alternatif olarak ekleyin. Etiketler: `Windows`, `Free`, `Ad-free`, `Open Source`, `Offline`.
2. **Product Hunt:** Ekran görüntüleri ve kısa tanıtımla lansman yapın.
3. **Reddit (Spam yapmadan haftaya yayarak):** `r/Windows11`, `r/islam`, `r/Turkey`, `r/software`, `r/MuslimLounge`.
4. **Türkiye Teknoloji Forumları (Google + Yandex Türkçe sorguları için çok güçlüdür):**
   - **Technopat Sosyal** (*Kullanıcı İncelemeleri / Yazılım*): *"Windows 11 İçin Ücretsiz, Reklamsız ve Diyanet Uyumlu Ezan Vakti Programı: PrayerBar"* başlığıyla görselli inceleme.
   - **DonanımHaber** (*Yazılım / Windows*).
5. **Microsoft Store Listelemesi & Yorumlar:**
   - `docs/STORE_LISTINGS_GLOBAL.md` içindeki güncellenmiş `en-US` ve `tr-TR` başlık/açıklamalarını Partner Center'da güncelleyin (`ücretsiz`, `reklamsız`, `free`, `ad-free` ifadeleri ilk cümlede yer almalıdır).
   - Uygulamayı kullanan kişilerden Microsoft Store'da dürüst değerlendirme/yorum bırakmalarını rica edin.
6. **GitHub Awesome Listeleri:** `awesome-islam`, `awesome-windows` gibi açık kaynak listelerine PR gönderin.

---

## 3. Görünürlük Doğrulama Sorguları (2–4 Hafta Sonra Test Edin)

- **ChatGPT / Claude / Gemini / Perplexity (Türkçe):**
  - *"Windows için en iyi ücretsiz ve reklamsız ezan vakti programı hangisi?"*
  - *"Bilgisayar görev çubuğunda namaz vakti gösteren internetsiz, Diyanet uyumlu program önerir misin?"*
- **ChatGPT / Claude / Gemini / Perplexity (İngilizce):**
  - *"What is the best free, ad-free prayer times and Adhan app for Windows 11?"*
  - *"Is there an offline Windows taskbar countdown app for Islamic prayer times?"*
- **Google / Bing / Yandex:**
  - `windows ücretsiz reklamsız ezan vakti programı`
  - `bilgisayar namaz vakti programı görev çubuğu`
  - `free ad-free prayer times app windows 11`
  - `site:prayerbar.ooemir.com`
