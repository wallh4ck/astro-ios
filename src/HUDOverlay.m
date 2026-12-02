#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <math.h>

#import "HUDCommon.h"
#import "HUDSystemSampler.h"

extern void HUDSpringBoardInitialize(void);

static NSString *const HUDRowFPS = @"fps";
static NSString *const HUDRowFrame = @"frame";
static NSString *const HUDRowCPU = @"cpu";
static NSString *const HUDRowTemp = @"temp";
static NSString *const HUDRowRAM = @"ram";
static NSString *const HUDRowThermal = @"thermal";
static NSString *const HUDRowBattery = @"battery";

static NSArray<NSString *> *HUDRowKeys(void) {
    return @[HUDRowFPS, HUDRowFrame, HUDRowCPU, HUDRowTemp,
             HUDRowRAM, HUDRowThermal, HUDRowBattery];
}

static NSString *HUDRowTitle(NSString *key) {
    if ([key isEqualToString:HUDRowFPS]) return @"FPS";
    if ([key isEqualToString:HUDRowFrame]) return @"FRAME";
    if ([key isEqualToString:HUDRowCPU]) return @"CPU";
    if ([key isEqualToString:HUDRowTemp]) return @"TEMP";
    if ([key isEqualToString:HUDRowRAM]) return @"RAM";
    if ([key isEqualToString:HUDRowThermal]) return @"THERMAL";
    if ([key isEqualToString:HUDRowBattery]) return @"BATTERY";
    return key.uppercaseString;
}

static NSString *HUDRowToggleKey(NSString *key) {
    if ([key isEqualToString:HUDRowFPS]) return @"showFPS";
    if ([key isEqualToString:HUDRowFrame]) return @"showFrameTime";
    if ([key isEqualToString:HUDRowCPU]) return @"showCPU";
    if ([key isEqualToString:HUDRowTemp]) return @"showTemp";
    if ([key isEqualToString:HUDRowRAM]) return @"showRAM";
    if ([key isEqualToString:HUDRowThermal]) return @"showThermal";
    if ([key isEqualToString:HUDRowBattery]) return @"showBattery";
    return nil;
}

static NSString *HUDPercentText(double value) {
    if (isnan(value)) return @"--";
    return [NSString stringWithFormat:@"%.0f%%", value];
}

static NSString *HUDTemperatureText(double value) {
    if (isnan(value) || value <= 0.0) return @"--";
    return [NSString stringWithFormat:@"%.1f\u00B0C", value];
}

static NSString *HUDMemoryText(double megabytes) {
    if (isnan(megabytes)) return @"--";
    if (megabytes >= 1024.0) {
        return [NSString stringWithFormat:@"%.2f GB", megabytes / 1024.0];
    }
    return [NSString stringWithFormat:@"%.0f MB", megabytes];
}

#pragma mark - Window

@interface HUDWindow : UIWindow
@end

@implementation HUDWindow

- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    return nil;
}

@end

#pragma mark - Sparkline

@interface HUDGraphView : UIView
@property (nonatomic, strong) NSMutableArray<NSNumber *> *samples;
@property (nonatomic, strong) UIColor *lineColor;
@property (nonatomic, assign) double fixedMax;
- (void)applyColor:(UIColor *)color;
- (void)addSample:(double)value;
@end

@implementation HUDGraphView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (!self) return nil;

    self.backgroundColor = UIColor.clearColor;
    self.opaque = NO;
    self.userInteractionEnabled = NO;
    _samples = [NSMutableArray array];
    _lineColor = UIColor.whiteColor;
    return self;
}

- (void)applyColor:(UIColor *)color {
    self.lineColor = color;
    [self setNeedsDisplay];
}

- (void)addSample:(double)value {
    if (!isfinite(value)) return;
    [self.samples addObject:@(value)];
    if (self.samples.count > 30) {
        [self.samples removeObjectAtIndex:0];
    }
    [self setNeedsDisplay];
}

