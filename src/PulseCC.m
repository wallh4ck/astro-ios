#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

#import "HUDCommon.h"

@interface CCUIToggleModule : NSObject
- (void)refreshState;
- (BOOL)isSelected;
- (void)setSelected:(BOOL)selected;
@end

@interface PulseCCModule : CCUIToggleModule
@end

@implementation PulseCCModule

- (UIImage *)iconGlyph {
    UIImageSymbolConfiguration *configuration =
        [UIImageSymbolConfiguration configurationWithPointSize:24
                                                        weight:UIImageSymbolWeightMedium];
    return [UIImage systemImageNamed:@"speedometer" withConfiguration:configuration];
}

- (UIImage *)selectedIconGlyph {
    return [self iconGlyph];
}

- (UIColor *)selectedColor {
    HUDTheme theme = HUDThemeFromString(HUDStringPreference(@"theme", @"neon"));
    return HUDThemeAccent(theme);
}

- (BOOL)isSelected {
    return HUDBoolPreference(@"enabled", NO);
}

- (void)setSelected:(BOOL)selected {
    HUDSetPreference(@"enabled", @(selected));
    HUDPostNotification(HUD_NOTIFY_CHANGED);

    [super setSelected:selected];

    dispatch_async(dispatch_get_main_queue(), ^{
        if ([self respondsToSelector:@selector(refreshState)]) {
            [self performSelector:@selector(refreshState)];
        }
    });
}

@end
