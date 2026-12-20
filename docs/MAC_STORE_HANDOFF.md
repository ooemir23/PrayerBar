# Mac App Store handoff (state on 2026-12-20)

Goal: publish the macOS menu bar app (EzanBar in Turkish, AzanBar elsewhere) on the Mac App Store, approved on the first review. The owner writes Turkish; answer in Turkish, short and plain.

## Read first

- `AGENTS.md` (sync with origin/main at the start; Microsoft Store rules).
- `macos/appstore/listing.md` (names, prices, review notes, checklist, how to make screenshots and the package).

## Done

- App in `macos/`; `macos/build.sh` builds, runs the tests and leaves `build/macos/AzanBar.app`.
- Free app, one-time Pro `com.ooemir.prayerbar.pro` ($3.99), tips `com.ooemir.prayerbar.tip.*` ($0.99 / $4.99 / $9.99) that unlock nothing. No trial, on purpose.
- App Store Connect: app "AzanBar: Prayer Times", Apple ID 6849819115, macOS, bundle id `com.ooemir.prayerbar`, team XFJ9SVGP3C, version 1.0 "Prepare for Submission".
- Names, subtitles, descriptions, keywords and support URL saved in 11 languages (`macos/appstore/texts.py`).
- 4 in-app purchases created with prices and en-US + tr names.
- 5 screenshots uploaded for en-US and tr (other languages show en-US). The first one shows the menu bar item.
- Privacy page with a macOS section: https://prayerbar.ooemir.com/privacy
- Signing & packaging done:
  - "Mac Installer Distribution" certificate (`3rd Party Mac Developer Installer: Onur Oguzhan Emir (XFJ9SVGP3C)`) created and imported into the login keychain alongside `Apple Distribution`.
  - Mac App Store provisioning profile (`AzanBar Mac App Store`) for `XFJ9SVGP3C.com.ooemir.prayerbar` created and installed in `~/Library/Developer/Xcode/UserData/Provisioning Profiles/`.
  - Universal `build/macos-store/AzanBar.pkg` (v1.0 build 1, `x86_64` + `arm64`) signed and uploaded via `xcrun altool` using an App Store Connect API key (`PrayerBar Local Upload`, App Manager, stored locally under `~/.appstoreconnect/private_keys/`).
- App Store Connect version 1.0 & app settings completed (not submitted):
  - Pricing & Availability: Free ($0.00), all 175 countries/regions.
  - App Privacy: privacy URL `https://prayerbar.ooemir.com/privacy`, "No, we do not collect data from this app" published.
  - App Information: Category `Lifestyle`, Content Rights `No`, Age Rating `4+`.
  - 4 in-app purchases (`pro`, `tip.small`, `tip.medium`, `tip.large`): localizations verified and Pro-page review screenshots uploaded; all 4 are in `Prepare for Submission` (ready to add for review).
  - Version 1.0: Copyright `2026 Onur Oguzhan Emir`, Build `1.0 (1)` selected, Sign-in required unchecked, Review Notes entered and saved.

## Remaining

1. **App Review Contact Information (Version 1.0):** First name, last name, phone number and email are still blank under App Review Information and must be filled in before submission.
2. **Owner only — Paid Apps agreement:** Complete bank account and tax forms in App Store Connect -> Business (currently "Pending User Info"; in-app purchases will not work until Paid Apps is Active).
3. **Sandbox / TestFlight testing:** Verify location, notifications, sounds and CSV/HTML export in the signed sandboxed app, and verify purchases and restore via TestFlight (Build `1.0 (1)`) or Sandbox Apple account once Paid Apps is Active.
4. **Submit for review (explicit owner OK required):** Do not click "Add for Review" or submit version 1.0 or the 4 in-app purchases without the owner's explicit OK. When submitting, make sure version 1.0 and all 4 in-app purchases are included in the review submission.

## Also open

- Store texts other than Turkish and English are machine-written; Arabic, Urdu and Bangla need a native check.
- Microsoft Store update is not submitted: it needs the owner's Partner Center sign-in, the version rule in `AGENTS.md`, and the MSIX from the GitHub Actions run of that commit.
