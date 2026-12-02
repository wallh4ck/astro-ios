#import "HUDCommon.h"

id HUDPreferencesObjectInDomain(NSString *domain, NSString *key) {
    if (!domain || !key) return nil;
    CFStringRef cfDomain = (__bridge CFStringRef)domain;
    CFStringRef cfKey = (__bridge CFStringRef)key;
    CFPreferencesAppSynchronize(cfDomain);
    CFPropertyListRef value = CFPreferencesCopyAppValue(cfKey, cfDomain);
    return (__bridge_transfer id)value;
}

void HUDSetPreferenceInDomain(NSString *domain, NSString *key, id value) {
    if (!domain || !key) return;
    CFStringRef cfDomain = (__bridge CFStringRef)domain;
    CFPreferencesSetAppValue((__bridge CFStringRef)key,
                             (__bridge CFPropertyListRef)value,
                             cfDomain);
    CFPreferencesAppSynchronize(cfDomain);
}

id HUDPreferencesObject(NSString *key) {
    return HUDPreferencesObjectInDomain(HUD_SETTINGS_DOMAIN, key);
}

void HUDSetPreference(NSString *key, id value) {
    HUDSetPreferenceInDomain(HUD_SETTINGS_DOMAIN, key, value);
}

BOOL HUDBoolPreference(NSString *key, BOOL fallback) {
    id value = HUDPreferencesObject(key);
    if (!value) return fallback;
    if ([value isKindOfClass:[NSNumber class]] ||
        [value isKindOfClass:[NSString class]]) {
        return [value boolValue];
    }
    return fallback;
}

double HUDDoublePreference(NSString *key, double fallback) {
    id value = HUDPreferencesObject(key);
    if (!value) return fallback;
    if ([value isKindOfClass:[NSNumber class]] ||
        [value isKindOfClass:[NSString class]]) {
        return [value doubleValue];
    }
    return fallback;
}

NSString *HUDStringPreference(NSString *key, NSString *fallback) {
    id value = HUDPreferencesObject(key);
    if ([value isKindOfClass:[NSString class]]) return value;
    return fallback;
}

HUDPosition HUDPositionFromString(NSString *value) {
    static NSArray<NSString *> *names;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        names = @[@"topLeft", @"topRight", @"bottomLeft",
                  @"bottomRight", @"topCenter", @"bottomCenter"];
    });
    NSUInteger index = [names indexOfObject:value ?: @""];
    if (index == NSNotFound) return HUDPositionTopLeft;
    return (HUDPosition)index;
}

HUDTheme HUDThemeFromString(NSString *value) {
    static NSArray<NSString *> *names;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        names = @[@"neon", @"cyberpunk", @"ice",
                  @"sunset", @"mono", @"matrix"];
    });
    NSUInteger index = [names indexOfObject:value ?: @""];
    if (index == NSNotFound) return HUDThemeNeon;
    return (HUDTheme)index;
}

static UIColor *HUDColor(CGFloat r, CGFloat g, CGFloat b, CGFloat a) {
    return [UIColor colorWithRed:r green:g blue:b alpha:a];
}

UIColor *HUDThemeAccent(HUDTheme theme) {
    switch (theme) {
        case HUDThemeNeon:      return HUDColor(0.25, 1.00, 0.10, 1.0);
        case HUDThemeCyberpunk: return HUDColor(1.00, 0.20, 0.85, 1.0);
        case HUDThemeIce:       return HUDColor(0.45, 0.85, 1.00, 1.0);
        case HUDThemeSunset:    return HUDColor(1.00, 0.68, 0.25, 1.0);
        case HUDThemeMono:      return HUDColor(1.00, 1.00, 1.00, 1.0);
        case HUDThemeMatrix:    return HUDColor(0.10, 1.00, 0.30, 1.0);
    }
    return UIColor.whiteColor;
}

UIColor *HUDThemeSecondary(HUDTheme theme) {
    switch (theme) {
        case HUDThemeNeon:      return HUDColor(0.70, 0.95, 0.70, 1.0);
        case HUDThemeCyberpunk: return HUDColor(0.25, 0.90, 1.00, 1.0);
        case HUDThemeIce:       return HUDColor(0.80, 0.92, 1.00, 1.0);
        case HUDThemeSunset:    return HUDColor(1.00, 0.50, 0.68, 1.0);
        case HUDThemeMono:      return HUDColor(0.80, 0.80, 0.80, 1.0);
        case HUDThemeMatrix:    return HUDColor(0.55, 1.00, 0.60, 1.0);
    }
    return UIColor.lightGrayColor;
}

UIColor *HUDThemeBackground(HUDTheme theme) {
    switch (theme) {
        case HUDThemeNeon:      return HUDColor(0.00, 0.05, 0.00, 0.58);
        case HUDThemeCyberpunk: return HUDColor(0.07, 0.00, 0.10, 0.64);
        case HUDThemeIce:       return HUDColor(0.00, 0.07, 0.13, 0.62);
        case HUDThemeSunset:    return HUDColor(0.10, 0.03, 0.06, 0.62);
        case HUDThemeMono:      return HUDColor(0.00, 0.00, 0.00, 0.56);
        case HUDThemeMatrix:    return HUDColor(0.00, 0.06, 0.00, 0.68);
    }
    return HUDColor(0, 0, 0, 0.6);
}

UIColor *HUDThemeBorder(HUDTheme theme) {
    switch (theme) {
        case HUDThemeNeon:      return HUDColor(0.25, 1.00, 0.10, 0.55);
        case HUDThemeCyberpunk: return HUDColor(1.00, 0.20, 0.85, 0.60);
        case HUDThemeIce:       return HUDColor(0.45, 0.85, 1.00, 0.50);
        case HUDThemeSunset:    return HUDColor(1.00, 0.68, 0.25, 0.55);
        case HUDThemeMono:      return HUDColor(1.00, 1.00, 1.00, 0.35);
        case HUDThemeMatrix:    return HUDColor(0.10, 1.00, 0.30, 0.50);
    }
    return HUDColor(1, 1, 1, 0.4);
}

void HUDPostNotification(NSString *name) {
    if (!name) return;
    CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
                                         (__bridge CFStringRef)name,
                                         NULL, NULL, true);
}

NSString *HUDJailbreakPath(NSString *path) {
    if (![path isAbsolutePath]) return path;
    NSFileManager *fm = [NSFileManager defaultManager];
    if ([fm fileExistsAtPath:@"/var/jb"]) {
        return [@"/var/jb" stringByAppendingString:path];
    }
    return path;
}

BOOL HUDIsSpringBoard(void) {
    static BOOL isSpringBoard;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        NSString *identifier = [NSBundle mainBundle].bundleIdentifier;
        isSpringBoard = [identifier isEqualToString:@"com.apple.springboard"];
    });
    return isSpringBoard;
}
