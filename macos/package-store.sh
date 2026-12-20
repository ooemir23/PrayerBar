#!/bin/bash
# Builds the Mac App Store package: universal, Info.plist stamped like Xcode does, signed with the store profile.
#   macos/package-store.sh <profile.provisionprofile> [installer identity]
# Without an installer identity it stops at the signed .app.
set -euo pipefail
cd "$(dirname "$0")/.."
PROFILE="${1:?usage: macos/package-store.sh <profile.provisionprofile> [installer identity]}"
INSTALLER="${2:-}"
BUILD_NUMBER="${BUILD_NUMBER:-1}"
OUT=build/macos-store
APP="$OUT/AzanBar.app"
rm -rf "$OUT"
mkdir -p "$OUT"

for arch in x86_64 arm64; do
    ARCH=$arch macos/build.sh >"$OUT/build-$arch.log" 2>&1 || { tail -30 "$OUT/build-$arch.log"; exit 1; }
    cp build/macos/AzanBar.app/Contents/MacOS/PrayerBar "$OUT/PrayerBar-$arch"
done
cp -R build/macos/AzanBar.app "$APP"
lipo -create "$OUT/PrayerBar-x86_64" "$OUT/PrayerBar-arm64" -output "$APP/Contents/MacOS/PrayerBar"

PLIST="$APP/Contents/Info.plist"
set_key() { plutil -replace "$1" "-$2" "$3" "$PLIST"; }
SDK_VERSION=$(xcrun --sdk macosx --show-sdk-version)
SDK_BUILD=$(xcrun --sdk macosx --show-sdk-build-version)
XCODE=$(xcodebuild -version | awk '/^Xcode/ { split($2, v, "."); printf "%02d%d%d", v[1], v[2], v[3] }')
set_key CFBundleVersion string "$BUILD_NUMBER"
set_key CFBundleSupportedPlatforms json '["MacOSX"]'
set_key DTPlatformName string macosx
set_key DTPlatformVersion string "$SDK_VERSION"
set_key DTPlatformBuild string "$SDK_BUILD"
set_key DTSDKName string "macosx$SDK_VERSION"
set_key DTSDKBuild string "$SDK_BUILD"
set_key DTXcode string "$XCODE"
set_key DTXcodeBuild string "$(xcodebuild -version | awk '/Build version/ { print $3 }')"
set_key DTCompiler string com.apple.compilers.llvm.clang.1_0
set_key BuildMachineOSBuild string "$(sw_vers -buildVersion)"

# The store signature also names the app and team, as the profile grants them.
security cms -D -i "$PROFILE" >"$OUT/profile.plist"
APP_ID=$(/usr/libexec/PlistBuddy -c 'Print :Entitlements:com.apple.application-identifier' "$OUT/profile.plist")
TEAM="${APP_ID%%.*}"
[ "$APP_ID" = "$TEAM.com.ooemir.prayerbar" ] || { echo "Profile is for $APP_ID, not com.ooemir.prayerbar"; exit 1; }
cp macos/PrayerBar.entitlements "$OUT/store.entitlements"
/usr/libexec/PlistBuddy -c "Add :com.apple.application-identifier string $APP_ID" \
    -c "Add :com.apple.developer.team-identifier string $TEAM" "$OUT/store.entitlements"
cp "$PROFILE" "$APP/Contents/embedded.provisionprofile"
xattr -cr "$APP" # a downloaded profile carries a quarantine flag the store rejects
codesign --force --timestamp --sign "Apple Distribution" --entitlements "$OUT/store.entitlements" "$APP"
codesign --verify --strict "$APP"
echo "Signed $APP ($(lipo -archs "$APP/Contents/MacOS/PrayerBar"))"

if [ -n "$INSTALLER" ]; then
    productbuild --component "$APP" /Applications --sign "$INSTALLER" "$OUT/AzanBar.pkg"
    echo "Package: $OUT/AzanBar.pkg"
fi
