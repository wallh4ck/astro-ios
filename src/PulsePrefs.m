#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

#import "HUDCommon.h"

@interface PSViewController : UIViewController
@end

static NSArray<NSString *> *PulsePositionValues(void) {
    return @[@"topLeft", @"topRight", @"bottomLeft",
             @"bottomRight", @"topCenter", @"bottomCenter"];
}

static NSArray<NSString *> *PulsePositionTitles(void) {
    return @[@"Слева сверху", @"Справа сверху", @"Слева снизу",
             @"Справа снизу", @"Центр сверху", @"Центр снизу"];
}

static NSArray<NSString *> *PulseThemeValues(void) {
    return @[@"neon", @"cyberpunk", @"ice", @"sunset", @"mono", @"matrix"];
}

static NSArray<NSString *> *PulseThemeTitles(void) {
    return @[@"Neon Green", @"Cyberpunk", @"Ice Blue",
             @"Sunset", @"Monochrome", @"Matrix"];
}

static NSString *PulseTitleForValue(NSArray<NSString *> *values,
                                    NSArray<NSString *> *titles,
                                    NSString *value,
                                    NSString *fallback) {
    NSUInteger index = [values indexOfObject:value ?: @""];
    if (index == NSNotFound) return fallback;
    return titles[index];
}

static NSArray<NSDictionary *> *PulseBlockItems(BOOL widget) {
    NSString *prefix = widget ? @"widget" : @"";
    return @[
        @{@"key": [prefix stringByAppendingString:@"showFPS"],       @"title": @"FPS"},
        @{@"key": [prefix stringByAppendingString:@"showFrameTime"], @"title": @"Время кадра"},
        @{@"key": [prefix stringByAppendingString:@"showCPU"],       @"title": @"Загрузка CPU"},
        @{@"key": [prefix stringByAppendingString:@"showTemp"],      @"title": @"Температура"},
        @{@"key": [prefix stringByAppendingString:@"showRAM"],       @"title": @"Память приложения"},
        @{@"key": [prefix stringByAppendingString:@"showThermal"],   @"title": @"Термостатус"},
        @{@"key": [prefix stringByAppendingString:@"showBattery"],   @"title": @"Батарея"},
    ];
}

static NSArray<NSString *> *PulseGraphKeys(void) {
    return @[@"graphFPS", @"graphCPU", @"graphRAM", @"graphFrameTime"];
}

static NSArray<NSString *> *PulseGraphTitles(void) {
    return @[@"FPS", @"CPU", @"Память", @"Время кадра"];
}

#pragma mark - Slider cell

@interface PulseSliderCell : UITableViewCell
@property (nonatomic, strong) UILabel *nameLabel;
@property (nonatomic, strong) UILabel *valueLabel;
@property (nonatomic, strong) UISlider *slider;
- (void)setScaleValue:(double)value;
@end

@implementation PulseSliderCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style
               reuseIdentifier:(NSString *)reuseIdentifier {
    self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
    if (!self) return nil;

    self.selectionStyle = UITableViewCellSelectionStyleNone;

    _nameLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _nameLabel.translatesAutoresizingMaskIntoConstraints = NO;
    _nameLabel.text = @"Масштаб";
    _nameLabel.font = [UIFont systemFontOfSize:17.0];

    _valueLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _valueLabel.translatesAutoresizingMaskIntoConstraints = NO;
    _valueLabel.font = [UIFont monospacedDigitSystemFontOfSize:15.0
                                                        weight:UIFontWeightRegular];
    _valueLabel.textColor = UIColor.secondaryLabelColor;
    _valueLabel.textAlignment = NSTextAlignmentRight;

    _slider = [[UISlider alloc] initWithFrame:CGRectZero];
    _slider.translatesAutoresizingMaskIntoConstraints = NO;
    _slider.minimumValue = 0.6;
    _slider.maximumValue = 2.0;

    [self.contentView addSubview:_nameLabel];
    [self.contentView addSubview:_valueLabel];
    [self.contentView addSubview:_slider];

    [NSLayoutConstraint activateConstraints:@[
        [_nameLabel.leadingAnchor constraintEqualToAnchor:self.contentView.leadingAnchor constant:16.0],
        [_nameLabel.topAnchor constraintEqualToAnchor:self.contentView.topAnchor constant:10.0],

        [_valueLabel.trailingAnchor constraintEqualToAnchor:self.contentView.trailingAnchor constant:-16.0],
        [_valueLabel.centerYAnchor constraintEqualToAnchor:_nameLabel.centerYAnchor],
        [_valueLabel.leadingAnchor constraintGreaterThanOrEqualToAnchor:_nameLabel.trailingAnchor constant:8.0],

        [_slider.leadingAnchor constraintEqualToAnchor:self.contentView.leadingAnchor constant:16.0],
        [_slider.trailingAnchor constraintEqualToAnchor:self.contentView.trailingAnchor constant:-16.0],
        [_slider.topAnchor constraintEqualToAnchor:_nameLabel.bottomAnchor constant:6.0],
        [_slider.bottomAnchor constraintEqualToAnchor:self.contentView.bottomAnchor constant:-8.0],
    ]];

    return self;
}

