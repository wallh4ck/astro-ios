#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <objc/runtime.h>

#import "HUDCommon.h"

@interface CCUIToggleModule : NSObject
- (void)refreshState;
- (BOOL)isSelected;
- (void)setSelected:(BOOL)selected;
- (UIViewController *)contentViewControllerForContext:(id)context;
@end

static NSArray<NSDictionary *> *PulseCCBlockItems(void) {
    return @[
        @{@"key": @"showFPS",       @"title": @"FPS"},
        @{@"key": @"showFrameTime", @"title": @"Кадр"},
        @{@"key": @"showCPU",       @"title": @"CPU"},
        @{@"key": @"showTemp",      @"title": @"Темп."},
        @{@"key": @"showRAM",       @"title": @"Память"},
        @{@"key": @"showThermal",   @"title": @"Термо"},
        @{@"key": @"showBattery",   @"title": @"Батарея"},
    ];
}

static NSArray<NSDictionary *> *PulseCCGraphItems(void) {
    return @[
        @{@"key": @"graphFPS",       @"title": @"FPS"},
        @{@"key": @"graphCPU",       @"title": @"CPU"},
        @{@"key": @"graphRAM",       @"title": @"Память"},
        @{@"key": @"graphFrameTime", @"title": @"Кадр"},
    ];
}

static NSArray<NSString *> *PulseCCPositionValues(void) {
    return @[@"topLeft", @"topRight", @"bottomLeft",
             @"bottomRight", @"topCenter", @"bottomCenter"];
}

static NSArray<NSString *> *PulseCCPositionTitles(void) {
    return @[@"\u2196", @"\u2197", @"\u2199", @"\u2198", @"\u2191", @"\u2193"];
}

#pragma mark - Panel

@interface PulseCCController : UIViewController
@property (nonatomic, weak) CCUIToggleModule *module;
@property (nonatomic, strong) NSMutableDictionary<NSString *, UISwitch *> *switches;
@property (nonatomic, strong) UISegmentedControl *positionControl;
@end

@implementation PulseCCController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    self.view.backgroundColor = UIColor.clearColor;
    self.switches = [NSMutableDictionary dictionary];
    [self buildInterface];
    [self applyPreferences];
}

- (UILabel *)sectionLabel:(NSString *)title {
    UILabel *label = [[UILabel alloc] initWithFrame:CGRectZero];
    label.font = [UIFont systemFontOfSize:10.5 weight:UIFontWeightSemibold];
    label.textColor = UIColor.secondaryLabelColor;
    label.text = title.uppercaseString;
    return label;
}

- (UIView *)switchRowWithTitle:(NSString *)title
                           key:(NSString *)key
                      fallback:(BOOL)fallback {
    UIView *row = [[UIView alloc] initWithFrame:CGRectZero];

    UILabel *label = [[UILabel alloc] initWithFrame:CGRectZero];
    label.translatesAutoresizingMaskIntoConstraints = NO;
    label.text = title;
    label.font = [UIFont systemFontOfSize:13.0];
    label.textColor = UIColor.labelColor;
    label.adjustsFontSizeToFitWidth = YES;
    label.minimumScaleFactor = 0.8;

    UISwitch *toggle = [[UISwitch alloc] initWithFrame:CGRectZero];
    toggle.translatesAutoresizingMaskIntoConstraints = NO;
    toggle.on = HUDBoolPreference(key, fallback);
    toggle.accessibilityIdentifier = key;
    toggle.transform = CGAffineTransformMakeScale(0.85, 0.85);
    [toggle addTarget:self
               action:@selector(toggleChanged:)
     forControlEvents:UIControlEventValueChanged];
    self.switches[key] = toggle;

    [row addSubview:label];
    [row addSubview:toggle];

    [NSLayoutConstraint activateConstraints:@[
        [row.heightAnchor constraintEqualToConstant:32.0],
        [label.leadingAnchor constraintEqualToAnchor:row.leadingAnchor],
        [label.centerYAnchor constraintEqualToAnchor:row.centerYAnchor],
        [label.trailingAnchor constraintLessThanOrEqualToAnchor:toggle.leadingAnchor constant:-6.0],
        [toggle.trailingAnchor constraintEqualToAnchor:row.trailingAnchor],
        [toggle.centerYAnchor constraintEqualToAnchor:row.centerYAnchor],
    ]];

    return row;
}

