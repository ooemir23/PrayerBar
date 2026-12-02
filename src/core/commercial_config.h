#pragma once

namespace vakit::commercial {

inline constexpr const wchar_t* kAppVersionW = L"2.4.7.0";
inline constexpr int kTrialDays = 5;

// Yalnızca Microsoft Store dağıtım ve uygulama içi satın alma (IAP) yapılandırması
// Partner Center'da uygulama ve iki eklenti (pro_annual, pro_lifetime) oluşturulduğunda
// Store ID değerlerini aşağıya yapıştırın.
inline constexpr const wchar_t* kStoreAppProductId = L"9MSQBZTPGWX6";
inline constexpr const wchar_t* kStoreAddonAnnualId = L"9NTMQDF6DLKM";
inline constexpr const wchar_t* kStoreAddonLifetimeId = L"9P043N2ZZ5XN";
inline constexpr const wchar_t* kStoreOfferTokenAnnual = L"pro_annual";
inline constexpr const wchar_t* kStoreOfferTokenLifetime = L"pro_lifetime";

inline constexpr const wchar_t* kMicrosoftStorePdpUri = L"ms-windows-store://pdp/?productid=9MSQBZTPGWX6";
inline constexpr const wchar_t* kMicrosoftStoreReviewUri = L"ms-windows-store://review/?productid=9MSQBZTPGWX6";
inline constexpr const wchar_t* kMicrosoftAccountSubsUri = L"https://account.microsoft.com/services";
inline constexpr const wchar_t* kKreosusDonateUri = L"https://kreosus.com/ooemir";
inline constexpr const wchar_t* kKreosusDonateUsdUri = L"https://kreosus.com/ooemir-global";
inline constexpr const wchar_t* kKreosusDonate50TryUri = L"https://kreosus.com/pay/pl_8kExSGZMG8QHCpg1";
inline constexpr const wchar_t* kKreosusDonate100TryUri = L"https://kreosus.com/pay/pl_RFjJK7yqGmt7jtkO";
inline constexpr const wchar_t* kKreosusDonate250TryUri = L"https://kreosus.com/pay/pl_CYgk8oOr512gLGY2";
inline constexpr const wchar_t* kKreosusDonate3UsdUri = L"https://kreosus.com/pay/pl_MAUCfKq7lmwuwneb";
inline constexpr const wchar_t* kKreosusDonate5UsdUri = L"https://kreosus.com/pay/pl_KUc00MO601XDMgz1";
inline constexpr const wchar_t* kKreosusDonate10UsdUri = L"https://kreosus.com/pay/pl_2RxlydFVxLcLCZuq";
inline constexpr const wchar_t* kFeedbackFormUri = L"https://prayerbar.ooemir.com/feedback.html";

} // namespace vakit::commercial
