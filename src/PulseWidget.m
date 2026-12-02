#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <math.h>

#import "HUDCommon.h"
#import "HUDSystemSampler.h"

#pragma mark - Private Control Center API

@protocol CCUIContentModule <NSObject>
@optional
@property (nonatomic, readonly) UIViewController *contentViewController;
@property (nonatomic, readonly) UIViewController *backgroundViewController;
- (UIViewController *)contentViewControllerForContext:(id)context;
- (UIViewController *)backgroundViewControllerForContext:(id)context;
- (void)setContentModuleContext:(id)context;
@end

@protocol CCUIContentModuleContentViewController <NSObject>
@property (nonatomic, readonly) BOOL providesOwnPlatter;
@property (nonatomic, readonly) CGFloat preferredExpandedContentHeight;
@property (nonatomic, readonly) CGFloat preferredExpandedContentWidth;
@optional
- (void)controlCenterWillPresent;
- (void)controlCenterDidDismiss;
- (void)willTransitionToExpandedContentMode:(BOOL)willTransition;
- (void)didTransitionToExpandedContentMode:(BOOL)didTransition;
@end

static void PulseWidgetDarwinCallback(CFNotificationCenterRef center,
                                      void *observer,
                                      CFStringRef name,
                                      const void *object,
                                      CFDictionaryRef userInfo);

#pragma mark - Formatting

static NSString *PulsePercentText(double value) {
    if (isnan(value)) return @"--";
    return [NSString stringWithFormat:@"%.0f%%", value];
}

static NSString *PulseTemperatureText(double value) {
    if (isnan(value) || value <= 0.0) return @"--";
    return [NSString stringWithFormat:@"%.1f\u00B0C", value];
}

static NSString *PulseMemoryText(double megabytes) {
    if (isnan(megabytes) || megabytes <= 0.0) return @"--";
    if (megabytes >= 1024.0) {
        return [NSString stringWithFormat:@"%.2f GB", megabytes / 1024.0];
    }
    return [NSString stringWithFormat:@"%.0f MB", megabytes];
}

static NSString *PulseFramesText(double fps) {
    if (isnan(fps) || fps <= 0.0) return @"--";
    return [NSString stringWithFormat:@"%.1f", fps];
}

static NSString *PulseFrameTimeText(double milliseconds) {
    if (isnan(milliseconds) || milliseconds <= 0.0) return @"--";
    return [NSString stringWithFormat:@"%.1f ms", milliseconds];
}

static NSString *PulseThermalText(NSProcessInfoThermalState state) {
    switch (state) {
        case NSProcessInfoThermalStateNominal:  return @"OK";
        case NSProcessInfoThermalStateFair:     return @"Fair";
        case NSProcessInfoThermalStateSerious:  return @"Hot";
        case NSProcessInfoThermalStateCritical: return @"Crit";
    }
    return @"OK";
}

static NSString *PulseWidgetToggleKey(NSString *rowKey) {
    if ([rowKey isEqualToString:@"fps"])     return @"widgetshowFPS";
    if ([rowKey isEqualToString:@"frame"])   return @"widgetshowFrameTime";
    if ([rowKey isEqualToString:@"cpu"])     return @"widgetshowCPU";
    if ([rowKey isEqualToString:@"temp"])    return @"widgetshowTemp";
    if ([rowKey isEqualToString:@"ram"])     return @"widgetshowRAM";
    if ([rowKey isEqualToString:@"thermal"]) return @"widgetshowThermal";
    if ([rowKey isEqualToString:@"battery"]) return @"widgetshowBattery";
    return nil;
}

#pragma mark - Chip

@interface PulseChipView : UIView
@property (nonatomic, strong) UILabel *nameLabel;
@property (nonatomic, strong) UILabel *valueLabel;
- (instancetype)initWithTitle:(NSString *)title;
- (void)applyTheme:(HUDTheme)theme;
- (void)setValueText:(NSString *)text;
@end