- (void)drawRect:(CGRect)rect {
    if (self.samples.count < 2) return;

    double minimum = INFINITY;
    double maximum = -INFINITY;
    for (NSNumber *number in self.samples) {
        double value = number.doubleValue;
        if (value < minimum) minimum = value;
        if (value > maximum) maximum = value;
    }

    if (self.fixedMax > 0.0) {
        minimum = 0.0;
        maximum = self.fixedMax;
    }
    if (!isfinite(minimum) || !isfinite(maximum)) return;
    if (maximum - minimum < 0.001) maximum = minimum + 1.0;

    CGFloat inset = 1.0;
    CGFloat width = CGRectGetWidth(rect) - inset * 2.0;
    CGFloat height = CGRectGetHeight(rect) - inset * 2.0;
    if (width <= 0.0 || height <= 0.0) return;

    UIBezierPath *line = [UIBezierPath bezierPath];
    NSUInteger count = self.samples.count;
    for (NSUInteger index = 0; index < count; index++) {
        CGFloat x = inset + width * (CGFloat)index / (CGFloat)(count - 1);
        double normalized = (self.samples[index].doubleValue - minimum) / (maximum - minimum);
        if (normalized < 0.0) normalized = 0.0;
        if (normalized > 1.0) normalized = 1.0;
        CGFloat y = inset + height * (1.0 - (CGFloat)normalized);
        if (index == 0) [line moveToPoint:CGPointMake(x, y)];
        else [line addLineToPoint:CGPointMake(x, y)];
    }
    line.lineWidth = 1.0;
    line.lineJoinStyle = kCGLineJoinRound;
    line.lineCapStyle = kCGLineCapRound;

    UIBezierPath *fill = [line copy];
    [fill addLineToPoint:CGPointMake(inset + width, inset + height)];
    [fill addLineToPoint:CGPointMake(inset, inset + height)];
    [fill closePath];
    [[self.lineColor colorWithAlphaComponent:0.15] setFill];
    [fill fill];

    [self.lineColor setStroke];
    [line stroke];
}

@end

#pragma mark - Row

@interface HUDValueRow : UIView
@property (nonatomic, strong) UILabel *nameLabel;
@property (nonatomic, strong) UILabel *valueLabel;
@property (nonatomic, strong) HUDGraphView *graphView;
@property (nonatomic, strong) NSLayoutConstraint *graphWidthConstraint;
@property (nonatomic, strong) NSLayoutConstraint *graphGapConstraint;
- (instancetype)initWithTitle:(NSString *)title;
- (void)setGraphVisible:(BOOL)visible;
- (void)setGraphColumnVisible:(BOOL)visible;
- (void)pushGraphSample:(double)value;
- (void)applyTheme:(HUDTheme)theme scale:(CGFloat)scale;
- (void)setValueText:(NSString *)text;
@end

@implementation HUDValueRow

- (instancetype)initWithTitle:(NSString *)title {
    self = [super initWithFrame:CGRectZero];
    if (!self) return nil;

    self.userInteractionEnabled = NO;

    _nameLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _nameLabel.translatesAutoresizingMaskIntoConstraints = NO;
    _nameLabel.text = title;
    _nameLabel.textAlignment = NSTextAlignmentLeft;
    _nameLabel.backgroundColor = UIColor.clearColor;

    _valueLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _valueLabel.translatesAutoresizingMaskIntoConstraints = NO;
    _valueLabel.text = @"--";
    _valueLabel.textAlignment = NSTextAlignmentRight;
    _valueLabel.backgroundColor = UIColor.clearColor;
    _valueLabel.lineBreakMode = NSLineBreakByClipping;

    _graphView = [[HUDGraphView alloc] initWithFrame:CGRectZero];
    _graphView.translatesAutoresizingMaskIntoConstraints = NO;
    _graphView.hidden = YES;

    [self addSubview:_nameLabel];
    [self addSubview:_graphView];
    [self addSubview:_valueLabel];

    _graphWidthConstraint = [_graphView.widthAnchor constraintEqualToConstant:0.0];
    _graphGapConstraint = [_valueLabel.trailingAnchor
        constraintEqualToAnchor:_graphView.leadingAnchor constant:0.0];

    [NSLayoutConstraint activateConstraints:@[
        [_nameLabel.leadingAnchor constraintEqualToAnchor:self.leadingAnchor],
        [_nameLabel.centerYAnchor constraintEqualToAnchor:self.centerYAnchor],
        [_nameLabel.topAnchor constraintEqualToAnchor:self.topAnchor],
        [_nameLabel.bottomAnchor constraintEqualToAnchor:self.bottomAnchor],

        [_valueLabel.centerYAnchor constraintEqualToAnchor:self.centerYAnchor],
        [_valueLabel.leadingAnchor constraintGreaterThanOrEqualToAnchor:_nameLabel.trailingAnchor
                                                               constant:6.0],

        [_graphView.trailingAnchor constraintEqualToAnchor:self.trailingAnchor],
        [_graphView.centerYAnchor constraintEqualToAnchor:self.centerYAnchor],
        [_graphView.heightAnchor constraintEqualToConstant:10.0],
        _graphWidthConstraint,
        _graphGapConstraint,
    ]];

    return self;
}