- (UIView *)gridWithItems:(NSArray<NSDictionary *> *)items fallback:(BOOL)fallback {
    UIStackView *grid = [[UIStackView alloc] initWithFrame:CGRectZero];
    grid.axis = UILayoutConstraintAxisVertical;
    grid.alignment = UIStackViewAlignmentFill;
    grid.distribution = UIStackViewDistributionFillEqually;
    grid.spacing = 4.0;

    for (NSUInteger index = 0; index < items.count; index += 2) {
        UIStackView *row = [[UIStackView alloc] initWithFrame:CGRectZero];
        row.axis = UILayoutConstraintAxisHorizontal;
        row.alignment = UIStackViewAlignmentFill;
        row.distribution = UIStackViewDistributionFillEqually;
        row.spacing = 8.0;

        NSDictionary *first = items[index];
        [row addArrangedSubview:[self switchRowWithTitle:first[@"title"]
                                                     key:first[@"key"]
                                                fallback:fallback]];

        if (index + 1 < items.count) {
            NSDictionary *second = items[index + 1];
            [row addArrangedSubview:[self switchRowWithTitle:second[@"title"]
                                                         key:second[@"key"]
                                                    fallback:fallback]];
        } else {
            [row addArrangedSubview:[[UIView alloc] initWithFrame:CGRectZero]];
        }

        [grid addArrangedSubview:row];
    }

    return grid;
}