@implementation PulseChipView

- (instancetype)initWithTitle:(NSString *)title {
    self = [super initWithFrame:CGRectZero];
    if (!self) return nil;

    self.layer.cornerRadius = 8.0;
    self.layer.borderWidth = 0.5;
    self.layer.masksToBounds = YES;
    self.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.06];

    _nameLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _nameLabel.translatesAutoresizingMaskIntoConstraints = NO;
    _nameLabel.text = title.uppercaseString;
    _nameLabel.textAlignment = NSTextAlignmentLeft;
    _nameLabel.lineBreakMode = NSLineBreakByClipping;

    _valueLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _valueLabel.translatesAutoresizingMaskIntoConstraints = NO;
    _valueLabel.text = @"--";
    _valueLabel.textAlignment = NSTextAlignmentLeft;
    _valueLabel.adjustsFontSizeToFitWidth = YES;
    _valueLabel.minimumScaleFactor = 0.6;
    _valueLabel.lineBreakMode = NSLineBreakByClipping;

    [self addSubview:_nameLabel];
    [self addSubview:_valueLabel];

    [NSLayoutConstraint activateConstraints:@[
        [_nameLabel.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:7.0],
        [_nameLabel.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:-5.0],
        [_nameLabel.topAnchor constraintEqualToAnchor:self.topAnchor constant:6.0],

        [_valueLabel.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:7.0],
        [_valueLabel.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:-5.0],
        [_valueLabel.topAnchor constraintEqualToAnchor:_nameLabel.bottomAnchor constant:1.0],
        [_valueLabel.bottomAnchor constraintLessThanOrEqualToAnchor:self.bottomAnchor constant:-5.0],
    ]];

    return self;
}

- (void)applyTheme:(HUDTheme)theme {
    self.nameLabel.font = [UIFont systemFontOfSize:6.5 weight:UIFontWeightSemibold];
    self.nameLabel.textColor = HUDThemeSecondary(theme);
    self.valueLabel.font = [UIFont monospacedDigitSystemFontOfSize:11.5
                                                           weight:UIFontWeightSemibold];
    self.valueLabel.textColor = HUDThemeAccent(theme);
    self.layer.borderColor = [HUDThemeBorder(theme) colorWithAlphaComponent:0.25].CGColor;
}

- (void)setValueText:(NSString *)text {
    NSString *value = text.length > 0 ? text : @"--";
    if ([self.valueLabel.text isEqualToString:value]) return;
    self.valueLabel.text = value;
}

@end

#pragma mark - Widget view controller

@interface PulseWidgetViewController : UIViewController <CCUIContentModuleContentViewController>
@property (nonatomic, strong) UIVisualEffectView *blurView;
@property (nonatomic, strong) UIView *tintView;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *subtitleLabel;
@property (nonatomic, strong) UILabel *batteryLabel;
@property (nonatomic, strong) UIView *liveDot;
@property (nonatomic, strong) UIStackView *gridStack;
@property (nonatomic, strong) UIStackView *topRow;
@property (nonatomic, strong) UIStackView *bottomRow;
@property (nonatomic, strong) NSMutableDictionary<NSString *, PulseChipView *> *chips;
@property (nonatomic, strong) NSTimer *statsTimer;
@property (nonatomic, strong) CADisplayLink *displayLink;
@property (nonatomic, assign) NSInteger appliedTheme;
@property (nonatomic, assign) NSUInteger localFrameCount;
@property (nonatomic, assign) CFTimeInterval localWindowStart;
@property (nonatomic, assign) CFTimeInterval localLastDisplay;
@property (nonatomic, assign) double localFPS;
@property (nonatomic, assign) double localFrameTimeMS;
@end

@implementation PulseWidgetViewController

- (instancetype)initWithNibName:(NSString *)nibNameOrNil
                         bundle:(NSBundle *)nibBundleOrNil {
    self = [super initWithNibName:nibNameOrNil bundle:nibBundleOrNil];
    if (!self) return nil;
    _appliedTheme = -1;
    _chips = [NSMutableDictionary dictionary];
    return self;
}

