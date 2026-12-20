# Mac App Store submission: EzanBar (tr) / AzanBar (all other languages)

Bundle ID `com.ooemir.prayerbar` · Category Lifestyle · Price: Free with in-app purchases

## In-app purchases (create all four and attach them to the first version)

| Product ID | Type | US price | Display name (tr / en) |
|---|---|---|---|
| `com.ooemir.prayerbar.pro` | Non-consumable | $3.99 | Pro / Pro |
| `com.ooemir.prayerbar.tip.small` | Consumable | $0.99 | Küçük destek / Small tip |
| `com.ooemir.prayerbar.tip.medium` | Consumable | $4.99 | Orta destek / Medium tip |
| `com.ooemir.prayerbar.tip.large` | Consumable | $9.99 | Büyük destek / Large tip |

Each needs a review screenshot of the in-app Pro page.

## Türkçe

- Ad (30): `EzanBar: Ezan & Namaz Vakti`
- Alt başlık (30): `Reklamsız, menü çubuğunda`
- Anahtar kelimeler (100): `imsakiye,iftar,sahur,ramazan,kıble,imsak,öğle,ikindi,akşam,yatsı,hicri,kandil,bayram,cuma,salat`

Açıklama:

> Reklamsız. Bir sonraki namaz vaktine kalan süre Mac'inizin menü çubuğunda.
>
> • Vakitler, geri sayım, ezan ve hatırlatma bildirimleri
> • Aylık ve Ramazan imsakiyesi, dini günler
> • Kıble açısı, kerahat vakitleri, hicri tarih
> • Konuma göre otomatik şehir veya elle seçim; hesaplama internet olmadan da çalışır
>
> Pro (tek seferlik satın alma, abonelik yok): kendi ses dosyanız, ek menü çubuğu modları, imsakiyeyi CSV ve HTML olarak dışa aktarma.

## English

- Name (30): `AzanBar: Prayer Times`
- Subtitle (30): `Ad-free, in your menu bar`
- Keywords (100): `adhan,salah,salat,namaz,qibla,ramadan,iftar,suhoor,imsakiyah,hijri,muslim,islam,fajr,maghrib`

Description:

> Ad-free. The time left to the next prayer, right in your Mac's menu bar.
>
> • Prayer times, countdown, adhan and reminder notifications
> • Monthly and Ramadan timetables, Islamic holy days
> • Qibla angle, karahah times, Hijri date
> • Automatic location or pick a city; times are calculated even offline
>
> Pro (one-time purchase, no subscription): your own sound file, extra menu bar styles, CSV and HTML export.

## Other store languages (name / subtitle)

Persian is in the app but App Store Connect has no Persian listing. Descriptions and keywords for every listed language are in `texts.py` (entered into version 1.0 on 2026-12-20).

- Arabic: `AzanBar: أوقات الصلاة` / `بلا إعلانات، في شريط القوائم`
- Bangla: `AzanBar: নামাজের সময়` / `বিজ্ঞাপনহীন, মেনু বারে`
- German: `AzanBar: Gebetszeiten` / `Werbefrei, in der Menüleiste`
- French: `AzanBar: Heures de Prière` / `Sans pub, barre des menus`
- Indonesian: `AzanBar: Jadwal Sholat` / `Tanpa iklan, di bilah menu`
- Urdu: `AzanBar: اوقات نماز` / `اشتہارات سے پاک، مینو بار میں`
- Malay: `AzanBar: Waktu Solat` / `Tanpa iklan, di bar menu`
- Russian: `AzanBar: Время намаза` / `Без рекламы, в строке меню`
- Spanish (Spain): `AzanBar: Horas de Oración` / `Sin anuncios, en tu barra`

## URLs

- Privacy: https://prayerbar.ooemir.com/privacy
- Support: https://prayerbar.ooemir.com/feedback

## App Privacy answers

No tracking. The developer collects no data. (City coordinates go to api.aladhan.com for the monthly timetable and to Apple for the city name; check Apple's current definition of "collect" when answering.)

## Notes for App Review

> This is a menu bar app: after launch there is no Dock icon or window. Look for the countdown at the top right of the screen and click it.
> No account is needed. Location is optional: decline it and search for a city under Settings.
> Start at login is added only if you answer Yes on first launch or turn it on in Settings.
> In-app purchases: Settings > "AzanBar Pro and support". Tips unlock nothing.

## Before uploading

- [ ] Paid Apps agreement, bank and tax details in App Store Connect
- [ ] App record and the four purchases above
- [ ] Mac App Store provisioning profile and "Mac Installer Distribution" certificate
- [ ] Screenshots (2880×1800), a sharp 1024×1024 icon
- [ ] Sandbox test of purchases, restore, location, notifications, sounds and export

## Screenshots and package

- Screenshots: run the app with `--snapshot <dir> 1` (Turkish) or `2` (English) from an unsandboxed copy, then `swift macos/appstore/screenshots.swift <dir> <en|tr> <out>`. en-US and tr are uploaded; other languages show the en-US set.
- Package: `macos/package-store.sh <profile.provisionprofile> "<Mac installer identity>"` (universal). Needs a Mac App Store profile for com.ooemir.prayerbar and a Mac Installer Distribution certificate; neither exists yet.
- Icon: `swift macos/appstore/icon.swift macos/AppIcon.png`.
