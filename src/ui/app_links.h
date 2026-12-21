#pragma once

#include "../core/commercial_config.h"
#include "../core/models.h"

#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#ifndef NOMINMAX
#define NOMINMAX
#endif
#include <windows.h>

#include <cwchar>
#include <string>

namespace vakit {

inline const wchar_t* LanguageIsoCode(AppLanguage lang) {
    switch (lang) {
        case AppLanguage::Turkish:    return L"tr";
        case AppLanguage::English:    return L"en";
        case AppLanguage::Arabic:     return L"ar";
        case AppLanguage::German:     return L"de";
        case AppLanguage::French:     return L"fr";
        case AppLanguage::Indonesian: return L"id";
        case AppLanguage::Urdu:       return L"ur";
        case AppLanguage::Bengali:    return L"bn";
        case AppLanguage::Malay:      return L"ms";
        case AppLanguage::Persian:    return L"fa";
        case AppLanguage::Russian:    return L"ru";
        case AppLanguage::Spanish:    return L"es";
        default:                      return L"en";
    }
}

// Feedback form with the app version and UI language filled in.
inline std::wstring FeedbackFormUrl(AppLanguage effectiveLang) {
    return std::wstring(commercial::kFeedbackFormUri) + L"?v=" + commercial::kAppVersionW +
           L"&lang=" + LanguageIsoCode(effectiveLang);
}

// Kreosus donation links: Turkish lira in Turkey, US dollars elsewhere.
enum class DonateCurrency { Try, Usd };

inline DonateCurrency DetectDonateCurrency(AppLanguage effectiveLang) {
    wchar_t iso[8]{};
    GEOID geo = GetUserGeoID(GEOCLASS_NATION);
    if (geo != GEOID_NOT_AVAILABLE && GetGeoInfoW(geo, GEO_ISO2, iso, 8, 0) > 0) {
        return (wcscmp(iso, L"TR") == 0) ? DonateCurrency::Try : DonateCurrency::Usd;
    }
    return (effectiveLang == AppLanguage::Turkish) ? DonateCurrency::Try : DonateCurrency::Usd;
}

inline const wchar_t* DonatePageUri(DonateCurrency cur) {
    return cur == DonateCurrency::Try ? commercial::kKreosusDonateUri : commercial::kKreosusDonateUsdUri;
}

// The three fixed amounts, smallest first.
inline const wchar_t* DonateAmountUri(DonateCurrency cur, int index) {
    static constexpr const wchar_t* kTry[3] = {
        commercial::kKreosusDonate50TryUri, commercial::kKreosusDonate100TryUri, commercial::kKreosusDonate250TryUri};
    static constexpr const wchar_t* kUsd[3] = {
        commercial::kKreosusDonate3UsdUri, commercial::kKreosusDonate5UsdUri, commercial::kKreosusDonate10UsdUri};
    if (index < 0 || index > 2) index = 0;
    return cur == DonateCurrency::Try ? kTry[index] : kUsd[index];
}

inline const wchar_t* DonateAmountLabel(DonateCurrency cur, int index) {
    static constexpr const wchar_t* kTry[3] = {L"50 \u20BA", L"100 \u20BA", L"250 \u20BA"};
    static constexpr const wchar_t* kUsd[3] = {L"$3", L"$5", L"$10"};
    if (index < 0 || index > 2) index = 0;
    return cur == DonateCurrency::Try ? kTry[index] : kUsd[index];
}

} // namespace vakit