- (void)setScaleValue:(double)value {
    self.slider.value = (float)value;
    self.valueLabel.text = [NSString stringWithFormat:@"%.2f×", value];
}

@end

#pragma mark - Choice controller

@interface PulseChoiceController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, copy) NSString *preferenceKey;
@property (nonatomic, strong) NSArray<NSString *> *values;
@property (nonatomic, strong) NSArray<NSString *> *titles;
@property (nonatomic, copy) NSString *selectedValue;
@property (nonatomic, strong) UITableView *tableView;
@end

@implementation PulseChoiceController

- (void)loadView {
    UITableView *tableView = [[UITableView alloc] initWithFrame:CGRectZero
                                                          style:UITableViewStyleInsetGrouped];
    tableView.dataSource = self;
    tableView.delegate = self;
    self.tableView = tableView;
    self.view = tableView;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.tableView.backgroundColor = UIColor.systemGroupedBackgroundColor;
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return 1;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.values.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView
         cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    static NSString *identifier = @"ChoiceCell";
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:identifier];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault
                                      reuseIdentifier:identifier];
    }

    NSString *value = self.values[indexPath.row];
    cell.textLabel.text = self.titles[indexPath.row];
    cell.accessoryType = [value isEqualToString:self.selectedValue]
        ? UITableViewCellAccessoryCheckmark
        : UITableViewCellAccessoryNone;

    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    NSString *value = self.values[indexPath.row];
    HUDSetPreference(self.preferenceKey, value);
    HUDPostNotification(HUD_NOTIFY_CHANGED);
    [self.navigationController popViewControllerAnimated:YES];
}

@end

#pragma mark - Options controller

@interface PulseOptionsController : PSViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, assign) BOOL widgetMode;
@property (nonatomic, strong) UITableView *tableView;
@property (nonatomic, strong) NSArray<NSDictionary *> *blockItems;
@end

@implementation PulseOptionsController

- (void)loadView {
    UITableView *tableView = [[UITableView alloc] initWithFrame:CGRectZero
                                                          style:UITableViewStyleInsetGrouped];
    tableView.dataSource = self;
    tableView.delegate = self;
    self.tableView = tableView;
    self.view = tableView;
}

- (void)viewDidLoad {
    [super viewDidLoad];

    self.title = self.widgetMode ? @"Виджет" : @"Оверлей";
    self.blockItems = PulseBlockItems(self.widgetMode);
    self.tableView.backgroundColor = UIColor.systemGroupedBackgroundColor;

    [self.tableView registerClass:[PulseSliderCell class]
           forCellReuseIdentifier:@"SliderCell"];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self.tableView reloadData];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return self.widgetMode ? 2 : 5;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    if (self.widgetMode) {
        return section == 0 ? self.blockItems.count : 1;
    }
    switch (section) {
        case 0: return 1;
        case 1: return self.blockItems.count;
        case 2: return 2;
        case 3: return 1;
        case 4: return PulseGraphKeys().count;
    }
    return 0;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    if (self.widgetMode) {
        return section == 0 ? @"Блоки виджета" : @"Цветовая схема";
    }
    switch (section) {
        case 0: return @"Основное";
        case 1: return @"Блоки статистики";
        case 2: return @"Позиция и масштаб";
        case 3: return @"Цветовая схема";
        case 4: return @"Графики";
    }
    return nil;
}

- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section {
    if (self.widgetMode) {
        if (section != 1) return nil;
        return @"Добавьте модуль «Pulse» в Пункт управления: "
                "Настройки → Пункт управления. "
                "Блоки и тема виджета настраиваются отдельно от оверлея.";
    }
    if (section == 4) {
        return @"Графики показывают последние 30 секунд.";
    }
    if (section != 0) return nil;
    return @"Включение и выключение — кнопка «Pulse» в Пункте управления. "
            "Если её нет, добавьте: Настройки → Пункт управления. "
            "Изменения применяются без перезапуска приложений.";
}

