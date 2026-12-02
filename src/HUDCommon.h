#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

#define HUD_SETTINGS_DOMAIN  @"com.astro.pulse"
#define HUD_RUNTIME_DOMAIN   @"com.astro.pulse.runtime"
#define HUD_NOTIFY_CHANGED   @"com.astro.pulse.changed"
#define HUD_NOTIFY_STATS     @"com.astro.pulse.stats"

typedef NS_ENUM(NSInteger, HUDPosition) {
    HUDPositionTopLeft = 0,
    HUDPositionTopRight,
    HUDPositionBottomLeft,
    HUDPositionBottomRight,
    HUDPositionTopCenter,
    HUDPositionBottomCenter,
};

typedef NS_ENUM(NSInteger, HUDTheme) {
    HUDThemeNeon = 0,
    HUDThemeCyberpunk,
    HUDThemeIce,
    HUDThemeSunset,
    HUDThemeMono,
    HUDThemeMatrix,
};

id HUDPreferencesObject(NSString *key);
id HUDPreferencesObjectInDomain(NSString *domain, NSString *key);
void HUDSetPreference(NSString *key, id value);
void HUDSetPreferenceInDomain(NSString *domain, NSString *key, id value);

BOOL HUDBoolPreference(NSString *key, BOOL fallback);
double HUDDoublePreference(NSString *key, double fallback);
NSString *HUDStringPreference(NSString *key, NSString *fallback);

HUDPosition HUDPositionFromString(NSString *value);
HUDTheme HUDThemeFromString(NSString *value);

UIColor *HUDThemeAccent(HUDTheme theme);
UIColor *HUDThemeSecondary(HUDTheme theme);
UIColor *HUDThemeBackground(HUDTheme theme);
UIColor *HUDThemeBorder(HUDTheme theme);

void HUDPostNotification(NSString *name);
NSString *HUDJailbreakPath(NSString *path);
BOOL HUDIsSpringBoard(void);
