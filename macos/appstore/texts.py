# Mac App Store version texts. Run `python3 texts.py` to check Apple's limits.
# locale: (intro, four features, Pro line, keywords)
TEXTS = {
"en-US": ("Ad-free. The time left to the next prayer, right in your Mac's menu bar.",
 ["Prayer times, countdown, adhan and reminder notifications","Monthly and Ramadan timetables, Islamic holy days","Qibla angle, karahah times, Hijri date","Automatic location or pick a city; times are calculated even offline"],
 "Pro (one-time purchase, no subscription): your own sound file, extra menu bar styles, CSV and HTML export.",
 "adhan,salah,salat,namaz,qibla,ramadan,iftar,suhoor,imsakiyah,hijri,muslim,islam,fajr,maghrib"),
"tr": ("Reklamsız. Bir sonraki namaz vaktine kalan süre Mac'inizin menü çubuğunda.",
 ["Vakitler, geri sayım, ezan ve hatırlatma bildirimleri","Aylık ve Ramazan imsakiyesi, dini günler","Kıble açısı, kerahat vakitleri, hicri tarih","Otomatik konum veya elle şehir seçimi; hesaplama internet olmadan da çalışır"],
 "Pro (tek seferlik satın alma, abonelik yok): kendi ses dosyanız, ek menü çubuğu modları, CSV ve HTML dışa aktarma.",
 "imsakiye,iftar,sahur,ramazan,kıble,imsak,öğle,ikindi,akşam,yatsı,hicri,kandil,bayram,cuma,salat"),
"ar-SA": ("بلا إعلانات. الوقت المتبقي للصلاة القادمة في شريط قوائم Mac.",
 ["أوقات الصلاة والعد التنازلي وتنبيهات الأذان والتذكير","إمساكية شهرية ورمضانية والمناسبات الإسلامية","زاوية القبلة وأوقات الكراهة والتاريخ الهجري","تحديد الموقع تلقائياً أو اختيار المدينة، والحساب يعمل دون إنترنت"],
 "Pro (شراء لمرة واحدة دون اشتراك): ملف صوتك الخاص، أنماط إضافية لشريط القوائم، التصدير إلى CSV وHTML.",
 "أذان,صلاة,قبلة,رمضان,إمساكية,إفطار,سحور,فجر,مغرب,هجري,مسلم,إسلام,مواقيت"),
"bn-BD": ("বিজ্ঞাপনহীন। পরবর্তী নামাজের বাকি সময় আপনার Mac-এর মেনু বারে।",
 ["নামাজের সময়, কাউন্টডাউন, আজান ও রিমাইন্ডার","মাসিক ও রমজানের সময়সূচি, ইসলামি বিশেষ দিন","কিবলার কোণ, মাকরুহ সময়, হিজরি তারিখ","স্বয়ংক্রিয় অবস্থান বা শহর বাছাই; ইন্টারনেট ছাড়াও হিসাব চলে"],
 "Pro (একবারের কেনাকাটা, সাবস্ক্রিপশন নেই): নিজের শব্দ ফাইল, অতিরিক্ত মেনু বার শৈলী, CSV ও HTML রপ্তানি।",
 "আজান,নামাজ,সালাত,কিবলা,রমজান,ইফতার,সেহরি,ফজর,মাগরিব,হিজরি,মুসলিম,ইসলাম"),
"de-DE": ("Werbefrei. Die Zeit bis zum nächsten Gebet direkt in der Menüleiste deines Mac.",
 ["Gebetszeiten, Countdown, Adhan und Erinnerungen","Monats- und Ramadan-Zeitplan, islamische Feiertage","Qibla-Winkel, Karaha-Zeiten, Hidschri-Datum","Automatischer Standort oder Stadtwahl; die Berechnung geht auch offline"],
 "Pro (Einmalkauf, kein Abo): eigene Tondatei, zusätzliche Menüleisten-Stile, Export als CSV und HTML.",
 "adhan,ezan,salah,qibla,ramadan,iftar,sahur,fajr,maghrib,hidschri,muslim,islam,moschee"),
"fr-FR": ("Sans publicité. Le temps restant avant la prochaine prière, dans la barre des menus de votre Mac.",
 ["Heures de prière, compte à rebours, adhan et rappels","Calendriers mensuel et du Ramadan, fêtes islamiques","Angle de la qibla, moments déconseillés, date hégirienne","Position automatique ou choix de la ville ; le calcul fonctionne hors ligne"],
 "Pro (achat unique, sans abonnement) : votre propre son, styles supplémentaires, export CSV et HTML.",
 "adhan,azan,salat,qibla,ramadan,iftar,sohour,fajr,maghrib,hégire,musulman,islam,mosquée"),
"id": ("Tanpa iklan. Sisa waktu menuju sholat berikutnya ada di bilah menu Mac Anda.",
 ["Jadwal sholat, hitung mundur, adzan dan pengingat","Jadwal bulanan dan imsakiyah Ramadan, hari besar Islam","Arah kiblat, waktu makruh, tanggal Hijriah","Lokasi otomatis atau pilih kota; perhitungan tetap jalan tanpa internet"],
 "Pro (sekali beli, tanpa langganan): file suara sendiri, gaya bilah menu tambahan, ekspor CSV dan HTML.",
 "adzan,salat,kiblat,ramadan,imsakiyah,imsak,buka puasa,sahur,subuh,maghrib,hijriah,muslim,islam"),
"ms": ("Tanpa iklan. Baki masa ke solat seterusnya terus di bar menu Mac anda.",
 ["Waktu solat, kiraan detik, azan dan peringatan","Jadual bulanan dan Ramadan, hari kebesaran Islam","Sudut kiblat, waktu makruh, tarikh Hijrah","Lokasi automatik atau pilih bandar; pengiraan berfungsi tanpa internet"],
 "Pro (beli sekali, tiada langganan): fail bunyi sendiri, gaya bar menu tambahan, eksport CSV dan HTML.",
 "azan,salat,kiblat,ramadan,imsak,berbuka,sahur,subuh,maghrib,hijrah,muslim,islam,takwim"),
"ru": ("Без рекламы. Время до следующего намаза прямо в строке меню вашего Mac.",
 ["Время намаза, обратный отсчёт, азан и напоминания","Расписание на месяц и на Рамадан, исламские даты","Угол киблы, нежелательное время, дата по хиджре","Автоматическое местоположение или выбор города; расчёт работает без интернета"],
 "Pro (разовая покупка, без подписки): свой звуковой файл, дополнительные стили меню, экспорт в CSV и HTML.",
 "азан,намаз,кибла,рамадан,ифтар,сухур,фаджр,магриб,хиджра,мусульманин,ислам"),
"es-ES": ("Sin anuncios. El tiempo que falta para la próxima oración, en la barra de menús de tu Mac.",
 ["Horas de oración, cuenta atrás, adhan y recordatorios","Calendario mensual y de Ramadán, fechas islámicas","Ángulo de la alquibla, horas desaconsejadas, fecha de la Hégira","Ubicación automática o elige ciudad; el cálculo funciona sin conexión"],
 "Pro (compra única, sin suscripción): tu propio sonido, estilos adicionales y exportación a CSV y HTML.",
 "adhan,azan,salat,qibla,ramadán,iftar,suhur,fajr,magrib,hégira,musulmán,islam,mezquita"),
"ur-PK": ("اشتہارات سے پاک۔ اگلی نماز میں باقی وقت آپ کے Mac کے مینو بار میں۔",
 ["نماز کے اوقات، الٹی گنتی، اذان اور یاد دہانیاں","ماہانہ اور رمضان کا نظام الاوقات، اسلامی ایام","قبلہ کا زاویہ، مکروہ اوقات، ہجری تاریخ","خودکار مقام یا شہر کا انتخاب؛ انٹرنیٹ کے بغیر بھی حساب ہوتا ہے"],
 "Pro (ایک بار کی خریداری، کوئی سبسکرپشن نہیں): اپنی آواز کی فائل، مینو بار کے مزید انداز، CSV اور HTML برآمد۔",
 "اذان,نماز,صلاۃ,قبلہ,رمضان,افطار,سحری,فجر,مغرب,ہجری,مسلمان,اسلام"),
}

def description(code):
    intro, features, pro, _ = TEXTS[code]
    return intro + "\n\n" + "\n".join("• " + f for f in features) + "\n\n" + pro

for code, t in TEXTS.items():
    assert len(t[3]) <= 100, (code, len(t[3]))
    assert len(description(code)) <= 4000, code

if __name__ == "__main__":
    import json
    print(json.dumps({c: [description(c), t[3]] for c, t in TEXTS.items()}, ensure_ascii=False))
