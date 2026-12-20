#import "Bridge.h"

#include "city_catalog.h"
#include "formatter.h"
#include "i18n.h"
#include "prayer_calc.h"

#include <clocale>
#include <string>

static NSString *NS(const std::wstring &w) {
    return [[NSString alloc] initWithBytes:w.data() length:w.size() * sizeof(wchar_t)
                                  encoding:NSUTF32LittleEndianStringEncoding];
}

static std::wstring Wide(NSString *s) {
    NSData *d = [s dataUsingEncoding:NSUTF32LittleEndianStringEncoding];
    return std::wstring(static_cast<const wchar_t *>(d.bytes), d.length / sizeof(wchar_t));
}

// The shared city list uses Windows time zone names.
static NSString *Iana(NSString *name) {
    static NSDictionary<NSString *, NSString *> *map = @{
        @"AUS Central Standard Time": @"Australia/Darwin",
        @"AUS Eastern Standard Time": @"Australia/Sydney",
        @"Arab Standard Time": @"Asia/Riyadh",
        @"Arabian Standard Time": @"Asia/Dubai",
        @"Azerbaijan Standard Time": @"Asia/Baku",
        @"Cen. Australia Standard Time": @"Australia/Adelaide",
        @"Central European Standard Time": @"Europe/Warsaw",
        @"Central Standard Time": @"America/Chicago",
        @"E. Australia Standard Time": @"Australia/Brisbane",
        @"Eastern Standard Time": @"America/New_York",
        @"Egypt Standard Time": @"Africa/Cairo",
        @"GMT Standard Time": @"Europe/London",
        @"GTB Standard Time": @"Europe/Athens",
        @"Iran Standard Time": @"Asia/Tehran",
        @"Jordan Standard Time": @"Asia/Amman",
        @"Morocco Standard Time": @"Africa/Casablanca",
        @"Pakistan Standard Time": @"Asia/Karachi",
        @"Romance Standard Time": @"Europe/Paris",
        @"Russian Standard Time": @"Europe/Moscow",
        @"SE Asia Standard Time": @"Asia/Jakarta",
        @"Singapore Standard Time": @"Asia/Singapore",
        @"Tokyo Standard Time": @"Asia/Tokyo",
        @"Turkey Standard Time": @"Europe/Istanbul",
        @"W. Australia Standard Time": @"Australia/Perth",
        @"W. Central Africa Standard Time": @"Africa/Lagos",
        @"W. Europe Standard Time": @"Europe/Berlin",
    };
    return map[name] ?: name;
}

namespace vakit {
double GetTimeZoneOffsetHours(DateYMD date, std::wstring_view timeZoneId) {
    NSTimeZone *tz = [NSTimeZone timeZoneWithName:Iana(NS(std::wstring(timeZoneId)))] ?: NSTimeZone.localTimeZone;
    // Noon UTC of that day is after any DST switch of the same day.
    NSDate *noon = [NSDate dateWithTimeIntervalSince1970:date.ToEpochDays() * 86400.0 + 43200.0];
    return [tz secondsFromGMTForDate:noon] / 3600.0;
}
}

@implementation PBCity
@end
@implementation PBMethod
@end

@implementation PBReligiousDay
@end

static vakit::AppLanguage Lang(NSInteger language) {
    return static_cast<vakit::AppLanguage>(language);
}

static vakit::AppSettings Settings(NSInteger language) {
    vakit::AppSettings s;
    s.language = Lang(language);
    return s;
}

static vakit::StrId HolidayStr(NSInteger holiday) {
    using vakit::StrId;
    static const StrId ids[] = {StrId::HolHijriNewYear, StrId::HolHijriNewYear, StrId::HolAshura, StrId::HolMawlid,
        StrId::HolRaghaib, StrId::HolMiraj, StrId::HolBarat, StrId::HolRamadanStart, StrId::HolQadr,
        StrId::HolEidFitr, StrId::HolArafah, StrId::HolEidAdha};
    return ids[holiday];
}

@implementation PBDisplay
@end

@implementation PBCore

+ (PBDisplay *)displayWithStyle:(NSInteger)style template:(NSString *)tpl language:(NSInteger)language
                         prayer:(NSInteger)prayer remaining:(NSInteger)seconds showSeconds:(BOOL)showSeconds
                        ramadan:(BOOL)ramadan year:(int)year month:(int)month day:(int)day
                           hour:(int)hour minute:(int)minute {
    vakit::AppSettings s = Settings(language);
    s.displayStyle = static_cast<vakit::TaskbarDisplayStyle>(style);
    s.customTemplate = Wide(tpl);
    s.showSeconds = showSeconds;
    s.ramadanIftarSahurMode = ramadan;
    vakit::PrayerCountdownState state;
    state.nextPrayer = static_cast<vakit::PrayerKind>(prayer);
    state.remainingSeconds = seconds;
    state.calculatedAt.date = {year, month, day};
    state.nextPrayerDateTime = {{year, month, day}, hour, minute, 0};
    auto out = vakit::FormatTaskbar(state, s);
    PBDisplay *d = [PBDisplay new];
    d.line1 = NS(out.line1);
    d.line2 = out.hasLine2 ? NS(out.line2) : @"";
    d.showPhaseIcon = out.showPhaseIcon;
    d.showDot = out.showDot;
    return d;
}