- (UITableViewCell *)switchCellForTableView:(UITableView *)tableView
                                     title:(NSString *)title
                                    isOn:(BOOL)isOn
                                       tag:(NSInteger)tag {
    static NSString *identifier = @"SwitchCell";
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:identifier];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault
                                      reuseIdentifier:identifier];
        UISwitch *toggle = [[UISwitch alloc] initWithFrame:CGRectZero];
        [toggle addTarget:self
                   action:@selector(toggleChanged:)
         forControlEvents:UIControlEventValueChanged];
        cell.accessoryView = toggle;
    }

    cell.textLabel.text = title;
    UISwitch *toggle = (UISwitch *)cell.accessoryView;
    toggle.tag = tag;
    toggle.on = isOn;
    return cell;
}

- (UITableViewCell *)buttonCellForTableView:(UITableView *)tableView
                                      title:(NSString *)title
                                     detail:(NSString *)detail {
    static NSString *identifier = @"ButtonCell";
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:identifier];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1
                                      reuseIdentifier:identifier];
    }
    cell.textLabel.text = title;
    cell.detailTextLabel.text = detail;
    cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
    return cell;
}

- (UITableViewCell *)tableView:(UITableView *)tableView
         cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    if (self.widgetMode) {
        if (indexPath.section == 0) {
            NSDictionary *item = self.blockItems[indexPath.row];
            BOOL enabled = HUDBoolPreference(item[@"key"], YES);
            return [self switchCellForTableView:tableView
                                          title:item[@"title"]
                                           isOn:enabled
                                            tag:indexPath.row];
        }

        NSString *value = HUDStringPreference(@"widgetTheme", @"neon");
        NSString *title = PulseTitleForValue(PulseThemeValues(),
                                             PulseThemeTitles(),
                                             value, @"Neon Green");
        return [self buttonCellForTableView:tableView
                                      title:@"Цветовая схема"
                                     detail:title];
    }

    if (indexPath.section == 0) {
        BOOL enabled = HUDBoolPreference(@"enabled", NO);
        return [self switchCellForTableView:tableView
                                      title:@"Показывать оверлей"
                                       isOn:enabled
                                        tag:0];
    }

    if (indexPath.section == 1) {
        NSDictionary *item = self.blockItems[indexPath.row];
        BOOL enabled = HUDBoolPreference(item[@"key"], YES);
        return [self switchCellForTableView:tableView
                                      title:item[@"title"]
                                       isOn:enabled
                                        tag:indexPath.row + 1];
    }

    if (indexPath.section == 2 && indexPath.row == 0) {
        NSString *value = HUDStringPreference(@"position", @"topLeft");
        NSString *title = PulseTitleForValue(PulsePositionValues(),
                                             PulsePositionTitles(),
                                             value, @"Слева сверху");
        return [self buttonCellForTableView:tableView
                                      title:@"Позиция оверлея"
                                     detail:title];
    }

    if (indexPath.section == 2 && indexPath.row == 1) {
        PulseSliderCell *cell = [tableView dequeueReusableCellWithIdentifier:@"SliderCell"
                                                                forIndexPath:indexPath];
        double scale = HUDDoublePreference(@"scale", 1.0);
        if (scale < 0.6) scale = 0.6;
        if (scale > 2.0) scale = 2.0;
        [cell setScaleValue:scale];
        [cell.slider removeTarget:nil
                           action:NULL
                 forControlEvents:UIControlEventValueChanged];
        [cell.slider addTarget:self
                        action:@selector(scaleChanged:)
              forControlEvents:UIControlEventValueChanged];
        return cell;
    }

    if (indexPath.section == 4) {
        NSArray<NSString *> *keys = PulseGraphKeys();
        NSString *key = keys[indexPath.row];
        BOOL enabled = HUDBoolPreference(key, NO);
        return [self switchCellForTableView:tableView
                                      title:PulseGraphTitles()[indexPath.row]
                                       isOn:enabled
                                        tag:100 + indexPath.row];
    }

    NSString *value = HUDStringPreference(@"theme", @"neon");
    NSString *title = PulseTitleForValue(PulseThemeValues(),
                                         PulseThemeTitles(),
                                         value, @"Neon Green");
    return [self buttonCellForTableView:tableView
                                  title:@"Цветовая схема"
                                 detail:title];
}

