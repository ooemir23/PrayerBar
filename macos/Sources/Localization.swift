import Foundation
import SwiftUI

/// Numbered like AppLanguage in src/core/models.h.
let languageCodes = ["tr", "en", "ar", "de", "fr", "id", "ur", "bn", "ms", "fa", "ru", "es"]
let languageNames = ["Türkçe", "English", "العربية", "Deutsch", "Français", "Bahasa Indonesia",
                     "اردو", "বাংলা", "Bahasa Melayu", "فارسی", "Русский", "Español"]

/// The language in use, 1...12. The source texts are Turkish.
var currentLanguage = 1

/// 0 follows the Mac's language list, with English when none of it is supported.
func resolveLanguage(_ choice: Int, preferred: [String] = Locale.preferredLanguages) -> Int {
    if (1...12).contains(choice) { return choice }
    for tag in preferred {
        if let i = languageCodes.firstIndex(of: String(tag.prefix { $0 != "-" })) { return i + 1 }
    }
    return 2
}

var isRightToLeft: Bool { [3, 7, 10].contains(currentLanguage) }
var layoutDirection: LayoutDirection { isRightToLeft ? .rightToLeft : .leftToRight }

/// For month and weekday names. Digits stay Western, as in the rest of the app.
var appLocale: Locale { Locale(identifier: languageCodes[currentLanguage - 1] + "@numbers=latn") }

/// The Mac app's public name: EzanBar in Turkish, AzanBar everywhere else.
var appName: String { currentLanguage == 1 ? "EzanBar" : "AzanBar" }

/// Translation keys still say "PrayerBar"; the Mac name is put in here.
func L(_ turkish: String) -> String {
    translated(turkish).replacingOccurrences(of: "PrayerBar", with: appName)
}

private func translated(_ turkish: String) -> String {
    if currentLanguage == 1 { return turkish }
    if let text = PBCore.windowsText(turkish, language: currentLanguage) {
        // Windows labels often end in a colon; Mac ones do not.
        return text.trimmingCharacters(in: CharacterSet(charactersIn: " :："))
    }
    return macTexts[turkish]?[currentLanguage - 2] ?? turkish
}

/// Method names exist only in Turkish in the shared code; other languages get the English ones.
func methodName(_ value: Int, _ turkish: String) -> String {
    currentLanguage == 1 ? turkish : englishMethods[value] ?? turkish
}

private let englishMethods: [Int: String] = [
    0: "Jafari (Qum)", 1: "Karachi", 2: "ISNA (North America)", 3: "Muslim World League", 4: "Umm al-Qura (Makkah)",
    5: "Egyptian General Authority", 7: "Tehran University", 8: "Gulf Region", 9: "Kuwait", 10: "Qatar",
    11: "Singapore (MUIS)", 12: "France (UOIF)", 13: "Diyanet (Türkiye)", 14: "Russia",
    15: "Moonsighting Committee", 16: "Dubai", 17: "Malaysia (JAKIM)", 18: "Tunisia", 19: "Algeria",
    20: "Indonesia (KEMENAG)", 21: "Morocco", 22: "Lisbon (Portugal)", 23: "Jordan",
]