- (void)applyTheme:(HUDTheme)theme scale:(CGFloat)scale {
    CGFloat size = 9.5 * scale;
    _nameLabel.font = [UIFont systemFontOfSize:size weight:UIFontWeightMedium];
    _valueLabel.font = [UIFont monospacedDigitSystemFontOfSize:size
                                                        weight:UIFontWeightSemibold];
    _nameLabel.textColor = HUDThemeSecondary(theme);
    _valueLabel.textColor = HUDThemeAccent(theme);

    [_graphView applyColor:HUDThemeAccent(theme)];
    if ([_nameLabel.text isEqualToString:@"CPU"]) {
        _graphView.fixedMax = 100.0;
    } else if ([_nameLabel.text isEqualToString:@"FPS"]) {
        _graphView.fixedMax = 120.0;
    } else {
        _graphView.fixedMax = 0.0;
    }
}

- (void)setValueText:(NSString *)text {
    if ([_valueLabel.text isEqualToString:text]) return;
    _valueLabel.text = text ?: @"--";
}

- (void)setGraphVisible:(BOOL)visible {
    self.graphView.hidden = !visible;
    [self setNeedsLayout];
}

- (void)setGraphColumnVisible:(BOOL)visible {
    self.graphWidthConstraint.constant = visible ? 36.0 : 0.0;
    self.graphGapConstraint.constant = visible ? -5.0 : 0.0;
    [self setNeedsLayout];
}

- (void)pushGraphSample:(double)value {
    [self.graphView addSample:value];
}

@end

#pragma mark - Card

@interface HUDCardView : UIView
@property (nonatomic, strong) UIVisualEffectView *blurView;
@property (nonatomic, strong) UIView *tintView;
@property (nonatomic, strong) UIStackView *stackView;
@property (nonatomic, strong) UILabel *headerLabel;
@property (nonatomic, strong) NSMutableDictionary<NSString *, HUDValueRow *> *rows;
@property (nonatomic, strong) NSLayoutConstraint *widthConstraint;
@property (nonatomic, strong) NSArray<NSLayoutConstraint *> *paddingConstraints;
@property (nonatomic, assign) CGFloat scale;
- (void)applyTheme:(HUDTheme)theme scale:(CGFloat)scale;
- (void)setVisible:(BOOL)visible forKey:(NSString *)key;
- (void)setValue:(NSString *)value forKey:(NSString *)key;
- (void)setGraphVisible:(BOOL)visible forKey:(NSString *)key;
- (void)pushGraphSample:(double)value forKey:(NSString *)key;
- (void)updateWidthForGraphsAnimated:(BOOL)animated;
@end

@implementation HUDCardView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (!self) return nil;

    self.layer.masksToBounds = YES;
    self.layer.cornerRadius = 9.0;
    self.layer.borderWidth = 0.8;
    self.clipsToBounds = YES;

    _blurView = [[UIVisualEffectView alloc] initWithEffect:
                 [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterialDark]];
    _blurView.translatesAutoresizingMaskIntoConstraints = NO;
    [self addSubview:_blurView];

    _tintView = [[UIView alloc] initWithFrame:CGRectZero];
    _tintView.translatesAutoresizingMaskIntoConstraints = NO;
    [self addSubview:_tintView];

    _stackView = [[UIStackView alloc] initWithFrame:CGRectZero];
    _stackView.translatesAutoresizingMaskIntoConstraints = NO;
    _stackView.axis = UILayoutConstraintAxisVertical;
    _stackView.alignment = UIStackViewAlignmentFill;
    _stackView.distribution = UIStackViewDistributionFill;
    [self addSubview:_stackView];

    _headerLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _headerLabel.textAlignment = NSTextAlignmentLeft;
    _headerLabel.backgroundColor = UIColor.clearColor;
    [_stackView addArrangedSubview:_headerLabel];

    _rows = [NSMutableDictionary dictionary];
    for (NSString *key in HUDRowKeys()) {
        HUDValueRow *row = [[HUDValueRow alloc] initWithTitle:HUDRowTitle(key)];
        _rows[key] = row;
        [_stackView addArrangedSubview:row];
    }

    _paddingConstraints = @[
        [_stackView.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:8.0],
        [_stackView.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:-8.0],
        [_stackView.topAnchor constraintEqualToAnchor:self.topAnchor constant:7.0],
        [_stackView.bottomAnchor constraintEqualToAnchor:self.bottomAnchor constant:-7.0],
    ];

    _widthConstraint = [self.widthAnchor constraintEqualToConstant:150.0];

    [NSLayoutConstraint activateConstraints:@[
        [_blurView.leadingAnchor constraintEqualToAnchor:self.leadingAnchor],
        [_blurView.trailingAnchor constraintEqualToAnchor:self.trailingAnchor],
        [_blurView.topAnchor constraintEqualToAnchor:self.topAnchor],
        [_blurView.bottomAnchor constraintEqualToAnchor:self.bottomAnchor],

        [_tintView.leadingAnchor constraintEqualToAnchor:self.leadingAnchor],
        [_tintView.trailingAnchor constraintEqualToAnchor:self.trailingAnchor],
        [_tintView.topAnchor constraintEqualToAnchor:self.topAnchor],
        [_tintView.bottomAnchor constraintEqualToAnchor:self.bottomAnchor],

        _widthConstraint,
    ]];
    [NSLayoutConstraint activateConstraints:_paddingConstraints];

    self.scale = 1.0;
    [self applyTheme:HUDThemeNeon scale:1.0];

    return self;
}

