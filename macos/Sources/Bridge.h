#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface PBCity : NSObject
@property(nonatomic, copy) NSString *name;
@property(nonatomic, copy) NSString *country;
@property(nonatomic, copy) NSString *countryCode;
@property(nonatomic, copy) NSString *timeZone; // IANA
@property(nonatomic) double latitude;
@property(nonatomic) double longitude;
@end

@interface PBMethod : NSObject
@property(nonatomic) NSInteger value;
@property(nonatomic, copy) NSString *name;
@end

/// What FormatTaskbar (src/core/formatter.cpp) says to show.
@interface PBDisplay : NSObject
@property(nonatomic, copy) NSString *line1;
@property(nonatomic, copy) NSString *line2; // empty for one-line styles
@property(nonatomic) BOOL showPhaseIcon;
@property(nonatomic) BOOL showDot;
@end

@interface PBReligiousDay : NSObject
@property(nonatomic) int year;
@property(nonatomic) int month;
@property(nonatomic) int day;
@property(nonatomic) NSInteger holiday; // HolidayId
@property(nonatomic) BOOL isNight;
@property(nonatomic) int span;
@property(nonatomic) BOOL isArife;
@end

// Languages are numbered like AppLanguage in models.h: 1 Turkish ... 12 Spanish.
@interface PBCore : NSObject
/// style is TaskbarDisplayStyle 0...8. date is today in the city; hour and minute are the next prayer's.
+ (PBDisplay *)displayWithStyle:(NSInteger)style template:(NSString *)tpl language:(NSInteger)language
                         prayer:(NSInteger)prayer remaining:(NSInteger)seconds showSeconds:(BOOL)showSeconds
                        ramadan:(BOOL)ramadan year:(int)year month:(int)month day:(int)day
                           hour:(int)hour minute:(int)minute;
+ (NSString *)styleName:(NSInteger)style language:(NSInteger)language;
/// The Windows translation of one of the Mac app's texts, or nil if Windows has none.
+ (nullable NSString *)windowsText:(NSString *)turkish language:(NSInteger)language;
+ (NSString *)prayerName:(NSInteger)prayer language:(NSInteger)language;
/// HolidayId 1...11.
+ (NSString *)holidayName:(NSInteger)holiday language:(NSInteger)language;
+ (NSString *)untilLine:(NSInteger)prayer language:(NSInteger)language ramadan:(BOOL)ramadan;
+ (NSString *)atTimeTitle:(NSInteger)prayer language:(NSInteger)language;
+ (NSString *)reminderTitle:(NSInteger)prayer minutes:(int)minutes language:(NSInteger)language;
+ (NSString *)eidBody:(NSInteger)holiday time:(NSString *)time city:(NSString *)city language:(NSInteger)language;
+ (NSString *)holidayLine:(NSInteger)holiday tonight:(BOOL)tonight language:(NSInteger)language;
+ (NSArray<PBReligiousDay *> *)religiousDaysForYear:(int)year;
/// Six times (imsak, sunrise, dhuhr, asr, maghrib, isha) as minutes after local midnight.
+ (NSArray<NSNumber *> *)timesForYear:(int)year month:(int)month day:(int)day
                             latitude:(double)lat longitude:(double)lon
                             timeZone:(NSString *)tz method:(NSInteger)method hanafi:(BOOL)hanafi;
+ (NSString *)hijriForYear:(int)year month:(int)month day:(int)day language:(NSInteger)language;
+ (NSInteger)hijriMonthForYear:(int)year month:(int)month day:(int)day;
/// Holiday that starts tomorrow (HolidayId in prayer_calc.h, 0 = none). Kandil nights are this evening.
+ (NSInteger)holidayEveForYear:(int)year month:(int)month day:(int)day isNight:(BOOL *)isNight;
/// {year, month, day} of the current or next 1 Ramadan.
+ (NSArray<NSNumber *> *)ramadanStartForYear:(int)year month:(int)month day:(int)day;
+ (double)qiblaForLatitude:(double)lat longitude:(double)lon;
+ (NSArray<PBMethod *> *)methods;
+ (NSInteger)recommendedMethodForCountry:(NSString *)countryCode;
+ (NSArray<PBCity *> *)searchCities:(NSString *)query;
@end

NS_ASSUME_NONNULL_END
