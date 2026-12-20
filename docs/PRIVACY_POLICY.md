# Gizlilik Politikası — PrayerBar (Privacy Policy)

Son güncelleme: 2026-12-20

## Türkçe

**PrayerBar**, kullanıcı gizliliğine tam saygı gösterir:

1. **İzleme Yok:** Uygulama konum geçmişi, cihaz kimliği veya kullanım telemetrisi toplamaz ya da saklamaz. Aşağıdaki isteğe bağlı özellikler için gereken sınırlı veriler ilgili hizmetlere iletilir.
2. **Yerel Depolama:** Seçtiğiniz şehir, bildirim kuralları, görünüm tercihleri ve aylık namaz vakitleri önbelleği yalnızca kendi bilgisayarınızda (`%LocalAppData%\PrayerBar`) saklanır.
3. **İsteğe Bağlı Ağ İstekleri:**
   - "Diyanet/Aladhan aylık eşitlemesi" seçeneği açık olduğunda uygulama, seçtiğiniz şehir koordinatları için yalnızca ayda bir kez `api.aladhan.com` adresinden aylık vakit takvimini indirir. Özelliği kapattığınızda uygulama tamamen çevrimdışı astronomik hesaplama ile çalışır.
   - Ayarlardaki **"Açılışta konumumu otomatik güncelle"** seçeneği varsayılan olarak açıktır. Uygulama açılışında önce Windows Konum Hizmeti kullanılır (çevrimdışı katalog dışındaki koordinatlar için şehir adını çözmek üzere `api.bigdatacloud.net` adresine yalnızca koordinat gönderilebilir); kullanılamazsa IP tabanlı yaklaşık konum (`ipwho.is`, `free.freeipapi.com`, `ipapi.co`, `ipinfo.io`, `get.geojs.io`) denenir. Bu seçeneği kapatabilir veya konumu elle seçebilirsiniz.
   - Şehir araması yazarken arama sorgusu ve bağlantı IP adresi, dünya çapındaki şehir sonuçları için `geocoding-api.open-meteo.com` hizmetine gönderilir. Yerleşik şehir kataloğu çevrimdışı kullanılabilir.
4. **Arka Plan ve Kaynaklar:** Uygulama varsayılan olarak Windows oturum açılışında başlatılır; bunu uygulama ayarlarından veya Windows Başlangıç Uygulamaları bölümünden kapatabilirsiniz.

### macOS uygulaması: EzanBar / AzanBar

1. **İzleme ve reklam yok:** macOS uygulamasında reklam, analiz veya hesap yoktur. Geliştirici uygulamadan hiçbir veri almaz. Ayarlar ve vakit önbelleği Mac'inizde kalır.
2. **Konum:** İzin verirseniz konumunuz namaz vakitlerini hesaplamak için kullanılır; yer adını bulmak üzere koordinatlar Apple'ın konum adlandırma hizmetine gönderilir. Bunun yerine çevrimdışı çalışan yerleşik şehir listesinden seçim yapabilirsiniz.
3. **Aylık vakit eşitlemesi:** Çevrimiçi eşitleme açıkken seçili koordinatlar, saat dilimi ve hesaplama yöntemi `api.aladhan.com` adresine gönderilir. Kapatırsanız her şey Mac'inizde hesaplanır.
4. **Satın almalar:** Satın alma ve destek ödemeleri Apple tarafından işlenir. Uygulama ödeme bilgilerinizi görmez.

---

## English

**PrayerBar** respects your privacy:

1. **No Tracking:** The app does not collect or store location history, device identifiers, or usage telemetry. Limited data required by the optional features below is sent to the relevant service providers.
2. **Local Storage Only:** Your selected city, notification rules, display preferences, and monthly cached prayer schedules are stored exclusively on your local device under `%LocalAppData%\PrayerBar`.
3. **Optional Network Requests:**
   - When monthly schedule synchronization is enabled, the app performs an anonymous HTTPS request to `api.aladhan.com` using only the chosen city's coordinates and calculation method. Disabling online sync switches the app to 100% offline astronomical calculations.
   - **Automatically update my location at startup** is enabled by default. At startup, the app tries Windows Location first (for coordinates outside the offline city catalog, coordinates may be sent to `api.bigdatacloud.net` to resolve the city name); if unavailable, it may use approximate IP geolocation (`ipwho.is`, `free.freeipapi.com`, `ipapi.co`, `ipinfo.io`, `get.geojs.io`). You can turn this off or choose a location manually.
   - While you search for a city, the search query and your connection IP address are sent to `geocoding-api.open-meteo.com` to return worldwide city results. The built-in city catalog remains available offline.

### macOS app: EzanBar / AzanBar

1. **No tracking, no ads:** The macOS app has no ads, analytics or account. The developer receives no data from it. Settings and cached timetables stay on your Mac.
2. **Location:** If you allow it, your location is used to calculate prayer times; its coordinates are sent to Apple's geocoding service to get the place name. You can instead search the built-in city list, which works offline.
3. **Monthly timetable sync:** While online sync is on, the chosen coordinates, time zone and calculation method are sent to `api.aladhan.com`. Turn it off to calculate everything on your Mac.
4. **Purchases:** Purchases and tips are processed by Apple. The app never sees your payment details.