- (void)toggleChanged:(UISwitch *)toggle {
    if (toggle.tag >= 100) {
        NSArray<NSString *> *keys = PulseGraphKeys();
        NSInteger index = toggle.tag - 100;
        if (index >= 0 && index < (NSInteger)keys.count) {
            HUDSetPreference(keys[index], @(toggle.on));
        }
        HUDPostNotification(HUD_NOTIFY_CHANGED);
        return;
    }

    if (self.widgetMode) {
        NSInteger index = toggle.tag;
        if (index >= 0 && index < (NSInteger)self.blockItems.count) {
            HUDSetPreference(self.blockItems[index][@"key"], @(toggle.on));
        }
    } else if (toggle.tag == 0) {
        HUDSetPreference(@"enabled", @(toggle.on));
    } else {
        NSInteger index = toggle.tag - 1;
        if (index >= 0 && index < (NSInteger)self.blockItems.count) {
            HUDSetPreference(self.blockItems[index][@"key"], @(toggle.on));
        }
    }
    HUDPostNotification(HUD_NOTIFY_CHANGED);
}

- (void)scaleChanged:(UISlider *)slider {
    HUDSetPreference(@"scale", @(slider.value));
    HUDPostNotification(HUD_NOTIFY_CHANGED);

    PulseSliderCell *cell = (PulseSliderCell *)[self.tableView
        cellForRowAtIndexPath:[NSIndexPath indexPathForRow:1 inSection:2]];
    if ([cell isKindOfClass:[PulseSliderCell class]]) {
        cell.valueLabel.text = [NSString stringWithFormat:@"%.2f×", slider.value];
    }
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];

    if (self.widgetMode) {
        if (indexPath.section == 1) {
            PulseChoiceController *choice = [[PulseChoiceController alloc] init];
            choice.title = @"Цветовая схема виджета";
            choice.preferenceKey = @"widgetTheme";
            choice.values = PulseThemeValues();
            choice.titles = PulseThemeTitles();
            choice.selectedValue = HUDStringPreference(@"widgetTheme", @"neon");
            [self.navigationController pushViewController:choice animated:YES];
        }
        return;
    }

    if (indexPath.section == 2 && indexPath.row == 0) {
        PulseChoiceController *choice = [[PulseChoiceController alloc] init];
        choice.title = @"Позиция оверлея";
        choice.preferenceKey = @"position";
        choice.values = PulsePositionValues();
        choice.titles = PulsePositionTitles();
        choice.selectedValue = HUDStringPreference(@"position", @"topLeft");
        [self.navigationController pushViewController:choice animated:YES];
        return;
    }

    if (indexPath.section == 3) {
        PulseChoiceController *choice = [[PulseChoiceController alloc] init];
        choice.title = @"Цветовая схема";
        choice.preferenceKey = @"theme";
        choice.values = PulseThemeValues();
        choice.titles = PulseThemeTitles();
        choice.selectedValue = HUDStringPreference(@"theme", @"neon");
        [self.navigationController pushViewController:choice animated:YES];
    }
}

@end

#pragma mark - Root settings controller

@interface PulseSettingsController : PSViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) UITableView *tableView;
@end

@implementation PulseSettingsController

- (void)loadView {
    UITableView *tableView = [[UITableView alloc] initWithFrame:CGRectZero
                                                          style:UITableViewStyleInsetGrouped];
    tableView.dataSource = self;
    tableView.delegate = self;
    self.tableView = tableView;
    self.view = tableView;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Pulse";
    self.tableView.backgroundColor = UIColor.systemGroupedBackgroundColor;
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self.tableView reloadData];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return 1;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return 2;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    return @"Режимы";
}

- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section {
    return @"Кнопка «Pulse» в Пункте управления включает оверлей. "
            "Виджет «Pulse» — отдельный модуль 3×2 в Пункте управления.";
}

- (UITableViewCell *)tableView:(UITableView *)tableView
         cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    static NSString *identifier = @"ModeCell";
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:identifier];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1
                                      reuseIdentifier:identifier];
    }

    cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;

    if (indexPath.row == 0) {
        cell.textLabel.text = @"Оверлей";
        cell.detailTextLabel.text = HUDBoolPreference(@"enabled", NO)
            ? @"Включён"
            : @"Выключен";
    } else {
        NSString *theme = HUDStringPreference(@"widgetTheme", @"neon");
        cell.textLabel.text = @"Виджет";
        cell.detailTextLabel.text = PulseTitleForValue(PulseThemeValues(),
                                                       PulseThemeTitles(),
                                                       theme, @"Neon Green");
    }

    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];

    PulseOptionsController *options = [[PulseOptionsController alloc] init];
    options.widgetMode = (indexPath.row == 1);
    [self.navigationController pushViewController:options animated:YES];
}

@end