+ (NSString *)styleName:(NSInteger)style language:(NSInteger)language {
    return NS(vakit::GetStyleFriendlyNameLocalized(static_cast<vakit::TaskbarDisplayStyle>(style), Lang(language)));
}

// The shared formatters use swprintf with %ls, which fails on non-ASCII text in the default "C" locale.
+ (void)initialize {
    std::setlocale(LC_CTYPE, "en_US.UTF-8");
}

+ (NSString *)windowsText:(NSString *)turkish language:(NSInteger)language {
    using vakit::StrId;
    static NSDictionary<NSString *, NSNumber *> *ids = @{
        @"Ayarlar": @((int)StrId::TipSettings),
        @"Bildirimler": @((int)StrId::MenuNotifications),
        @"Çıkış": @((int)StrId::ExitApp),
        @"Sesi durdur": @((int)StrId::TipStopAudio),
        @"Bugün": @((int)StrId::BtnToday),
        @"Ramazan": @((int)StrId::RamadanDayPrefix),
        @"Aylık": @((int)StrId::BtnMonthly),
        @"Dini günler": @((int)StrId::BtnReligiousDays),
        @"Tarih": @((int)StrId::ColDate),
        @"Hicri": @((int)StrId::ColHijri),
        @"Vaktinde": @((int)StrId::ColAtTime),
        @"Kapalı": @((int)StrId::PreOff),
        @"Sessiz": @((int)StrId::SoundNone),
        @"Vakit sesi": @((int)StrId::LblEntrySound),
        @"İmsak sesi": @((int)StrId::LblFajrSound),
        @"Hatırlatma": @((int)StrId::LblPreSound),
        @"Ses düzeyi": @((int)StrId::LblVolume),
        @"Vakit sesiyle aynı": @((int)StrId::SoundSameAsEntry),
        @"Kerahat · İşrak öncesi": @((int)StrId::KerahatAfterSunrise),
        @"Kerahat · İstiva öncesi": @((int)StrId::KerahatBeforeDhuhr),
        @"Kerahat · İsfirar öncesi": @((int)StrId::KerahatBeforeMaghrib),
        @"Kuşluk": @((int)StrId::ExtraDuha),
        @"Gece yarısı": @((int)StrId::ExtraMidnight),
        @"Teheccüd": @((int)StrId::ExtraTahajjud),
        @"Cuma namazını hatırlat (45 dk önce)": @((int)StrId::ChkFridayReminder),
        @"Dini gün ve bayramları hatırlat": @((int)StrId::ChkHolidays),
        @"Vakit düzeltmesi (dakika)": @((int)StrId::LblOffsets),
        @"Hesaplama": @((int)StrId::LblCalcMethod),
        @"İkindi: Hanefi": @((int)StrId::AsrHanafi),
        @"Konumu otomatik algıla": @((int)StrId::BtnDetectLocation),
        @"Kerahat vaktini göster": @((int)StrId::ChkKerahatIndicator),
        @"Tamam": @((int)StrId::BtnOk),
        @"Dil": @((int)StrId::LblAppLanguage),
        @"Sistem dili": @((int)StrId::LangSystemAuto),
        @"Ramazan Bayramı Arefesi": @((int)StrId::HolEidFitrEve),
        @"Yarın": @((int)StrId::DaysLeftTomorrow),
        @"Cuma namazına yaklaşık 45 dakika kaldı. Hayırlı Cumalar!": @((int)StrId::NotifFridayBody),
        @"Kısayol başka bir uygulamada kullanılıyor.": @((int)StrId::HotkeyInUse),
        @"Enlem": @((int)StrId::LblLat),
        @"Boylam": @((int)StrId::LblLon),
        @"Konum alınamadı. Şehri elle seçebilirsiniz.": @((int)StrId::LocDetectFailed),
        @"Bildirimler açık": @((int)StrId::ChkNotifyAll),
        @"Ramazan İmsakiyesi": @((int)StrId::RamadanTitlePrefix),
        @"Saniyeyi göster": @((int)StrId::ChkShowSec),
    };
    NSNumber *i = ids[turkish];
    return i ? NS(vakit::Tr(Lang(language), static_cast<StrId>(i.intValue))) : nil;
}

+ (NSString *)prayerName:(NSInteger)prayer language:(NSInteger)language {
    return NS(vakit::GetDefaultPrayerName(static_cast<vakit::PrayerKind>(prayer), Lang(language)));
}

+ (NSString *)holidayName:(NSInteger)holiday language:(NSInteger)language {
    return NS(vakit::Tr(Lang(language), HolidayStr(holiday)));
}

+ (NSString *)untilLine:(NSInteger)prayer language:(NSInteger)language ramadan:(BOOL)ramadan {
    return NS(vakit::FormatUntilPrayerLine(static_cast<vakit::PrayerKind>(prayer), Settings(language), ramadan));
}

