#import <UIKit/UIKit.h>
#include <deque>
#include <mutex>

// Touches outside the panel continue to the game window. UIKit renders text at the window's
// native scale independently of Godot's viewport resolution and render scale.
namespace {
std::mutex commandLock;
std::deque<int> commands;
void sendCommand(int cmd) {
    std::lock_guard<std::mutex> guard(commandLock);
    if (commands.size() < 16) commands.push_back(cmd);
}
UIColor *gold() { return [UIColor colorWithRed:.97 green:.82 blue:.53 alpha:1]; }
UIColor *surface() { return [UIColor colorWithRed:.10 green:.105 blue:.12 alpha:.97]; }
NSString *stringValue(id value) { return [value isKindOfClass:NSString.class] ? value : @""; }
CGFloat clampValue(CGFloat x, CGFloat lo, CGFloat hi) { return MAX(lo, MIN(hi, x)); }
}

extern UIView *advisor_settings_view();
void advisor_close_form() { sendCommand(4); }

@interface SATouchOverlay : UIView
@property NSDictionary *state;
@property UIView *card, *form;
@property UIButton *chip, *more, *hideButton, *settingsButton, *autoButton;
@property BOOL controlsOpen;
@property UILabel *titleLabel;
@property UIScrollView *scroll;
@property UIStackView *lines;
@property BOOL onRight, large;
@property CGFloat fraction;
@property CGPoint dragStart;
@end

