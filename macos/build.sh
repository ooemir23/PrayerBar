#!/bin/bash
# Builds macos/../build/macos/AzanBar.app (shown as EzanBar on a Turkish Mac) and runs the tests. Needs Xcode command line tools.
set -euo pipefail
cd "$(dirname "$0")/.."
OUT=build/macos
APP="$OUT/AzanBar.app"
# ARCH builds for the other processor (package-store.sh); tests then stay off.
ARCH="${ARCH:-$(uname -m)}"
TARGET="$ARCH-apple-macos14.0"
rm -rf "$OUT"
mkdir -p "$OUT/obj" "$APP/Contents/MacOS" "$APP/Contents/Resources"

FLAGS=(-target "$TARGET" -std=c++20 -O2 -Wall -Imacos/compat -Isrc/core)
for f in src/core/{prayer_calc,city_catalog,i18n,formatter}.cpp; do
    clang++ "${FLAGS[@]}" -include macos/compat/windows.h -c "$f" -o "$OUT/obj/$(basename "$f" .cpp).o"
done
clang++ "${FLAGS[@]}" -include macos/compat/windows.h -fobjc-arc -c macos/Sources/Bridge.mm -o "$OUT/obj/bridge.o"

SWIFT=(-target "$TARGET" -swift-version 5 -O -import-objc-header macos/Sources/Bridge.h)
swiftc "${SWIFT[@]}" macos/Sources/{Model,Alerts,Daily,System,Tones,BigReminder,Imsakiye,ImsakiyeView,ReligiousDays,Localization,MenuBar,Store,Views}.swift macos/Sources/main.swift \
    "$OUT"/obj/*.o -lc++ -o "$APP/Contents/MacOS/PrayerBar"

# The test file is its own main.swift.
swiftc "${SWIFT[@]}" macos/Sources/{Model,Alerts,Daily,System,Tones,BigReminder,Imsakiye,ImsakiyeView,ReligiousDays,Localization,MenuBar,Store}.swift macos/tests/main.swift "$OUT"/obj/*.o -lc++ -o "$OUT/tests"
if [ "$ARCH" = "$(uname -m)" ]; then "$OUT/tests"; fi

cp macos/Info.plist "$APP/Contents/"
cp assets/sounds/*.mp3 "$APP/Contents/Resources/"
sips -z 36 36 website/images/app-icon.png --out "$APP/Contents/Resources/logo.png" >/dev/null
for pair in en:AzanBar tr:EzanBar; do
    mkdir -p "$APP/Contents/Resources/${pair%:*}.lproj"
    printf 'CFBundleName = "%s";\nCFBundleDisplayName = "%s";\n' "${pair#*:}" "${pair#*:}" > "$APP/Contents/Resources/${pair%:*}.lproj/InfoPlist.strings"
done
# The permission prompt, in the system's language.
printf 'NSLocationUsageDescription = "Namaz vakitlerini bulunduğunuz yere göre hesaplamak için.";\nNSLocationWhenInUseUsageDescription = "Namaz vakitlerini bulunduğunuz yere göre hesaplamak için.";\n' >> "$APP/Contents/Resources/tr.lproj/InfoPlist.strings"
# The other app languages: listed by the App Store, and used for the permission prompt.
for pair in "ar:يُستخدم موقعك لحساب أوقات الصلاة حيث أنت." "de:Ihr Standort dient zur Berechnung der Gebetszeiten an Ihrem Ort." "fr:Votre position sert à calculer les heures de prière là où vous êtes." "id:Lokasi Anda digunakan untuk menghitung jadwal sholat di tempat Anda." "ur:آپ کا مقام نماز کے اوقات معلوم کرنے کے لیے استعمال ہوتا ہے۔" "bn:আপনার অবস্থান নামাজের সময় হিসাব করতে ব্যবহৃত হয়।" "ms:Lokasi anda digunakan untuk mengira waktu solat di tempat anda." "fa:موقعیت شما برای محاسبه اوقات نماز استفاده می‌شود." "ru:Ваше местоположение нужно для расчёта времени намаза." "es:Su ubicación se usa para calcular las horas de oración donde está."; do
    mkdir -p "$APP/Contents/Resources/${pair%%:*}.lproj"
    printf 'NSLocationUsageDescription = "%s";\nNSLocationWhenInUseUsageDescription = "%s";\n' "${pair#*:}" "${pair#*:}" > "$APP/Contents/Resources/${pair%%:*}.lproj/InfoPlist.strings"
done
cp macos/PrivacyInfo.xcprivacy "$APP/Contents/Resources/"
ICONS="$OUT/AppIcon.iconset"
mkdir -p "$ICONS"
for size in 16 32 128 256 512; do
    sips -z $size $size macos/AppIcon.png --out "$ICONS/icon_${size}x$size.png" >/dev/null
    sips -z $((size * 2)) $((size * 2)) macos/AppIcon.png --out "$ICONS/icon_${size}x$size@2x.png" >/dev/null
done
iconutil -c icns "$ICONS" -o "$APP/Contents/Resources/AppIcon.icns"
# Signed with the sandbox the Mac App Store requires, so local runs behave like the store build.
codesign --force --sign - --entitlements macos/PrayerBar.entitlements "$APP"
echo "Built $APP"