+ (NSString *)atTimeTitle:(NSInteger)prayer language:(NSInteger)language {
    return NS(vakit::FormatNotificationAtTimeTitle(static_cast<vakit::PrayerKind>(prayer), Settings(language)));
}

+ (NSString *)reminderTitle:(NSInteger)prayer minutes:(int)minutes language:(NSInteger)language {
    return NS(vakit::FormatNotificationPreTitle(static_cast<vakit::PrayerKind>(prayer), minutes, Settings(language)));
}

+ (NSString *)eidBody:(NSInteger)holiday time:(NSString *)time city:(NSString *)city language:(NSInteger)language {
    wchar_t body[256] = {};
    swprintf_s(body, vakit::Tr(Lang(language), vakit::StrId::EidPrayerBody),
               vakit::Tr(Lang(language), HolidayStr(holiday)), Wide(time).c_str(), Wide(city).c_str());
    return NS(body);
}

+ (NSString *)holidayLine:(NSInteger)holiday tonight:(BOOL)tonight language:(NSInteger)language {
    wchar_t body[256] = {};
    swprintf_s(body, vakit::Tr(Lang(language), tonight ? vakit::StrId::HolidayTonight : vakit::StrId::HolidayTomorrow),
               vakit::Tr(Lang(language), HolidayStr(holiday)));
    return NS(body);
}

+ (NSArray<PBReligiousDay *> *)religiousDaysForYear:(int)year {
    NSMutableArray *out = [NSMutableArray array];
    for (const auto &r : vakit::ListReligiousDays(year)) {
        PBReligiousDay *item = [PBReligiousDay new];
        item.year = r.date.year;
        item.month = r.date.month;
        item.day = r.date.day;
        item.holiday = static_cast<NSInteger>(r.id);
        item.isNight = r.isNight;
        item.span = r.span;
        item.isArife = r.isArife;
        [out addObject:item];
    }
    return out;
}

+ (NSArray<NSNumber *> *)timesForYear:(int)year month:(int)month day:(int)day
                             latitude:(double)lat longitude:(double)lon
                             timeZone:(NSString *)tz method:(NSInteger)method hanafi:(BOOL)hanafi {
    auto t = vakit::CalculatePrayerTimes(
        {year, month, day}, lat, lon, Wide(tz), static_cast<vakit::CalculationMethod>(method), {},
        hanafi ? vakit::AsrJuristicMethod::Hanafi : vakit::AsrJuristicMethod::Standard);
    NSMutableArray *out = [NSMutableArray array];
    for (const auto &e : t.ToOrderedEntries()) [out addObject:@(e.second.TotalMinutes())];
    return out;
}

+ (NSString *)hijriForYear:(int)year month:(int)month day:(int)day language:(NSInteger)language {
    auto h = vakit::GregorianToHijri({year, month, day});
    return [NSString stringWithFormat:@"%d %@ %d", h.day,
            NS(vakit::GetHijriMonthNameLocalized(h.month, Lang(language))), h.year];
}

+ (NSInteger)hijriMonthForYear:(int)year month:(int)month day:(int)day {
    return vakit::GregorianToHijri({year, month, day}).month;
}

+ (NSInteger)holidayEveForYear:(int)year month:(int)month day:(int)day isNight:(BOOL *)isNight {
    auto eve = vakit::FindHolidayStartingTomorrow({year, month, day});
    *isNight = eve.isNight;
    return static_cast<NSInteger>(eve.id);
}

+ (NSArray<NSNumber *> *)ramadanStartForYear:(int)year month:(int)month day:(int)day {
    auto d = vakit::FindNextOrCurrentRamadanStart({year, month, day});
    return @[ @(d.year), @(d.month), @(d.day) ];
}

+ (double)qiblaForLatitude:(double)lat longitude:(double)lon {
    return vakit::CalculateQiblaBearing(lat, lon);
}

+ (NSArray<PBMethod *> *)methods {
    NSMutableArray *out = [NSMutableArray array];
    for (auto m : vakit::kOrderedCalculationMethods) {
        PBMethod *item = [PBMethod new];
        item.value = static_cast<NSInteger>(m);
        item.name = NS(vakit::GetMethodFriendlyName(m));
        [out addObject:item];
    }
    return out;
}

+ (NSInteger)recommendedMethodForCountry:(NSString *)countryCode {
    return static_cast<NSInteger>(vakit::GetRecommendedMethodForCountry(Wide(countryCode)));
}

+ (NSArray<PBCity *> *)searchCities:(NSString *)query {
    NSMutableArray *out = [NSMutableArray array];
    for (const auto &c : vakit::SearchCities(Wide(query), 8)) {
        PBCity *item = [PBCity new];
        item.name = NS(c.name);
        item.country = NS(c.country);
        item.countryCode = NS(c.countryCode);
        item.timeZone = Iana(NS(c.timeZoneId));
        item.latitude = c.latitude;
        item.longitude = c.longitude;
        [out addObject:item];
    }
    return out;
}

@end