@implementation SATouchOverlay
- (BOOL)pointInside:(CGPoint)p withEvent:(UIEvent *)event {
    UIView *active = !self.form.hidden ? self.form : (self.chip.hidden ? self.card : self.chip);
    return !active.hidden && CGRectContainsPoint(active.frame, p);
}
- (UILabel *)label:(NSString *)text size:(CGFloat)size bold:(BOOL)bold {
    UILabel *l = [UILabel new];
    l.font = [UIFont systemFontOfSize:size weight:bold ? UIFontWeightSemibold : UIFontWeightRegular];
    l.textColor = UIColor.whiteColor;
    l.text = text;
    l.numberOfLines = 0;
    return l;
}
- (UIButton *)button:(NSString *)symbol action:(SEL)action {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
    [button setImage:[UIImage systemImageNamed:symbol] forState:UIControlStateNormal];
    button.tintColor = gold();
    if (action) [button addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
    return button;
}
- (void)addPan:(UIView *)target {
    target.userInteractionEnabled = YES;
    [target addGestureRecognizer:[[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(drag:)]];
}
- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self = [super initWithFrame:frame])) return nil;
    self.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    NSUserDefaults *prefs = NSUserDefaults.standardUserDefaults;
    self.onRight = ![prefs boolForKey:@"SpireAdvisorDockLeft"];
    self.fraction = [prefs objectForKey:@"SpireAdvisorDockY"] ? [prefs doubleForKey:@"SpireAdvisorDockY"] : .17;
    self.large = [prefs boolForKey:@"SpireAdvisorLargeText"];
    self.card = [UIView new]; self.card.backgroundColor = surface();
    self.card.layer.cornerRadius = 14; self.card.layer.cornerCurve = kCACornerCurveContinuous;
    self.card.layer.borderColor = [gold() colorWithAlphaComponent:.55].CGColor;
    self.card.layer.borderWidth = 1; self.card.clipsToBounds = YES;
    [self addSubview:self.card];
    self.titleLabel = [self label:@"SpireAdvisor" size:17 bold:YES];
    self.titleLabel.textColor = gold(); self.titleLabel.numberOfLines = 1;
    [self.card addSubview:self.titleLabel]; [self addPan:self.titleLabel];
    self.more = [self button:@"slider.horizontal.3" action:@selector(controls)];
    self.more.accessibilityIdentifier = @"advisor.more"; [self.card addSubview:self.more];
    self.hideButton = [self button:@"minus.circle" action:@selector(toggle)];
    self.hideButton.accessibilityIdentifier = @"advisor.hide"; [self.card addSubview:self.hideButton];
    self.settingsButton = [self actionButton:4];
    self.settingsButton.accessibilityIdentifier = @"advisor.settings";
    self.autoButton = [self actionButton:6];
    self.autoButton.accessibilityIdentifier = @"advisor.auto";
    [self.card addSubview:self.settingsButton]; [self.card addSubview:self.autoButton];
    self.scroll = [UIScrollView new]; [self.card addSubview:self.scroll];
    self.lines = [UIStackView new]; self.lines.axis = UILayoutConstraintAxisVertical; self.lines.spacing = 5;
    [self.scroll addSubview:self.lines];
    self.chip = [UIButton buttonWithType:UIButtonTypeSystem]; [self.chip setTitle:@"AI" forState:UIControlStateNormal];
    self.chip.accessibilityIdentifier = @"advisor.reopen";
    self.chip.titleLabel.font = [UIFont systemFontOfSize:16 weight:UIFontWeightBold];
    [self.chip setTitleColor:gold() forState:UIControlStateNormal]; self.chip.backgroundColor = surface();
    self.chip.layer.cornerRadius = 12; self.chip.layer.borderWidth = 1;
    self.chip.layer.borderColor = self.card.layer.borderColor;
    [self.chip addTarget:self action:@selector(toggle) forControlEvents:UIControlEventTouchUpInside];
    [self addPan:self.chip]; [self addSubview:self.chip];
    self.form = advisor_settings_view(); self.form.hidden=YES; [self addSubview:self.form];
    return self;
}
- (void)toggle { sendCommand(1); }
- (void)controls {
    self.controlsOpen = !self.controlsOpen;
    [self apply:self.state];
    [self.scroll setContentOffset:CGPointZero animated:NO];
}
- (void)perform:(UIButton *)button {
    if (button.tag == 7) {
        self.large = !self.large;
        [NSUserDefaults.standardUserDefaults setBool:self.large forKey:@"SpireAdvisorLargeText"];
        [self apply:self.state];
    } else sendCommand((int)button.tag);
}
- (UIButton *)actionButton:(NSInteger)tag {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
    button.tag = tag;
    button.tintColor = gold();
    button.titleLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    button.titleLabel.adjustsFontSizeToFitWidth = YES;
    button.layer.cornerRadius = 8;
    button.backgroundColor = [UIColor colorWithWhite:1 alpha:.08];
    [button addTarget:self action:@selector(perform:) forControlEvents:UIControlEventTouchUpInside];
    return button;
}
- (void)safeAreaInsetsDidChange {
    [super safeAreaInsetsDidChange]; [self setNeedsLayout];
}
- (void)drag:(UIPanGestureRecognizer *)pan {
    if (pan.state == UIGestureRecognizerStateBegan) self.dragStart = (self.chip.hidden ? self.card : self.chip).frame.origin;
    CGRect safe = UIEdgeInsetsInsetRect(self.bounds, self.safeAreaInsets);
    UIView *active = self.chip.hidden ? self.card : self.chip;
    CGPoint move = [pan translationInView:self];
    CGFloat available = MAX(1, safe.size.height - 12 - active.bounds.size.height);
    self.fraction = clampValue((self.dragStart.y + move.y - CGRectGetMinY(safe) - 6) / available, 0, 1);
    if (fabs(move.x) > 12) self.onRight = [pan locationInView:self].x >= CGRectGetMidX(safe);
    [self setNeedsLayout];
    if (pan.state == UIGestureRecognizerStateEnded) {
        [NSUserDefaults.standardUserDefaults setDouble:self.fraction forKey:@"SpireAdvisorDockY"];
        [NSUserDefaults.standardUserDefaults setBool:!self.onRight forKey:@"SpireAdvisorDockLeft"];
    }
}
- (void)layoutSubviews {
    [super layoutSubviews];
    CGRect safe = UIEdgeInsetsInsetRect(self.bounds, self.safeAreaInsets);
    CGFloat formW = MIN(480, MAX(1,safe.size.width-16));
    CGFloat formH = MIN(640, MAX(1,safe.size.height-16));
    self.form.frame = CGRectMake(round(CGRectGetMidX(safe)-formW/2), round(CGRectGetMidY(safe)-formH/2),formW,formH);
    CGFloat width = MIN(self.large ? 330 : 290, MAX(1,safe.size.width - 12));
    CGFloat textWidth = MAX(1,width - 24);
    CGSize content = [self.lines systemLayoutSizeFittingSize:CGSizeMake(textWidth, UILayoutFittingCompressedSize.height)
        withHorizontalFittingPriority:UILayoutPriorityRequired verticalFittingPriority:UILayoutPriorityFittingSizeLevel];
    CGFloat height = MIN(MAX(100, 99 + ceil(content.height) + 8), MAX(100,safe.size.height * .65));
    CGFloat (^x)(CGFloat) = ^CGFloat(CGFloat w){ return self.onRight ? CGRectGetMaxX(safe)-w-6 : CGRectGetMinX(safe)+6; };
    CGFloat (^y)(CGFloat) = ^CGFloat(CGFloat h){ return round(CGRectGetMinY(safe)+6 + self.fraction*MAX(0,safe.size.height-12-h)); };
    self.chip.frame = CGRectMake(x(44), y(44), 44, 44);
    self.card.frame = CGRectMake(x(width), y(height), width, height);
    self.titleLabel.frame = CGRectMake(12,0,width-100,46);
    self.more.frame = CGRectMake(width-92,0,44,46);
    self.hideButton.frame = CGRectMake(width-48,0,44,46);
    CGFloat half = floor((textWidth-6)/2);
    self.settingsButton.frame = CGRectMake(12,46,half,44);
    self.autoButton.frame = CGRectMake(18+half,46,textWidth-half-6,44);
    self.scroll.frame = CGRectMake(12,96,textWidth,MAX(0,height-102));
    self.lines.frame = CGRectMake(0,0,textWidth,ceil(content.height));
    self.scroll.contentSize = self.lines.bounds.size;
}
- (void)apply:(NSDictionary *)s {
    self.state = s;
    BOOL zh = [s[@"zh"] boolValue], details = [s[@"details"] boolValue];
    BOOL show = [s[@"show"] boolValue], settings = [s[@"settings"] boolValue];
    self.form.hidden = !settings;
    self.card.hidden = !show || settings; self.chip.hidden = show || settings;
    self.chip.accessibilityLabel = zh ? @"展开 AI 建议" : @"Show advisor";
    self.hideButton.accessibilityLabel = zh ? @"收起 AI 建议" : @"Collapse advisor";
    self.more.accessibilityLabel = zh ? @"AI 操作" : @"Advisor controls";
    BOOL automatic = [s[@"auto"] boolValue];
    [self.settingsButton setTitle:zh ? @"完整设置 F11" : @"Settings F11" forState:UIControlStateNormal];
    NSString *autoTitle = zh ? (automatic ? @"停止自动 F10" : @"自动打牌 F10") : (automatic ? @"Stop auto F10" : @"Auto-play F10");
    [self.autoButton setTitle:autoTitle forState:UIControlStateNormal];
    self.autoButton.backgroundColor = automatic ? [UIColor colorWithRed:.18 green:.40 blue:.24 alpha:1] : self.settingsButton.backgroundColor;
    if (show && !settings) {
        for (UIView *v in self.lines.arrangedSubviews) [v removeFromSuperview];
        if (self.controlsOpen) {
            NSArray *tools = @[zh ? @"高亮推荐 F6" : @"Highlights F6", zh ? @"详细建议 F7" : @"Details F7",
                               zh ? @"执行首选 F9" : @"Play top choice F9", zh ? @"大字" : @"Larger type"];
            int tags[] = {3,2,5,7};
            BOOL checked[] = {[s[@"highlight"] boolValue],details,NO,self.large};
            for (int i=0; i<4; i++) {
                UIButton *b = [self actionButton:tags[i]];
                NSString *name = tools[i];
                if (checked[i]) name = [@"✓  " stringByAppendingString:name];
                if (tags[i] == 5 && ![s[@"assist"] boolValue]) {
                    b.enabled = NO;
                    name = zh ? @"执行首选 F9 · 在设置中启用" : @"Play top choice F9 · enable in settings";
                }
                [b setTitle:name forState:UIControlStateNormal];
                [self.lines addArrangedSubview:b];
                [b.heightAnchor constraintEqualToConstant:44].active = YES;
            }
        }
        CGFloat fontSize = self.large ? 19 : 16;
        NSString *ctx = stringValue(s[@"context"]), *status = stringValue(s[@"status"]);
        NSString *win = stringValue(s[@"win"]);
        NSMutableArray *summary = [NSMutableArray array];
        if (ctx.length) [summary addObject:ctx];
        if (win.length) [summary addObject:[(zh ? @"胜率 " : @"Win ") stringByAppendingString:win]];
        if (summary.count) [self.lines addArrangedSubview:[self label:[summary componentsJoinedByString:@"  ·  "] size:fontSize-1 bold:NO]];
        if (status.length) [self.lines addArrangedSubview:[self label:status size:fontSize-1 bold:NO]];
        NSArray *rows = s[@"rows"];
        NSUInteger limit = rows.count;
        for (NSUInteger i=0; i<limit; i++) {
            NSDictionary *r = rows[i];
            NSString *rank = [NSString stringWithFormat:@"%lu.  %@",(unsigned long)i+1,stringValue(r[@"label"])];
            UILabel *name = [self label:rank size:fontSize bold:i==0]; name.numberOfLines = 2;
            NSString *numbers = stringValue(r[@"prob"]);
            if (details && stringValue(r[@"delta"]).length)
                numbers = [numbers stringByAppendingFormat:@"  Δ%@",stringValue(r[@"delta"])];
            UILabel *prob = [self label:numbers size:fontSize-1 bold:i==0];
            prob.font = [UIFont monospacedDigitSystemFontOfSize:fontSize-1 weight:UIFontWeightMedium];
            [prob setContentHuggingPriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
            [prob setContentCompressionResistancePriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
            if ([r[@"best"] boolValue]) { name.textColor = gold(); prob.textColor = gold(); }
            UIStackView *row = [[UIStackView alloc] initWithArrangedSubviews:@[name,prob]];
            row.alignment = UIStackViewAlignmentFirstBaseline; row.spacing = 8; [self.lines addArrangedSubview:row];
        }
        if (details) for (NSString *key in @[@"model",@"metrics",@"footer"]) {
            NSString *value = stringValue(s[key]);
            if (value.length) [self.lines addArrangedSubview:[self label:value size:fontSize-2 bold:NO]];
        }
    }
    [self setNeedsLayout];
}
@end

extern "C" __attribute__((visibility("default"))) void advisor_hud_update(const char *json) {
    NSData *data = [NSData dataWithBytes:json length:strlen(json)];
    NSDictionary *state = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
    if (![state isKindOfClass:NSDictionary.class]) return;
    dispatch_async(dispatch_get_main_queue(), ^{
        static SATouchOverlay *view;
        UIWindow *window = view.window;
        if (!window) for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
            if (scene.activationState != UISceneActivationStateForegroundActive || ![scene isKindOfClass:UIWindowScene.class]) continue;
            for (UIWindow *candidate in ((UIWindowScene *)scene).windows)
                if (candidate.isKeyWindow) { window = candidate; break; }
            if (window) break;
        }
        if (!window) window = UIApplication.sharedApplication.keyWindow;
        if (!window) return;
        if (!view.window) {
            UIView *host = window.rootViewController.viewIfLoaded ?: window;
            view = [[SATouchOverlay alloc] initWithFrame:host.bounds];
            view.translatesAutoresizingMaskIntoConstraints = NO;
            [host addSubview:view];
            [NSLayoutConstraint activateConstraints:@[[view.topAnchor constraintEqualToAnchor:host.topAnchor],
                [view.bottomAnchor constraintEqualToAnchor:host.bottomAnchor], [view.leadingAnchor constraintEqualToAnchor:host.leadingAnchor],
                [view.trailingAnchor constraintEqualToAnchor:host.trailingAnchor]]];
            NSLog(@"SpireAdvisor: native touch HUD attached.");
        }
        [view apply:state];
    });
}
extern "C" __attribute__((visibility("default"))) int advisor_hud_command() {
    std::lock_guard<std::mutex> guard(commandLock);
    if (commands.empty()) return 0;
    int result = commands.front(); commands.pop_front(); return result;
}