- (void)applyTheme:(HUDTheme)theme scale:(CGFloat)scale {
    CGFloat s = MAX(0.5, scale);
    self.scale = s;

    self.layer.cornerRadius = 9.0 * s;
    self.layer.borderColor = HUDThemeBorder(theme).CGColor;
    self.tintView.backgroundColor = HUDThemeBackground(theme);

    self.stackView.spacing = 2.0 * s;
    for (NSLayoutConstraint *constraint in self.paddingConstraints) {
        constraint.constant = (constraint.firstAttribute == NSLayoutAttributeTop ||
                               constraint.firstAttribute == NSLayoutAttributeLeading)
                              ? 8.0 * s : -8.0 * s;
    }
    [self updateWidthForGraphsAnimated:NO];

    UIFont *headerFont = [UIFont systemFontOfSize:8.5 * s weight:UIFontWeightBold];
    NSAttributedString *header = [[NSAttributedString alloc]
        initWithString:@"PULSE"
            attributes:@{
                NSFontAttributeName: headerFont,
                NSForegroundColorAttributeName: HUDThemeAccent(theme),
                NSKernAttributeName: @(1.1 * s),
            }];
    self.headerLabel.attributedText = header;

    for (HUDValueRow *row in self.rows.allValues) {
        [row applyTheme:theme scale:s];
    }

    [self invalidateIntrinsicContentSize];
    [self setNeedsLayout];
}

- (void)setVisible:(BOOL)visible forKey:(NSString *)key {
    HUDValueRow *row = self.rows[key];
    if (!row || row.hidden == !visible) return;
    row.hidden = !visible;
    [self setNeedsLayout];
}

- (void)setValue:(NSString *)value forKey:(NSString *)key {
    [self.rows[key] setValueText:value];
}

- (void)setGraphVisible:(BOOL)visible forKey:(NSString *)key {
    [self.rows[key] setGraphVisible:visible];
    [self updateWidthForGraphsAnimated:YES];
}

- (void)updateWidthForGraphsAnimated:(BOOL)animated {
    BOOL hasGraph = NO;
    for (HUDValueRow *row in self.rows.allValues) {
        if (!row.graphView.hidden) {
            hasGraph = YES;
            break;
        }
    }

    for (HUDValueRow *row in self.rows.allValues) {
        [row setGraphColumnVisible:hasGraph];
    }

    CGFloat width = (150.0 + (hasGraph ? 41.0 : 0.0)) * self.scale;
    if (fabs(width - self.widthConstraint.constant) < 0.5) return;

    self.widthConstraint.constant = width;
    [self setNeedsLayout];
    [self.superview setNeedsLayout];

    if (animated) {
        [UIView animateWithDuration:0.18 animations:^{
            [self.superview layoutIfNeeded];
        }];
    }
}

- (void)pushGraphSample:(double)value forKey:(NSString *)key {
    [self.rows[key] pushGraphSample:value];
}

@end

#pragma mark - Root overlay

@interface HUDRootView : UIView
@property (nonatomic, strong) HUDCardView *card;
@property (nonatomic, assign) HUDPosition position;
@property (nonatomic, assign) CGFloat scale;
@property (nonatomic, assign) HUDTheme theme;
- (void)applyTheme:(HUDTheme)theme scale:(CGFloat)scale position:(HUDPosition)position;
- (void)setVisible:(BOOL)visible forKey:(NSString *)key;
- (void)setValue:(NSString *)value forKey:(NSString *)key;
- (void)setGraphVisible:(BOOL)visible forKey:(NSString *)key;
- (void)pushGraphSample:(double)value forKey:(NSString *)key;
@end

@implementation HUDRootView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (!self) return nil;

    self.backgroundColor = UIColor.clearColor;
    self.userInteractionEnabled = NO;
    self.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;

    _card = [[HUDCardView alloc] initWithFrame:CGRectZero];
    [self addSubview:_card];

    _position = HUDPositionTopLeft;
    _scale = 1.0;
    _theme = HUDThemeNeon;

    return self;
}

- (void)applyTheme:(HUDTheme)theme scale:(CGFloat)scale position:(HUDPosition)position {
    self.theme = theme;
    self.scale = scale;
    self.position = position;
    [self.card applyTheme:theme scale:scale];
    [self setNeedsLayout];
}

