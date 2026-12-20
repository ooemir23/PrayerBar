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
- `macos/package-store.sh` written; both architectures build. Signing with a real profile has not been run.

## Remaining

1. Ask the owner before creating anything in the Apple developer account: a Mac App Store provisioning profile for `com.ooemir.prayerbar` and a "Mac Installer Distribution" certificate (an "Apple Distribution" identity is already in the keychain).
2. `macos/package-store.sh <profile> "<installer identity>"`, then upload `build/macos-store/AzanBar.pkg` (ask first).
3. In App Store Connect: app price (free) and availability, App Privacy answers and privacy URL, age rating, content rights, copyright, review notes, a review screenshot for each in-app purchase, attach the purchases and the build to version 1.0.
4. Sandbox test of purchases and restore, and of location, notifications, sounds and export in the signed sandboxed app. None of these is verified.
5. Owner only: bank account and tax forms (Paid Apps agreement is "Pending User Info"; the purchases do not work without it).
6. Do not press "Add for Review" or submit without the owner's explicit OK.

## Also open

- `docs/PRIVACY_POLICY.md` has no macOS section yet (the website does).
- Store texts other than Turkish and English are machine-written; Arabic, Urdu and Bangla need a native check.
- Microsoft Store update is not submitted: it needs the owner's Partner Center sign-in, the version rule in `AGENTS.md`, and the MSIX from the GitHub Actions run of that commit.