- (void)buildInterface {
    UIControl *dim = [[UIControl alloc] initWithFrame:CGRectZero];
    dim.translatesAutoresizingMaskIntoConstraints = NO;
    dim.backgroundColor = [UIColor colorWithWhite:0.0 alpha:0.35];
    [dim addTarget:self action:@selector(dismiss) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:dim];

    UIVisualEffectView *card = [[UIVisualEffectView alloc] initWithEffect:
        [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemChromeMaterialDark]];
    card.translatesAutoresizingMaskIntoConstraints = NO;
    card.layer.cornerRadius = 20.0;
    card.layer.masksToBounds = YES;
    [self.view addSubview:card];

    UIStackView *content = [[UIStackView alloc] initWithFrame:CGRectZero];
    content.translatesAutoresizingMaskIntoConstraints = NO;
    content.axis = UILayoutConstraintAxisVertical;
    content.alignment = UIStackViewAlignmentFill;
    content.spacing = 6.0;
    [card.contentView addSubview:content];

    UILabel *title = [[UILabel alloc] initWithFrame:CGRectZero];
    title.font = [UIFont systemFontOfSize:17.0 weight:UIFontWeightBold];
    title.text = @"Pulse";
    [content addArrangedSubview:title];

    [content addArrangedSubview:[self switchRowWithTitle:@"Показывать оверлей"
                                                     key:@"enabled"
                                                fallback:NO]];

    [content addArrangedSubview:[self sectionLabel:@"Позиция"]];
    self.positionControl = [[UISegmentedControl alloc] initWithItems:PulseCCPositionTitles()];
    [self.positionControl addTarget:self
                            action:@selector(positionChanged:)
                  forControlEvents:UIControlEventValueChanged];
    [self.positionControl.heightAnchor constraintEqualToConstant:32.0].active = YES;
    [content addArrangedSubview:self.positionControl];

    [content addArrangedSubview:[self sectionLabel:@"Блоки статистики"]];
    [content addArrangedSubview:[self gridWithItems:PulseCCBlockItems() fallback:YES]];

    [content addArrangedSubview:[self sectionLabel:@"Графики"]];
    [content addArrangedSubview:[self gridWithItems:PulseCCGraphItems() fallback:NO]];

    UIButton *done = [UIButton buttonWithType:UIButtonTypeSystem];
    [done setTitle:@"Готово" forState:UIControlStateNormal];
    done.titleLabel.font = [UIFont systemFontOfSize:15.0 weight:UIFontWeightSemibold];
    [done.heightAnchor constraintEqualToConstant:36.0].active = YES;
    [done addTarget:self action:@selector(dismiss) forControlEvents:UIControlEventTouchUpInside];
    [content addArrangedSubview:done];

    [NSLayoutConstraint activateConstraints:@[
        [dim.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [dim.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [dim.topAnchor constraintEqualToAnchor:self.view.topAnchor],
        [dim.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],

        [card.centerXAnchor constraintEqualToAnchor:self.view.centerXAnchor],
        [card.centerYAnchor constraintEqualToAnchor:self.view.centerYAnchor],
        [card.widthAnchor constraintEqualToConstant:320.0],

        [content.leadingAnchor constraintEqualToAnchor:card.contentView.leadingAnchor constant:16.0],
        [content.trailingAnchor constraintEqualToAnchor:card.contentView.trailingAnchor constant:-16.0],
        [content.topAnchor constraintEqualToAnchor:card.contentView.topAnchor constant:16.0],
        [content.bottomAnchor constraintEqualToAnchor:card.contentView.bottomAnchor constant:-16.0],
    ]];
}

- (void)applyPreferences {
    for (NSString *key in self.switches) {
        BOOL fallback = [key hasPrefix:@"graph"] ? NO : YES;
        if ([key isEqualToString:@"enabled"]) fallback = NO;
        self.switches[key].on = HUDBoolPreference(key, fallback);
    }

    NSUInteger index = [PulseCCPositionValues()
        indexOfObject:HUDStringPreference(@"position", @"topLeft")];
    self.positionControl.selectedSegmentIndex = index == NSNotFound ? 0 : (NSInteger)index;
}

- (void)toggleChanged:(UISwitch *)toggle {
    NSString *key = toggle.accessibilityIdentifier;
    if (key.length == 0) return;

    HUDSetPreference(key, @(toggle.on));
    HUDPostNotification(HUD_NOTIFY_CHANGED);

    if ([self.module respondsToSelector:@selector(refreshState)]) {
        [self.module refreshState];
    }
}

- (void)positionChanged:(UISegmentedControl *)control {
    NSInteger index = control.selectedSegmentIndex;
    NSArray<NSString *> *values = PulseCCPositionValues();
    if (index < 0 || index >= (NSInteger)values.count) return;

    HUDSetPreference(@"position", values[index]);
    HUDPostNotification(HUD_NOTIFY_CHANGED);
}

- (void)dismiss {
    [self dismissViewControllerAnimated:YES completion:nil];
}

@end

#pragma mark - Gesture

@interface PulseLongPressGestureRecognizer : UILongPressGestureRecognizer
@end

@implementation PulseLongPressGestureRecognizer
@end

#pragma mark - Module

@interface PulseCCModule : CCUIToggleModule
@end

@implementation PulseCCModule

- (UIViewController *)contentViewControllerForContext:(id)context {
    UIViewController *controller = [super contentViewControllerForContext:context];
    [self attachLongPressTo:controller];
    return controller;
}

- (void)attachLongPressTo:(UIViewController *)controller {
    if (!controller) return;

    UIView *view = controller.view;
    if (!view) return;

    for (UIGestureRecognizer *gesture in view.gestureRecognizers) {
        if ([gesture isKindOfClass:[PulseLongPressGestureRecognizer class]]) {
            return;
        }
    }

    PulseLongPressGestureRecognizer *press =
        [[PulseLongPressGestureRecognizer alloc] initWithTarget:self
                                                         action:@selector(handleLongPress:)];
    press.minimumPressDuration = 0.55;
    press.cancelsTouchesInView = NO;
    [view addGestureRecognizer:press];
}

- (void)handleLongPress:(PulseLongPressGestureRecognizer *)gesture {
    if (gesture.state != UIGestureRecognizerStateBegan) return;

    UIViewController *presenter = nil;
    UIResponder *responder = gesture.view;
    while (responder) {
        if ([responder isKindOfClass:[UIViewController class]]) {
            presenter = (UIViewController *)responder;
            break;
        }
        responder = responder.nextResponder;
    }

    if (!presenter || presenter.presentedViewController) return;

    PulseCCController *panel = [[PulseCCController alloc] init];
    panel.module = self;
    panel.modalPresentationStyle = UIModalPresentationOverFullScreen;
    panel.modalTransitionStyle = UIModalTransitionStyleCrossDissolve;
    [presenter presentViewController:panel animated:YES completion:nil];
}

- (UIImage *)iconGlyph {
    UIImageSymbolConfiguration *configuration =
        [UIImageSymbolConfiguration configurationWithPointSize:24
                                                        weight:UIImageSymbolWeightMedium];
    UIImage *image = [UIImage systemImageNamed:@"speedometer"
                             withConfiguration:configuration];
    return [image imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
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