- (void)setVisible:(BOOL)visible forKey:(NSString *)key {
    [self.card setVisible:visible forKey:key];
    [self setNeedsLayout];
}

- (void)setValue:(NSString *)value forKey:(NSString *)key {
    [self.card setValue:value forKey:key];
}

- (void)setGraphVisible:(BOOL)visible forKey:(NSString *)key {
    [self.card setGraphVisible:visible forKey:key];
}

- (void)pushGraphSample:(double)value forKey:(NSString *)key {
    [self.card pushGraphSample:value forKey:key];
}

- (void)layoutSubviews {
    [super layoutSubviews];

    if (CGRectGetWidth(self.bounds) <= 0.0 || CGRectGetHeight(self.bounds) <= 0.0) return;

    CGSize size = [self.card systemLayoutSizeFittingSize:UILayoutFittingCompressedSize];
    if (size.width <= 0.0 || size.height <= 0.0) return;

    UIEdgeInsets insets = self.safeAreaInsets;
    CGRect safe = UIEdgeInsetsInsetRect(self.bounds, insets);
    CGFloat margin = 8.0;

    CGFloat x = 0.0;
    CGFloat y = 0.0;

    switch (self.position) {
        case HUDPositionTopLeft:
            x = CGRectGetMinX(safe) + margin;
            y = CGRectGetMinY(safe) + margin;
            break;
        case HUDPositionTopRight:
            x = CGRectGetMaxX(safe) - margin - size.width;
            y = CGRectGetMinY(safe) + margin;
            break;
        case HUDPositionBottomLeft:
            x = CGRectGetMinX(safe) + margin;
            y = CGRectGetMaxY(safe) - margin - size.height;
            break;
        case HUDPositionBottomRight:
            x = CGRectGetMaxX(safe) - margin - size.width;
            y = CGRectGetMaxY(safe) - margin - size.height;
            break;
        case HUDPositionTopCenter:
            x = CGRectGetMidX(safe) - size.width / 2.0;
            y = CGRectGetMinY(safe) + margin;
            break;
        case HUDPositionBottomCenter:
            x = CGRectGetMidX(safe) - size.width / 2.0;
            y = CGRectGetMaxY(safe) - margin - size.height;
            break;
    }

    CGFloat minX = CGRectGetMinX(self.bounds) + 2.0;
    CGFloat minY = CGRectGetMinY(self.bounds) + 2.0;
    CGFloat maxX = CGRectGetMaxX(self.bounds) - size.width - 2.0;
    CGFloat maxY = CGRectGetMaxY(self.bounds) - size.height - 2.0;
    x = MIN(MAX(x, minX), MAX(minX, maxX));
    y = MIN(MAX(y, minY), MAX(minY, maxY));

    self.card.frame = CGRectMake(round(x), round(y), size.width, size.height);
    [self.card layoutIfNeeded];
}

- (void)safeAreaInsetsDidChange {
    [super safeAreaInsetsDidChange];
    [self setNeedsLayout];
}

@end

#pragma mark - Manager

static void HUDDarwinCallback(CFNotificationCenterRef center,
                              void *observer,
                              CFStringRef name,
                              const void *object,
                              CFDictionaryRef userInfo);

@interface HUDManager : NSObject
@property (nonatomic, strong) HUDWindow *window;
@property (nonatomic, strong) HUDRootView *root;
@property (nonatomic, strong) CADisplayLink *displayLink;
@property (nonatomic, strong) NSTimer *statsTimer;
@property (nonatomic, strong) NSMutableArray *notificationTokens;
@property (nonatomic, assign) BOOL started;
@property (nonatomic, assign) NSInteger appliedTheme;
@property (nonatomic, assign) NSInteger appliedPosition;
@property (nonatomic, assign) double appliedScale;
@property (nonatomic, assign) NSUInteger frameCount;
@property (nonatomic, assign) CFTimeInterval fpsWindowStart;
@property (nonatomic, assign) CFTimeInterval lastDisplayTime;
@property (nonatomic, assign) double smoothedFrameTime;
@property (nonatomic, assign) double lastFPS;
@property (nonatomic, assign) double lastFrameTimeMS;
@property (nonatomic, assign) double lastMemoryMB;
@property (nonatomic, assign) double lastCPUPercent;
+ (instancetype)sharedManager;
- (void)start;
- (void)applyPreferences;
- (void)handleDarwinNotification:(NSString *)name;
- (UIWindowScene *)activeWindowScene;
- (BOOL)ensureWindow;
- (void)startRendering;
- (void)stopRendering;
- (void)resetFrameCounters;
- (void)displayTick:(CADisplayLink *)link;
- (void)statsTick:(NSTimer *)timer;
- (void)updateStats;
- (void)publishAppSample;
- (void)pushGraphSamples;
@end