/// Texts the Windows app does not have, in the order of languageCodes without Turkish.
let macTexts: [String: [String]] = [
    "PrayerBar, Mac açılınca otomatik başlasın mı?": ["Start PrayerBar automatically when your Mac starts?", "هل يبدأ PrayerBar تلقائياً عند تشغيل الـ Mac؟", "PrayerBar beim Start des Mac automatisch öffnen?", "Lancer PrayerBar au démarrage du Mac ?", "Jalankan PrayerBar otomatis saat Mac menyala?", "کیا Mac شروع ہونے پر PrayerBar خود چلے؟", "Mac চালু হলে PrayerBar নিজে থেকে চালু হবে?", "Mulakan PrayerBar secara automatik apabila Mac dihidupkan?", "PrayerBar با روشن شدن Mac خودکار اجرا شود؟", "Запускать PrayerBar при включении Mac?", "¿Abrir PrayerBar automáticamente al iniciar el Mac?"],
    "Bunu daha sonra ayarlardan değiştirebilirsiniz.": ["You can change this later in Settings.", "يمكنك تغيير ذلك لاحقاً من الإعدادات.", "Sie können dies später in den Einstellungen ändern.", "Vous pourrez changer cela dans les réglages.", "Anda dapat mengubahnya nanti di pengaturan.", "آپ اسے بعد میں ترتیبات میں بدل سکتے ہیں۔", "পরে সেটিংস থেকে এটি বদলাতে পারবেন।", "Anda boleh menukarnya kemudian dalam tetapan.", "بعداً می‌توانید از تنظیمات تغییرش دهید.", "Это можно изменить позже в настройках.", "Puede cambiarlo más tarde en Ajustes."],
    "Evet": ["Yes", "نعم", "Ja", "Oui", "Ya", "ہاں", "হ্যাঁ", "Ya", "بله", "Да", "Sí"],
    "Hayır": ["No", "لا", "Nein", "Non", "Tidak", "نہیں", "না", "Tidak", "خیر", "Нет", "No"],
    "Menü çubuğu görünümü": ["Menu bar appearance", "مظهر شريط القوائم", "Darstellung in der Menüleiste", "Apparence de la barre des menus", "Tampilan bilah menu", "مینو بار کی شکل", "মেনু বারের চেহারা", "Rupa bar menu", "ظاهر نوار منو", "Вид в строке меню", "Aspecto en la barra de menús"],
    "Menü çubuğunda logoyu göster": ["Show logo in menu bar", "إظهار الشعار في شريط القوائم", "Logo in der Menüleiste zeigen", "Afficher le logo", "Tampilkan logo di bilah menu", "مینو بار میں لوگو دکھائیں", "মেনু বারে লোগো দেখান", "Tunjuk logo di bar menu", "نمایش نشان در نوار منو", "Показывать значок в строке меню", "Mostrar logotipo en la barra"],
    "Gösterim modu": ["Display style", "نمط العرض", "Anzeigestil", "Style d'affichage", "Gaya tampilan", "دکھانے کا انداز", "প্রদর্শন শৈলী", "Gaya paparan", "شیوهٔ نمایش", "Стиль отображения", "Estilo"],
    "Sade (tek satır)": ["Plain (one line)", "بسيط (سطر واحد)", "Schlicht (eine Zeile)", "Simple (une ligne)", "Sederhana (satu baris)", "سادہ (ایک سطر)", "সাধারণ (এক লাইন)", "Ringkas (satu baris)", "ساده (یک خط)", "Простой (одна строка)", "Sencillo (una línea)"],
    "Tam ekran uygulama açıkken sessiz kal": ["Stay silent while an app is full screen", "الصمت عندما يكون تطبيق بملء الشاشة", "Stumm, wenn eine App im Vollbild ist", "Silence quand une app est en plein écran", "Senyap saat aplikasi layar penuh", "فل اسکرین ایپ کے دوران خاموش", "পূর্ণ পর্দার অ্যাপ চললে নীরব", "Senyap semasa aplikasi skrin penuh", "بی‌صدا هنگام برنامهٔ تمام‌صفحه", "Без звука, пока приложение на весь экран", "Silencio con una app a pantalla completa"],
    "Sustur:": ["Mute:", "كتم:", "Stumm:", "Muet :", "Senyapkan:", "خاموش:", "নীরব:", "Senyapkan:", "بی‌صدا:", "Без звука:", "Silenciar:"],
    "1 saat": ["1 hour", "ساعة", "1 Stunde", "1 heure", "1 jam", "1 گھنٹہ", "১ ঘণ্টা", "1 jam", "۱ ساعت", "1 час", "1 hora"],
    "Sesi aç": ["Unmute", "إلغاء الكتم", "Ton an", "Réactiver", "Bunyikan", "آواز کھولیں", "আওয়াজ চালু", "Nyahsenyap", "صدادار", "Включить звук", "Activar sonido"],
    "Deneme": ["Test", "اختبار", "Test", "Test", "Uji", "آزمائش", "পরীক্ষা", "Uji", "آزمایش", "Проверка", "Prueba"],
    "Dene": ["Try", "جرّب", "Testen", "Essayer", "Coba", "آزمائیں", "চেষ্টা করুন", "Cuba", "امتحان", "Показать", "Probar"],
    "Dinle": ["Listen", "استماع", "Anhören", "Écouter", "Dengarkan", "سنیں", "শুনুন", "Dengar", "پخش", "Прослушать", "Escuchar"],
    "Önceden": ["Before", "قبل الوقت", "Vorher", "Avant", "Sebelum", "پہلے", "আগে", "Sebelum", "پیش از", "Заранее", "Antes"],
    "Ses": ["Sound", "الصوت", "Ton", "Son", "Suara", "آواز", "শব্দ", "Bunyi", "صدا", "Звук", "Sonido"],
    "%d dk": ["%d min", "%d د", "%d Min.", "%d min", "%d mnt", "%d منٹ", "%d মিনিট", "%d min", "%d دقیقه", "%d мин", "%d min"],
    "%d gün": ["%d days", "%d يوم", "%d Tage", "%d jours", "%d hari", "%d دن", "%d দিন", "%d hari", "%d روز", "%d дн.", "%d días"],
    "Hatırlatmada büyük ekran aç": ["Full-screen reminder", "تذكير بملء الشاشة", "Erinnerung im Vollbild", "Rappel en plein écran", "Pengingat layar penuh", "فل اسکرین یاد دہانی", "পূর্ণ পর্দায় অনুস্মারক", "Peringatan skrin penuh", "یادآوری تمام‌صفحه", "Напоминание на весь экран", "Recordatorio a pantalla completa"],
    "Huzurlu zil": ["Gentle chime", "رنين هادئ", "Sanfter Klang", "Carillon doux", "Denting lembut", "نرم گھنٹی", "মৃদু ঘণ্টাধ্বনি", "Loceng lembut", "زنگ ملایم", "Мягкий сигнал", "Campanilla suave"],
    "Sıcak çan": ["Warm bell", "جرس دافئ", "Warme Glocke", "Cloche chaude", "Lonceng hangat", "گرم گھنٹی", "উষ্ণ ঘণ্টা", "Loceng hangat", "ناقوس گرم", "Тёплый колокол", "Campana cálida"],
    "Kısa ezan": ["Short adhan", "أذان قصير", "Kurzer Adhan", "Adhan court", "Azan pendek", "مختصر اذان", "সংক্ষিপ্ত আযান", "Azan pendek", "اذان کوتاه", "Короткий азан", "Adhan corto"],
    "Mekke ezanı": ["Makkah adhan", "أذان مكة", "Adhan aus Mekka", "Adhan de La Mecque", "Azan Makkah", "مکہ کی اذان", "মক্কার আযান", "Azan Makkah", "اذان مکه", "Азан Мекки", "Adhan de La Meca"],
    "Özel dosya": ["Custom file", "ملف مخصص", "Eigene Datei", "Fichier perso", "Berkas sendiri", "اپنی فائل", "নিজস্ব ফাইল", "Fail sendiri", "فایل دلخواه", "Свой файл", "Archivo propio"],
    "Özel ses dosyası seç…": ["Choose sound file…", "اختر ملف صوت…", "Tondatei wählen…", "Choisir un son…", "Pilih berkas suara…", "آواز کی فائل چنیں…", "শব্দ ফাইল বাছুন…", "Pilih fail bunyi…", "انتخاب فایل صوتی…", "Выбрать аудиофайл…", "Elegir archivo de sonido…"],
    "seçilmedi": ["none selected", "لم يُحدَّد", "keine", "aucun", "belum dipilih", "منتخب نہیں", "বাছা হয়নি", "tiada dipilih", "انتخاب نشده", "не выбран", "ninguno"],
    "Konumu ve vakitleri şimdi yenile": ["Refresh location and times", "تحديث الموقع والمواقيت", "Standort und Zeiten aktualisieren", "Actualiser le lieu et les horaires", "Perbarui lokasi dan waktu", "مقام اور اوقات تازہ کریں", "অবস্থান ও সময় হালনাগাদ করুন", "Muat semula lokasi dan waktu", "به‌روزرسانی مکان و اوقات", "Обновить место и время", "Actualizar ubicación y horarios"],
    "Elle koordinat gir": ["Enter coordinates", "إدخال الإحداثيات", "Koordinaten eingeben", "Saisir des coordonnées", "Masukkan koordinat", "کوآرڈینیٹ درج کریں", "স্থানাঙ্ক লিখুন", "Masukkan koordinat", "ورود مختصات", "Ввести координаты", "Introducir coordenadas"],
    "Uygula": ["Apply", "تطبيق", "Anwenden", "Appliquer", "Terapkan", "لاگو کریں", "প্রয়োগ করুন", "Guna", "اعمال", "Применить", "Aplicar"],
    "Geçerli bir enlem ve boylam girin.": ["Enter a valid latitude and longitude.", "أدخل خط عرض وخط طول صحيحين.", "Gültige Breite und Länge eingeben.", "Saisissez une latitude et une longitude valides.", "Masukkan lintang dan bujur yang valid.", "درست عرض بلد اور طول بلد درج کریں۔", "সঠিক অক্ষাংশ ও দ্রাঘিমাংশ লিখুন।", "Masukkan latitud dan longitud yang sah.", "عرض و طول جغرافیایی معتبر وارد کنید.", "Введите верные широту и долготу.", "Introduce una latitud y longitud válidas."],
    "Vakitleri internetten güncelle (Aladhan)": ["Update times online (Aladhan)", "تحديث المواقيت من الإنترنت (Aladhan)", "Zeiten online aktualisieren (Aladhan)", "Mettre à jour en ligne (Aladhan)", "Perbarui waktu daring (Aladhan)", "اوقات آن لائن تازہ کریں (Aladhan)", "অনলাইনে সময় হালনাগাদ (Aladhan)", "Kemas kini waktu dalam talian (Aladhan)", "به‌روزرسانی برخط اوقات (Aladhan)", "Обновлять время онлайн (Aladhan)", "Actualizar horarios en línea (Aladhan)"],
    "Ramazan'da İftar/Sahur sayacı": ["Iftar/Suhoor countdown in Ramadan", "عدّاد الإفطار والسحور في رمضان", "Iftar-/Sahur-Countdown im Ramadan", "Compte à rebours Iftar/Suhoor au Ramadan", "Hitung mundur buka/sahur saat Ramadan", "رمضان میں افطار/سحری کاؤنٹر", "রমজানে ইফতার/সাহরি গণনা", "Kira detik berbuka/sahur pada Ramadan", "شمارش معکوس افطار و سحر در رمضان", "Отсчёт до ифтара и сухура в Рамадан", "Cuenta atrás de iftar/suhur en Ramadán"],
    "Kuşluk, gece yarısı, teheccüd": ["Duha, midnight, tahajjud", "الضحى ومنتصف الليل والتهجد", "Duha, Mitternacht, Tahajjud", "Doha, minuit, tahajjud", "Duha, tengah malam, tahajud", "اشراق، آدھی رات، تہجد", "চাশত, মধ্যরাত, তাহাজ্জুদ", "Duha, tengah malam, tahajud", "چاشت، نیمه‌شب، تهجد", "Духа, полночь, тахаджуд", "Duha, medianoche, tahayud"],
    "⌥⌘P kısayolu ile aç/kapat": ["Open/close with ⌥⌘P", "فتح/إغلاق بـ ⌥⌘P", "Mit ⌥⌘P öffnen/schließen", "Ouvrir/fermer avec ⌥⌘P", "Buka/tutup dengan ⌥⌘P", "⌥⌘P سے کھولیں/بند کریں", "⌥⌘P দিয়ে খুলুন/বন্ধ করুন", "Buka/tutup dengan ⌥⌘P", "باز/بسته کردن با ⌥⌘P", "Открывать по ⌥⌘P", "Abrir/cerrar con ⌥⌘P"],
    "Mac açılınca başlat": ["Start at login", "التشغيل عند بدء الجهاز", "Beim Anmelden starten", "Lancer à l'ouverture de session", "Jalankan saat masuk", "لاگ اِن پر چلائیں", "লগইনে চালু করুন", "Mula semasa log masuk", "اجرا هنگام ورود", "Запускать при входе", "Abrir al iniciar sesión"],
    "Şehir ara (ör. Konya)": ["Search city (e.g. Konya)", "ابحث عن مدينة (مثل قونية)", "Stadt suchen (z. B. Konya)", "Chercher une ville (ex. Konya)", "Cari kota (mis. Konya)", "شہر تلاش کریں (مثلاً قونیہ)", "শহর খুঁজুন (যেমন কোনিয়া)", "Cari bandar (cth. Konya)", "جستجوی شهر (مثلاً قونیه)", "Поиск города (напр. Конья)", "Buscar ciudad (p. ej. Konya)"],
    "‹ Vakitler": ["‹ Times", "‹ المواقيت", "‹ Zeiten", "‹ Horaires", "‹ Waktu", "‹ اوقات", "‹ সময়সূচি", "‹ Waktu", "‹ اوقات", "‹ Время", "‹ Horarios"],
    "İmsakiye ve dini günler…": ["Timetable and holy days…", "الإمساكية والمناسبات…", "Gebetsplan und Feiertage…", "Calendrier et fêtes…", "Jadwal dan hari besar…", "امساکیہ اور دینی ایام…", "সময়সূচি ও ধর্মীয় দিন…", "Jadual dan hari kebesaran…", "امساکیه و مناسبت‌ها…", "Расписание и праздники…", "Calendario y festividades…"],
    "İmsakiye": ["Timetable", "الإمساكية", "Gebetsplan", "Calendrier", "Jadwal", "امساکیہ", "সময়সূচি", "Jadual", "امساکیه", "Расписание", "Calendario"],
    "Güncel": ["Current", "الحالي", "Aktuell", "Actuel", "Terkini", "موجودہ", "বর্তমান", "Semasa", "کنونی", "Текущий", "Actual"],
    "Bildirimler %@ saatine kadar susturuldu": ["Notifications muted until %@", "الإشعارات مكتومة حتى %@", "Mitteilungen bis %@ stumm", "Notifications coupées jusqu'à %@", "Notifikasi senyap sampai %@", "اطلاعات %@ تک خاموش", "%@ পর্যন্ত বিজ্ঞপ্তি নীরব", "Pemberitahuan senyap hingga %@", "اعلان‌ها تا %@ بی‌صدا", "Уведомления выключены до %@", "Notificaciones silenciadas hasta %@"],
    "Kıble: kuzeyden %d°": ["Qibla: %d° from north", "القبلة: %d° من الشمال", "Qibla: %d° von Norden", "Qibla : %d° depuis le nord", "Kiblat: %d° dari utara", "قبلہ: شمال سے %d°", "কিবলা: উত্তর থেকে %d°", "Kiblat: %d° dari utara", "قبله: %d° از شمال", "Кибла: %d° от севера", "Qibla: %d° desde el norte"],
    "%@ vakti yaklaşıyor": ["%@ is approaching", "اقترب وقت %@", "%@ naht", "%@ approche", "Waktu %@ mendekat", "%@ کا وقت قریب ہے", "%@-এর সময় আসছে", "Waktu %@ hampir tiba", "وقت %@ نزدیک است", "Приближается %@", "Se acerca %@"],
    "Vakit %@": ["Time %@", "الوقت %@", "Uhrzeit %@", "Heure %@", "Pukul %@", "وقت %@", "সময় %@", "Pukul %@", "ساعت %@", "Время %@", "Hora %@"],
    "kaldı": ["left", "متبقٍ", "verbleibend", "restant", "tersisa", "باقی", "বাকি", "lagi", "مانده", "осталось", "restante"],
    "Esc ile de kapatabilirsiniz": ["You can also press Esc", "يمكنك أيضًا ضغط Esc", "Auch mit Esc schließbar", "Échap ferme aussi", "Bisa juga tekan Esc", "Esc سے بھی بند کر سکتے ہیں", "Esc চেপেও বন্ধ করা যায়", "Boleh juga tekan Esc", "با Esc هم بسته می‌شود", "Можно закрыть клавишей Esc", "También puedes pulsar Esc"],
    "Deneme bildirimi": ["Test notification", "إشعار تجريبي", "Testmitteilung", "Notification de test", "Notifikasi uji", "آزمائشی اطلاع", "পরীক্ষামূলক বিজ্ঞপ্তি", "Pemberitahuan ujian", "اعلان آزمایشی", "Проверочное уведомление", "Notificación de prueba"],
    "PrayerBar bildirimleri çalışıyor.": ["PrayerBar notifications are working.", "إشعارات PrayerBar تعمل.", "PrayerBar-Mitteilungen funktionieren.", "Les notifications PrayerBar fonctionnent.", "Notifikasi PrayerBar berfungsi.", "PrayerBar کی اطلاعات کام کر رہی ہیں۔", "PrayerBar বিজ্ঞপ্তি কাজ করছে।", "Pemberitahuan PrayerBar berfungsi.", "اعلان‌های PrayerBar کار می‌کند.", "Уведомления PrayerBar работают.", "Las notificaciones de PrayerBar funcionan."],
    "Konum izni kapalı. Şehri elle seçebilirsiniz.": ["Location access is off. Pick a city manually.", "إذن الموقع مغلق. اختر المدينة يدويًا.", "Standortzugriff ist aus. Stadt manuell wählen.", "Localisation désactivée. Choisissez une ville.", "Izin lokasi mati. Pilih kota secara manual.", "مقام کی اجازت بند ہے۔ شہر خود چنیں۔", "অবস্থান অনুমতি বন্ধ। শহর নিজে বাছুন।", "Akses lokasi dimatikan. Pilih bandar secara manual.", "دسترسی مکان خاموش است. شهر را دستی انتخاب کنید.", "Доступ к геопозиции выключен. Выберите город вручную.", "La ubicación está desactivada. Elige la ciudad."],
    "Dosya kaydedilemedi: %@": ["Could not save the file: %@", "تعذّر حفظ الملف: %@", "Datei nicht gespeichert: %@", "Enregistrement impossible : %@", "Berkas tidak tersimpan: %@", "فائل محفوظ نہ ہوئی: %@", "ফাইল সংরক্ষণ হয়নি: %@", "Fail tidak dapat disimpan: %@", "ذخیرهٔ فایل ناموفق: %@", "Не удалось сохранить файл: %@", "No se pudo guardar: %@"],
    "Dini Günler %@": ["Holy Days %@", "المناسبات الدينية %@", "Religiöse Tage %@", "Fêtes religieuses %@", "Hari Besar %@", "دینی ایام %@", "ধর্মীয় দিন %@", "Hari Kebesaran %@", "مناسبت‌های دینی %@", "Религиозные даты %@", "Festividades %@"],
    "Konumum": ["My location", "موقعي", "Mein Standort", "Ma position", "Lokasi saya", "میرا مقام", "আমার অবস্থান", "Lokasi saya", "مکان من", "Моё место", "Mi ubicación"],
    "İftar": ["Iftar", "الإفطار", "Iftar", "Iftar", "Buka", "افطار", "ইফতার", "Berbuka", "افطار", "Ифтар", "Iftar"],
    "Sahur": ["Suhoor", "السحور", "Sahur", "Suhoor", "Sahur", "سحری", "সাহরি", "Sahur", "سحر", "Сухур", "Suhur"],
]