#pragma mark Lifecycle

- (void)viewDidLoad {
    [super viewDidLoad];
    [self buildInterface];
    [self applyPreferences];

    CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(),
                                    (__bridge const void *)self,
                                    PulseWidgetDarwinCallback,
                                    (__bridge CFStringRef)HUD_NOTIFY_CHANGED,
                                    NULL,
                                    CFNotificationSuspensionBehaviorDeliverImmediately);
}

- (void)dealloc {
    CFNotificationCenterRemoveObserver(CFNotificationCenterGetDarwinNotifyCenter(),
                                       (__bridge const void *)self,
                                       (__bridge CFStringRef)HUD_NOTIFY_CHANGED,
                                       NULL);
    [self stopUpdating];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self applyPreferences];
    [self startUpdating];
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    [self stopUpdating];
}

- (void)controlCenterWillPresent {
    [self startUpdating];
}

- (void)controlCenterDidDismiss {
    [self stopUpdating];
}

#pragma mark CC content module

- (BOOL)providesOwnPlatter {
    return YES;
}

- (CGFloat)preferredExpandedContentHeight {
    return 190.0;
}

- (CGFloat)preferredExpandedContentWidth {
    return 360.0;
}

#pragma mark Interface

- (void)buildInterface {
    self.view.backgroundColor = UIColor.clearColor;
    self.view.layer.cornerRadius = 20.0;
    self.view.layer.masksToBounds = YES;

    _blurView = [[UIVisualEffectView alloc] initWithEffect:
                 [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterialDark]];
    _blurView.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:_blurView];

    _tintView = [[UIView alloc] initWithFrame:CGRectZero];
    _tintView.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:_tintView];

    _titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _titleLabel.translatesAutoresizingMaskIntoConstraints = NO;
    _titleLabel.text = @"PULSE";

    _subtitleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _subtitleLabel.translatesAutoresizingMaskIntoConstraints = NO;
    _subtitleLabel.text = @"LIVE SYSTEM";

    _liveDot = [[UIView alloc] initWithFrame:CGRectZero];
    _liveDot.translatesAutoresizingMaskIntoConstraints = NO;
    _liveDot.layer.cornerRadius = 2.5;
    _liveDot.layer.masksToBounds = YES;
    [_liveDot.widthAnchor constraintEqualToConstant:5.0].active = YES;
    [_liveDot.heightAnchor constraintEqualToConstant:5.0].active = YES;

    UIStackView *subtitleRow = [[UIStackView alloc] initWithArrangedSubviews:@[_liveDot, _subtitleLabel]];
    subtitleRow.translatesAutoresizingMaskIntoConstraints = NO;
    subtitleRow.axis = UILayoutConstraintAxisHorizontal;
    subtitleRow.alignment = UIStackViewAlignmentCenter;
    subtitleRow.spacing = 4.0;

    UIStackView *titleStack = [[UIStackView alloc] initWithArrangedSubviews:@[_titleLabel, subtitleRow]];
    titleStack.translatesAutoresizingMaskIntoConstraints = NO;
    titleStack.axis = UILayoutConstraintAxisVertical;
    titleStack.alignment = UIStackViewAlignmentLeading;
    titleStack.spacing = 0.0;

    _batteryLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _batteryLabel.translatesAutoresizingMaskIntoConstraints = NO;
    _batteryLabel.text = @"--";
    _batteryLabel.textAlignment = NSTextAlignmentRight;
    _batteryLabel.adjustsFontSizeToFitWidth = YES;
    _batteryLabel.minimumScaleFactor = 0.7;

    UIStackView *header = [[UIStackView alloc] initWithArrangedSubviews:@[titleStack, _batteryLabel]];
    header.translatesAutoresizingMaskIntoConstraints = NO;
    header.axis = UILayoutConstraintAxisHorizontal;
    header.alignment = UIStackViewAlignmentCenter;
    header.distribution = UIStackViewDistributionEqualSpacing;
    header.spacing = 6.0;

    _topRow = [self newRowWithKeys:@[@"fps", @"frame", @"cpu"]
                             titles:@[@"FPS", @"FRAME", @"CPU"]];
    _bottomRow = [self newRowWithKeys:@[@"temp", @"ram", @"thermal"]
                                titles:@[@"TEMP", @"RAM", @"THERMAL"]];

    _gridStack = [[UIStackView alloc] initWithArrangedSubviews:@[_topRow, _bottomRow]];
    _gridStack.translatesAutoresizingMaskIntoConstraints = NO;
    _gridStack.axis = UILayoutConstraintAxisVertical;
    _gridStack.alignment = UIStackViewAlignmentFill;
    _gridStack.distribution = UIStackViewDistributionFillEqually;
    _gridStack.spacing = 5.0;

    UIStackView *content = [[UIStackView alloc] initWithArrangedSubviews:@[header, _gridStack]];
    content.translatesAutoresizingMaskIntoConstraints = NO;
    content.axis = UILayoutConstraintAxisVertical;
    content.alignment = UIStackViewAlignmentFill;
    content.spacing = 6.0;
    [self.view addSubview:content];

    [NSLayoutConstraint activateConstraints:@[
        [_blurView.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [_blurView.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [_blurView.topAnchor constraintEqualToAnchor:self.view.topAnchor],
        [_blurView.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],

        [_tintView.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [_tintView.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [_tintView.topAnchor constraintEqualToAnchor:self.view.topAnchor],
        [_tintView.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],

        [content.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:12.0],
        [content.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-12.0],
        [content.topAnchor constraintEqualToAnchor:self.view.topAnchor constant:12.0],
        [content.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor constant:-12.0],
    ]];
}

- (UIStackView *)newRowWithKeys:(NSArray<NSString *> *)keys
                         titles:(NSArray<NSString *> *)titles {
    NSMutableArray *chips = [NSMutableArray array];
    for (NSUInteger index = 0; index < keys.count; index++) {
        PulseChipView *chip = [[PulseChipView alloc] initWithTitle:titles[index]];
        chip.translatesAutoresizingMaskIntoConstraints = NO;
        self.chips[keys[index]] = chip;
        [chips addObject:chip];
    }

    UIStackView *row = [[UIStackView alloc] initWithArrangedSubviews:chips];
    row.translatesAutoresizingMaskIntoConstraints = NO;
    row.axis = UILayoutConstraintAxisHorizontal;
    row.alignment = UIStackViewAlignmentFill;
    row.distribution = UIStackViewDistributionFillEqually;
    row.spacing = 5.0;
    return row;
}

- (void)applyTheme:(HUDTheme)theme {
    self.appliedTheme = theme;
    self.tintView.backgroundColor = HUDThemeBackground(theme);
    self.view.layer.borderWidth = 0.8;
    self.view.layer.borderColor = HUDThemeBorder(theme).CGColor;

    self.titleLabel.font = [UIFont systemFontOfSize:10.5 weight:UIFontWeightBold];
    self.titleLabel.textColor = HUDThemeAccent(theme);
    self.titleLabel.attributedText = [[NSAttributedString alloc]
        initWithString:@"PULSE"
            attributes:@{
                NSFontAttributeName: [UIFont systemFontOfSize:10.5 weight:UIFontWeightBold],
                NSForegroundColorAttributeName: HUDThemeAccent(theme),
                NSKernAttributeName: @(1.3),
            }];

    self.subtitleLabel.font = [UIFont systemFontOfSize:6.0 weight:UIFontWeightMedium];
    self.subtitleLabel.textColor = HUDThemeSecondary(theme);
    self.subtitleLabel.attributedText = [[NSAttributedString alloc]
        initWithString:@"LIVE SYSTEM"
            attributes:@{
                NSFontAttributeName: [UIFont systemFontOfSize:6.0 weight:UIFontWeightMedium],
                NSForegroundColorAttributeName: HUDThemeSecondary(theme),
                NSKernAttributeName: @(0.7),
            }];

    self.liveDot.backgroundColor = HUDThemeAccent(theme);
    self.batteryLabel.font = [UIFont monospacedDigitSystemFontOfSize:10.0
                                                              weight:UIFontWeightSemibold];
    self.batteryLabel.textColor = HUDThemeAccent(theme);

    for (PulseChipView *chip in self.chips.allValues) {
        [chip applyTheme:theme];
    }
}

#pragma mark Preferences

- (void)applyPreferences {
    if (![NSThread isMainThread]) {
        dispatch_async(dispatch_get_main_queue(), ^{ [self applyPreferences]; });
        return;
    }
    if (!self.isViewLoaded) return;

    HUDTheme theme = HUDThemeFromString(HUDStringPreference(@"widgetTheme", @"neon"));
    if ((NSInteger)theme != self.appliedTheme) {
        [self applyTheme:theme];
    }

    BOOL batteryVisible = HUDBoolPreference(PulseWidgetToggleKey(@"battery"), YES);
    self.batteryLabel.hidden = !batteryVisible;

    for (NSString *key in self.chips) {
        BOOL visible = HUDBoolPreference(PulseWidgetToggleKey(key), YES);
        self.chips[key].hidden = !visible;
    }

    self.topRow.hidden = self.chips[@"fps"].hidden &&
                         self.chips[@"frame"].hidden &&
                         self.chips[@"cpu"].hidden;
    self.bottomRow.hidden = self.chips[@"temp"].hidden &&
                            self.chips[@"ram"].hidden &&
                            self.chips[@"thermal"].hidden;
}

#pragma mark Live data

- (void)startUpdating {
    if (![NSThread isMainThread]) {
        dispatch_async(dispatch_get_main_queue(), ^{ [self startUpdating]; });
        return;
    }
    if (self.statsTimer) return;
    if (!self.isViewLoaded) return;

    [UIDevice currentDevice].batteryMonitoringEnabled = YES;

    self.localFrameCount = 0;
    self.localWindowStart = CACurrentMediaTime();
    self.localLastDisplay = 0.0;
    self.localFPS = 0.0;
    self.localFrameTimeMS = 0.0;

    self.displayLink = [CADisplayLink displayLinkWithTarget:self
                                                   selector:@selector(displayTick:)];
    [self.displayLink addToRunLoop:[NSRunLoop mainRunLoop]
                           forMode:NSRunLoopCommonModes];

    __weak typeof(self) weakSelf = self;
    self.statsTimer = [NSTimer scheduledTimerWithTimeInterval:1.0
                                                      repeats:YES
                                                        block:^(NSTimer *timer) {
        [weakSelf refreshStats];
    }];
    self.statsTimer.tolerance = 0.15;

    [self refreshStats];
}

- (void)stopUpdating {
    [self.displayLink invalidate];
    self.displayLink = nil;
    [self.statsTimer invalidate];
    self.statsTimer = nil;
    self.localLastDisplay = 0.0;
}

- (void)displayTick:(CADisplayLink *)link {
    CFTimeInterval now = CACurrentMediaTime();

    if (self.localLastDisplay > 0.0) {
        double delta = now - self.localLastDisplay;
        if (delta > 0.0 && delta < 0.5) {
            self.localFrameTimeMS = self.localFrameTimeMS > 0.0
                ? self.localFrameTimeMS * 0.85 + delta * 1000.0 * 0.15
                : delta * 1000.0;
        }
    }
    self.localLastDisplay = now;
    self.localFrameCount++;

    CFTimeInterval elapsed = now - self.localWindowStart;
    if (elapsed >= 0.5) {
        self.localFPS = (double)self.localFrameCount / elapsed;
        self.localFrameCount = 0;
        self.localWindowStart = now;
    }
}

- (void)refreshStats {
    if (![NSThread isMainThread]) {
        dispatch_async(dispatch_get_main_queue(), ^{ [self refreshStats]; });
        return;
    }
    if (!self.isViewLoaded) return;

    HUDSystemSampler *sampler = [HUDSystemSampler sharedSampler];
    CFTimeInterval now = CFAbsoluteTimeGetCurrent();

    NSDictionary *appSample = HUDPreferencesObjectInDomain(HUD_RUNTIME_DOMAIN, @"appSample");
    BOOL appFresh = NO;
    if ([appSample isKindOfClass:[NSDictionary class]]) {
        double timestamp = [appSample[@"ts"] doubleValue];
        double age = now - timestamp;
        appFresh = (age >= 0.0 && age < 4.0);
    }

    double fps = appFresh ? [appSample[@"fps"] doubleValue] : self.localFPS;
    double frameTime = appFresh ? [appSample[@"frame"] doubleValue] : self.localFrameTimeMS;
    double memory = appFresh ? [appSample[@"ram"] doubleValue] : [sampler processMemoryMB];

    NSDictionary *systemSample = HUDPreferencesObjectInDomain(HUD_RUNTIME_DOMAIN, @"sample");
    BOOL systemFresh = NO;
    double cpu = NAN;
    double temperature = NAN;
    if ([systemSample isKindOfClass:[NSDictionary class]]) {
        double timestamp = [systemSample[@"ts"] doubleValue];
        double age = now - timestamp;
        systemFresh = (age >= 0.0 && age < 3.0);
    }
    if (systemFresh) {
        cpu = [systemSample[@"cpu"] doubleValue];
        if (cpu < 0.0) cpu = NAN;
        double value = [systemSample[@"temp"] doubleValue];
        if (value > 0.0) temperature = value;
    }
    if (isnan(cpu)) cpu = [sampler systemCPUPercent];
    if (isnan(temperature)) temperature = [sampler systemTemperature];

    UIDevice *device = [UIDevice currentDevice];
    float level = device.batteryLevel;
    NSString *battery = level < 0.0f
        ? @"--"
        : [NSString stringWithFormat:@"%.0f%%", level * 100.0f];
    if (device.batteryState == UIDeviceBatteryStateCharging) {
        battery = [battery stringByAppendingString:@" +"];
    }

    [self.chips[@"fps"] setValueText:PulseFramesText(fps)];
    [self.chips[@"frame"] setValueText:PulseFrameTimeText(frameTime)];
    [self.chips[@"cpu"] setValueText:PulsePercentText(cpu)];
    [self.chips[@"temp"] setValueText:PulseTemperatureText(temperature)];
    [self.chips[@"ram"] setValueText:PulseMemoryText(memory)];
    [self.chips[@"thermal"] setValueText:
        PulseThermalText([NSProcessInfo processInfo].thermalState)];
    self.batteryLabel.text = battery;
}

#pragma mark Notification

static void PulseWidgetDarwinCallback(CFNotificationCenterRef center,
                                      void *observer,
                                      CFStringRef name,
                                      const void *object,
                                      CFDictionaryRef userInfo) {
    PulseWidgetViewController *controller = (__bridge PulseWidgetViewController *)observer;
    dispatch_async(dispatch_get_main_queue(), ^{
        [controller applyPreferences];
        [controller refreshStats];
    });
}

@end

#pragma mark - Module

@interface PulseWidgetModule : NSObject <CCUIContentModule>
@property (nonatomic, strong) PulseWidgetViewController *contentViewController;
@end

@implementation PulseWidgetModule

- (PulseWidgetViewController *)contentViewController {
    if (!_contentViewController) {
        _contentViewController = [[PulseWidgetViewController alloc] init];
    }
    return _contentViewController;
}

@end