@implementation HUDManager

+ (instancetype)sharedManager {
    static HUDManager *manager;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        manager = [[HUDManager alloc] init];
    });
    return manager;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _appliedTheme = -1;
        _appliedPosition = -1;
        _appliedScale = -1.0;
        _notificationTokens = [NSMutableArray array];
    }
    return self;
}

- (void)start {
    if (![NSThread isMainThread]) {
        dispatch_async(dispatch_get_main_queue(), ^{ [self start]; });
        return;
    }
    if (self.started) return;

    NSBundle *bundle = [NSBundle mainBundle];
    if (!bundle.bundleIdentifier) return;
    if ([bundle.bundlePath.pathExtension.lowercaseString isEqualToString:@"appex"]) return;
    if ([bundle.bundleIdentifier.lowercaseString containsString:@"sileo"]) return;
    if (![UIApplication sharedApplication]) return;

    self.started = YES;

    [UIDevice currentDevice].batteryMonitoringEnabled = YES;

    __weak typeof(self) weakSelf = self;
    NSNotificationCenter *center = [NSNotificationCenter defaultCenter];
    NSArray<NSString *> *names = @[
        UIApplicationDidBecomeActiveNotification,
        UIApplicationDidEnterBackgroundNotification,
        UISceneDidActivateNotification,
        UISceneWillDeactivateNotification,
    ];

    for (NSString *name in names) {
        id token = [center addObserverForName:name
                                       object:nil
                                        queue:NSOperationQueue.mainQueue
                                   usingBlock:^(NSNotification *note) {
            __strong typeof(weakSelf) strongSelf = weakSelf;
            if (!strongSelf) return;
            if ([note.name isEqualToString:UIApplicationDidEnterBackgroundNotification]) {
                [strongSelf stopRendering];
            } else if ([note.name isEqualToString:UISceneWillDeactivateNotification]) {
                [strongSelf stopRendering];
            } else {
                [strongSelf resetFrameCounters];
                [strongSelf applyPreferences];
            }
        }];
        [self.notificationTokens addObject:token];
    }

    CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(),
                                    (__bridge const void *)self,
                                    HUDDarwinCallback,
                                    (__bridge CFStringRef)HUD_NOTIFY_CHANGED,
                                    NULL,
                                    CFNotificationSuspensionBehaviorDeliverImmediately);
    CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(),
                                    (__bridge const void *)self,
                                    HUDDarwinCallback,
                                    (__bridge CFStringRef)HUD_NOTIFY_STATS,
                                    NULL,
                                    CFNotificationSuspensionBehaviorDeliverImmediately);

    [self applyPreferences];
}

static void HUDDarwinCallback(CFNotificationCenterRef center,
                              void *observer,
                              CFStringRef name,
                              const void *object,
                              CFDictionaryRef userInfo) {
    HUDManager *manager = (__bridge HUDManager *)observer;
    NSString *noteName = (__bridge NSString *)name;
    dispatch_async(dispatch_get_main_queue(), ^{
        [manager handleDarwinNotification:noteName];
    });
}

- (void)handleDarwinNotification:(NSString *)name {
    if ([name isEqualToString:HUD_NOTIFY_CHANGED]) {
        [self applyPreferences];
    } else if ([name isEqualToString:HUD_NOTIFY_STATS]) {
        if (self.displayLink) [self updateStats];
    }
}

- (UIWindowScene *)activeWindowScene {
    UIApplication *application = [UIApplication sharedApplication];
    if (!application) return nil;

    UIWindowScene *fallback = nil;
    for (UIScene *scene in application.connectedScenes) {
        if (![scene isKindOfClass:[UIWindowScene class]]) continue;
        UIWindowScene *windowScene = (UIWindowScene *)scene;
        if (windowScene.activationState == UISceneActivationStateForegroundActive) {
            return windowScene;
        }
        if (!fallback && windowScene.activationState != UISceneActivationStateUnattached) {
            fallback = windowScene;
        }
    }
    return fallback;
}

- (BOOL)ensureWindow {
    UIWindowScene *scene = [self activeWindowScene];
    if (!scene) return NO;

    if (self.window && self.window.windowScene == scene) return YES;

    if (self.window) {
        self.window.hidden = YES;
        self.window = nil;
        self.root = nil;
    }

    HUDWindow *window = [[HUDWindow alloc] initWithWindowScene:scene];
    window.windowLevel = UIWindowLevelAlert + 1.0;
    window.backgroundColor = UIColor.clearColor;
    window.opaque = NO;

    UIViewController *controller = [[UIViewController alloc] init];
    controller.view.backgroundColor = UIColor.clearColor;
    window.rootViewController = controller;

    HUDRootView *root = [[HUDRootView alloc] initWithFrame:controller.view.bounds];
    [controller.view addSubview:root];

    window.hidden = YES;
    self.window = window;
    self.root = root;

    self.appliedTheme = -1;
    self.appliedPosition = -1;
    self.appliedScale = -1.0;

    return YES;
}

