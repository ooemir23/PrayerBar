#pragma once

#include "models.h"

#include <cstdint>
#include <string>

namespace vakit {

// "Please support" reminder: about twice a month, Free tier only.
constexpr int kSupportPromptIntervalDays = 15;
constexpr int kSupportPromptGraceDays = 7;        // never during the first week of use
constexpr int kSupportPromptPrayerQuietMin = 15;  // keep clear of prayer times

inline bool ShouldShowSupportPrompt(
    const AppSettings& s,
    LicenseTier tier,
    int64_t todayEpochDays,
    int64_t firstLaunchEpochDays,
    int hour,
    int64_t secondsToNextPrayer,
    int64_t secondsSincePreviousPrayer) {

    if (tier != LicenseTier::Free) return false;  // Pro buyers and trial users never see it
    if (s.supportPromptDisabled) return false;    // "I already supported"
    if (hour < 11 || hour >= 21) return false;
    if (firstLaunchEpochDays < 0 || todayEpochDays - firstLaunchEpochDays < kSupportPromptGraceDays) return false;
    if (s.supportPromptLastDay > 0 && todayEpochDays - s.supportPromptLastDay < kSupportPromptIntervalDays) return false;
    constexpr int64_t quietSec = kSupportPromptPrayerQuietMin * 60LL;
    if (secondsToNextPrayer >= 0 && secondsToNextPrayer < quietSec) return false;
    if (secondsSincePreviousPrayer >= 0 && secondsSincePreviousPrayer < quietSec) return false;
    return true;
}

// "What's new" shows once per version, and only to people who used an earlier version
// (a fresh install has no settings file yet).
inline bool ShouldShowWhatsNew(const std::wstring& lastSeenVersion, const std::wstring& currentVersion,
                               bool hadSettingsFile) {
    return hadSettingsFile && lastSeenVersion != currentVersion;
}

// The settings window saves its own copy of AppSettings, which can be older than what the
// app wrote since (support reminder date, "What's new" version...). Keep the newer values.
// Returns true when `fresh` was changed.
inline bool KeepAppManagedFields(AppSettings& fresh, const AppSettings& current) {
    bool changed = false;
    if (current.supportPromptLastDay > fresh.supportPromptLastDay) {
        fresh.supportPromptLastDay = current.supportPromptLastDay;
        changed = true;
    }
    if (current.supportPromptDisabled && !fresh.supportPromptDisabled) {
        fresh.supportPromptDisabled = true;
        changed = true;
    }
    if (current.reviewPrompted && !fresh.reviewPrompted) {
        fresh.reviewPrompted = true;
        changed = true;
    }
    if (!current.lastSeenVersion.empty() && fresh.lastSeenVersion != current.lastSeenVersion) {
        fresh.lastSeenVersion = current.lastSeenVersion;
        changed = true;
    }
    return changed;
}

} // namespace vakit