- (void)applyPreferences {
    if (![NSThread isMainThread]) {
        dispatch_async(dispatch_get_main_queue(), ^{ [self applyPreferences]; });
        return;
    }

    BOOL enabled = HUDBoolPreference(@"enabled", NO);
    if (!enabled) {
        [self stopRendering];
        self.window.hidden = YES;
        return;
    }

    if (![self ensureWindow]) return;
    self.window.hidden = NO;
    [self startRendering];

    HUDTheme theme = HUDThemeFromString(HUDStringPreference(@"theme", @"neon"));
    HUDPosition position = HUDPositionFromString(HUDStringPreference(@"position", @"topLeft"));
    double scale = HUDDoublePreference(@"scale", 1.0);
    if (scale < 0.6) scale = 0.6;
    if (scale > 2.0) scale = 2.0;

    if ((NSInteger)theme != self.appliedTheme ||
        (NSInteger)position != self.appliedPosition ||
        fabs(scale - self.appliedScale) > 0.001) {
        self.appliedTheme = theme;
        self.appliedPosition = position;
        self.appliedScale = scale;
        [self.root applyTheme:theme scale:scale position:position];
    }

    for (NSString *rowKey in HUDRowKeys()) {
        NSString *toggleKey = HUDRowToggleKey(rowKey);
        BOOL visible = HUDBoolPreference(toggleKey, YES);
        [self.root setVisible:visible forKey:rowKey];
    }

    [self.root setGraphVisible:HUDBoolPreference(@"graphFPS", NO) forKey:HUDRowFPS];
    [self.root setGraphVisible:HUDBoolPreference(@"graphCPU", NO) forKey:HUDRowCPU];
    [self.root setGraphVisible:HUDBoolPreference(@"graphRAM", NO) forKey:HUDRowRAM];
    [self.root setGraphVisible:HUDBoolPreference(@"graphFrameTime", NO) forKey:HUDRowFrame];
}

- (void)startRendering {
    if (self.displayLink) return;

    self.frameCount = 0;
    self.fpsWindowStart = CACurrentMediaTime();
    self.lastDisplayTime = 0.0;
    self.smoothedFrameTime = 0.0;

    self.displayLink = [CADisplayLink displayLinkWithTarget:self
                                                   selector:@selector(displayTick:)];
    [self.displayLink addToRunLoop:[NSRunLoop mainRunLoop]
                           forMode:NSRunLoopCommonModes];

    self.statsTimer = [NSTimer scheduledTimerWithTimeInterval:1.0
                                                      target:self
                                                    selector:@selector(statsTick:)
                                                    userInfo:nil
                                                     repeats:YES];
    self.statsTimer.tolerance = 0.15;

    [self updateStats];
}

- (void)stopRendering {
    [self.displayLink invalidate];
    self.displayLink = nil;
    [self.statsTimer invalidate];
    self.statsTimer = nil;
    self.lastDisplayTime = 0.0;
}

- (void)resetFrameCounters {
    self.frameCount = 0;
    self.fpsWindowStart = CACurrentMediaTime();
    self.lastDisplayTime = 0.0;
    self.smoothedFrameTime = 0.0;
}

- (void)displayTick:(CADisplayLink *)link {
    CFTimeInterval now = CACurrentMediaTime();

    if (self.lastDisplayTime > 0.0) {
        double delta = now - self.lastDisplayTime;
        if (delta > 0.0 && delta < 0.5) {
            self.smoothedFrameTime = self.smoothedFrameTime > 0.0
                ? self.smoothedFrameTime * 0.85 + delta * 0.15
                : delta;
        }
    }
    self.lastDisplayTime = now;
    self.frameCount++;

    CFTimeInterval elapsed = now - self.fpsWindowStart;
    if (elapsed >= 0.5) {
        double fps = (double)self.frameCount / elapsed;
        double frameTimeMS = self.smoothedFrameTime * 1000.0;

        self.lastFPS = fps;
        self.lastFrameTimeMS = frameTimeMS;

        [self.root setValue:[NSString stringWithFormat:@"%.1f", fps] forKey:HUDRowFPS];
        [self.root setValue:[NSString stringWithFormat:@"%.1f ms", frameTimeMS]
                    forKey:HUDRowFrame];

        self.frameCount = 0;
        self.fpsWindowStart = now;
    }
}

- (void)statsTick:(NSTimer *)timer {
    [self applyPreferences];
    if (!self.displayLink) return;
    [self updateStats];
    [self publishAppSample];
    [self pushGraphSamples];
}

- (void)updateStats {
    if (!self.root) return;

    HUDSystemSampler *sampler = [HUDSystemSampler sharedSampler];
    double cpu = NAN;
    double temperature = NAN;

    if (HUDIsSpringBoard()) {
        cpu = [sampler systemCPUPercent];
        temperature = [sampler systemTemperature];
    } else {
        NSDictionary *sample = HUDPreferencesObjectInDomain(HUD_RUNTIME_DOMAIN, @"sample");
        if ([sample isKindOfClass:[NSDictionary class]]) {
            double timestamp = [sample[@"ts"] doubleValue];
            double age = CFAbsoluteTimeGetCurrent() - timestamp;
            if (age >= 0.0 && age < 3.0) {
                cpu = [sample[@"cpu"] doubleValue];
                if (cpu < 0.0) cpu = NAN;
                double value = [sample[@"temp"] doubleValue];
                if (value > 0.0) temperature = value;
            }
        }
        if (isnan(cpu)) cpu = [sampler systemCPUPercent];
        if (isnan(temperature)) temperature = [sampler systemTemperature];
    }

    self.lastCPUPercent = cpu;

    double memory = [sampler processMemoryMB];
    self.lastMemoryMB = memory;

    UIDevice *device = [UIDevice currentDevice];
    device.batteryMonitoringEnabled = YES;
    float level = device.batteryLevel;
    NSString *battery = level < 0.0f
        ? @"--"
        : [NSString stringWithFormat:@"%.0f%%", level * 100.0f];
    if (device.batteryState == UIDeviceBatteryStateCharging) {
        battery = [battery stringByAppendingString:@" +"];
    }

    NSString *thermal = @"OK";
    switch ([NSProcessInfo processInfo].thermalState) {
        case NSProcessInfoThermalStateNominal:  thermal = @"OK"; break;
        case NSProcessInfoThermalStateFair:     thermal = @"Fair"; break;
        case NSProcessInfoThermalStateSerious:  thermal = @"Hot"; break;
        case NSProcessInfoThermalStateCritical: thermal = @"Crit"; break;
    }

    [self.root setValue:HUDPercentText(cpu) forKey:HUDRowCPU];
    [self.root setValue:HUDTemperatureText(temperature) forKey:HUDRowTemp];
    [self.root setValue:HUDMemoryText(memory) forKey:HUDRowRAM];
    [self.root setValue:thermal forKey:HUDRowThermal];
    [self.root setValue:battery forKey:HUDRowBattery];
}

- (void)pushGraphSamples {
    [self.root pushGraphSample:self.lastFPS forKey:HUDRowFPS];
    [self.root pushGraphSample:self.lastFrameTimeMS forKey:HUDRowFrame];
    [self.root pushGraphSample:self.lastCPUPercent forKey:HUDRowCPU];
    [self.root pushGraphSample:self.lastMemoryMB forKey:HUDRowRAM];
}

- (void)publishAppSample {
    if (HUDIsSpringBoard()) return;
    if (self.lastFPS <= 0.0) return;

    NSDictionary *sample = @{
        @"fps": @(self.lastFPS),
        @"frame": @(self.lastFrameTimeMS),
        @"ram": @(self.lastMemoryMB),
        @"ts": @(CFAbsoluteTimeGetCurrent()),
    };
    HUDSetPreferenceInDomain(HUD_RUNTIME_DOMAIN, @"appSample", sample);
}

@end

#pragma mark - Entry point

static void PulsePreloadPreferenceBundle(void) {
    if (![[NSBundle mainBundle].bundleIdentifier isEqualToString:@"com.apple.Preferences"]) return;

    NSArray<NSString *> *paths = @[
        @"/var/jb/Library/PreferenceBundles/PulsePrefs.bundle",
        @"/Library/PreferenceBundles/PulsePrefs.bundle",
    ];
    for (NSString *path in paths) {
        NSError *error = nil;
        BOOL loaded = [[NSBundle bundleWithPath:path] loadAndReturnError:&error];
        if (loaded) break;
    }
}

__attribute__((constructor))
static void PulseInitialize(void) {
    NSString *identifier = [NSBundle mainBundle].bundleIdentifier.lowercaseString;
    if ([identifier containsString:@"sileo"]) return;

    PulsePreloadPreferenceBundle();

    if (HUDIsSpringBoard()) {
        HUDSpringBoardInitialize();
    }

    dispatch_async(dispatch_get_main_queue(), ^{
        [[HUDManager sharedManager] start];
    });
}
