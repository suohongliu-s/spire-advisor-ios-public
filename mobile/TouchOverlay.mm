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
@property UIButton *detailButton, *playButton, *highlightButton;
@property UIStackView *tools;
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
    self.more = [self button:@"textformat.size" action:@selector(controls)];
    self.more.accessibilityIdentifier = @"advisor.more"; [self.card addSubview:self.more];
    self.hideButton = [self button:@"minus.circle" action:@selector(toggle)];
    self.hideButton.accessibilityIdentifier = @"advisor.hide"; [self.card addSubview:self.hideButton];
    self.settingsButton = [self actionButton:4];
    self.settingsButton.accessibilityIdentifier = @"advisor.settings";
    self.autoButton = [self actionButton:6];
    self.autoButton.accessibilityIdentifier = @"advisor.auto";
    self.detailButton = [self actionButton:2];
    self.detailButton.accessibilityIdentifier = @"advisor.details";
    [self.card addSubview:self.detailButton];
    self.playButton = [self actionButton:5];
    self.highlightButton = [self actionButton:3];
    self.tools = [[UIStackView alloc] initWithArrangedSubviews:@[self.settingsButton, self.highlightButton, self.playButton, self.autoButton]];
    self.tools.distribution = UIStackViewDistributionFillEqually;
    self.tools.spacing = 5;
    [self.card addSubview:self.tools];
    self.scroll = [UIScrollView new]; [self.card addSubview:self.scroll];
    self.lines = [UIStackView new]; self.lines.axis = UILayoutConstraintAxisVertical; self.lines.spacing = 5;
    self.scroll.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
    self.scroll.indicatorStyle = UIScrollViewIndicatorStyleWhite;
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
    self.large = !self.large;
    [NSUserDefaults.standardUserDefaults setBool:self.large forKey:@"SpireAdvisorLargeText"];
    [self apply:self.state];
}
- (void)perform:(UIButton *)button { sendCommand((int)button.tag); }
- (UIButton *)actionButton:(NSInteger)tag {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
    button.tag = tag;
    button.tintColor = gold();
    button.titleLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    button.titleLabel.adjustsFontSizeToFitWidth = YES;
    button.titleLabel.minimumScaleFactor = .82;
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
    CGFloat formW = MIN(600, MAX(1,safe.size.width-16));
    CGFloat formH = MIN(640, MAX(1,safe.size.height-16));
    self.form.frame = CGRectMake(round(CGRectGetMidX(safe)-formW/2), round(CGRectGetMidY(safe)-formH/2),formW,formH);
    BOOL detailed = [self.state[@"details"] boolValue];
    CGFloat wanted = detailed ? (self.large ? 550 : 488) : (self.large ? 370 : 324);
    CGFloat width = MIN(wanted, MAX(1,safe.size.width - 12));
    CGFloat textWidth = MAX(1,width - 24);
    CGSize content = [self.lines systemLayoutSizeFittingSize:CGSizeMake(textWidth, UILayoutFittingCompressedSize.height)
        withHorizontalFittingPriority:UILayoutPriorityRequired verticalFittingPriority:UILayoutPriorityFittingSizeLevel];
    CGFloat maxHeight = MAX(1, safe.size.height - 12);
    CGFloat height = MIN(maxHeight, detailed ? 650 : MIN(110 + ceil(content.height), MAX(210, safe.size.height * .72)));
    CGFloat (^x)(CGFloat) = ^CGFloat(CGFloat w){ return self.onRight ? CGRectGetMaxX(safe)-w-6 : CGRectGetMinX(safe)+6; };
    CGFloat (^y)(CGFloat) = ^CGFloat(CGFloat h){ return round(CGRectGetMinY(safe)+6 + self.fraction*MAX(0,safe.size.height-12-h)); };
    self.chip.frame = CGRectMake(x(44), y(44), 44, 44);
    self.card.frame = CGRectMake(x(width), y(height), width, height);
    self.titleLabel.frame = CGRectMake(12,0,MAX(0,width-198),52);
    self.detailButton.frame = CGRectMake(width-183,4,89,44);
    self.more.frame = CGRectMake(width-92,4,44,44);
    self.hideButton.frame = CGRectMake(width-48,4,44,44);
    self.tools.frame = CGRectMake(10,height-52,width-20,44);
    self.scroll.frame = CGRectMake(12,54,textWidth,MAX(0,height-111));
    self.lines.frame = CGRectMake(0,0,textWidth,ceil(content.height));
    self.scroll.contentSize = self.lines.bounds.size;
}
- (void)addText:(NSString *)text size:(CGFloat)size color:(UIColor *)color {
    if (!text.length) return;
    UILabel *l = [self label:text size:size bold:NO];
    l.textColor = color;
    [self.lines addArrangedSubview:l];
}
- (void)apply:(NSDictionary *)s {
    BOOL zh = [s[@"zh"] boolValue], details = [s[@"details"] boolValue];
    BOOL show = [s[@"show"] boolValue], settings = [s[@"settings"] boolValue];
    BOOL automatic = [s[@"auto"] boolValue], highlight = [s[@"highlight"] boolValue];
    BOOL reset = details != [self.state[@"details"] boolValue] || ![s[@"rows"] isEqual:self.state[@"rows"]];
    self.state = s;
    self.form.hidden = !settings;
    self.card.hidden = !show || settings; self.chip.hidden = show || settings;
    self.chip.accessibilityLabel = zh ? @"展开 AI 建议" : @"Show advisor";
    self.hideButton.accessibilityLabel = zh ? @"收起 AI 建议 F8" : @"Collapse advisor F8";
    self.more.accessibilityLabel = self.large ? (zh ? @"标准字号" : @"Standard type") : (zh ? @"大字号" : @"Large type");
    self.titleLabel.text = details ? (zh ? @"详细建议" : @"All actions") : @"SpireAdvisor";
    self.titleLabel.adjustsFontSizeToFitWidth = YES;
    self.titleLabel.font = [UIFont systemFontOfSize:self.large ? 20 : 17 weight:UIFontWeightBold];
    [self.detailButton setTitle:details ? (zh ? @"简洁 F7" : @"Less F7") : (zh ? @"详情 F7" : @"More F7") forState:UIControlStateNormal];
    [self.settingsButton setTitle:zh ? @"设置 F11" : @"Setup F11" forState:UIControlStateNormal];
    [self.highlightButton setTitle:zh ? @"高亮 F6" : @"Mark F6" forState:UIControlStateNormal];
    [self.playButton setTitle:zh ? @"单步 F9" : @"Play F9" forState:UIControlStateNormal];
    self.playButton.hidden = ![s[@"assist"] boolValue];
    NSArray *rows = s[@"rows"];
    NSDictionary *first = rows.firstObject;
    self.playButton.enabled = !automatic && [first[@"best"] boolValue] && ![first[@"banned"] boolValue] && !stringValue(s[@"warning"]).length;
    [self.autoButton setTitle:automatic ? (zh ? @"停止 F10" : @"Stop F10") : (zh ? @"自动 F10" : @"Auto F10") forState:UIControlStateNormal];
    UIColor *active = [UIColor colorWithRed:.15 green:.34 blue:.25 alpha:1];
    self.highlightButton.backgroundColor = highlight ? active : self.settingsButton.backgroundColor;
    self.highlightButton.accessibilityValue = highlight ? (zh ? @"已开启" : @"On") : (zh ? @"已关闭" : @"Off");
    self.autoButton.backgroundColor = automatic ? [UIColor colorWithRed:.54 green:.19 blue:.15 alpha:1] : self.settingsButton.backgroundColor;
    [self.chip setTitle:automatic ? (zh ? @"自动" : @"Auto") : @"AI" forState:UIControlStateNormal];
    if (show && !settings) {
        for (UIView *v in self.lines.arrangedSubviews) [v removeFromSuperview];
        CGFloat font = self.large ? 20 : 17;
        self.lines.spacing = details ? 8 : 5;
        UIColor *muted = [UIColor colorWithWhite:.82 alpha:1];
        NSString *ctx = stringValue(s[@"context"]), *win = stringValue(s[@"win"]);
        NSMutableArray *summary = [NSMutableArray array];
        if (ctx.length) [summary addObject:ctx];
        if (win.length) [summary addObject:[(zh ? @"当局胜率 " : @"Run win ") stringByAppendingString:win]];
        [self addText:[summary componentsJoinedByString:@"  ·  "] size:font-1 color:muted];
        [self addText:stringValue(s[@"warning"]) size:font color:UIColor.systemOrangeColor];
        [self addText:stringValue(s[@"status"]) size:font-1 color:muted];
        BOOL pending = [first[@"pending"] boolValue], blocked = NO;
        if (details && rows.count && !pending)
            [self addText:zh ? @"动作与目标  ·  推荐概率  /  与首选分差" : @"Action & target  ·  Probability / gap to best" size:font-2 color:gold()];
        NSUInteger rank = 0;
        for (NSUInteger i=0; i<rows.count; i++) {
            NSDictionary *r = rows[i];
            BOOL best = [r[@"best"] boolValue], banned = [r[@"banned"] boolValue];
            if (banned && !blocked) {
                blocked = YES;
                [self addText:zh ? @"已排除的动作" : @"Excluded actions" size:font-1 color:muted];
            }
            if (!details && i == [s[@"ranked"] unsignedIntegerValue] && !banned)
                [self addText:stringValue(s[@"extraTitle"]) size:font-1 color:muted];
            NSString *text = stringValue(r[@"label"]);
            if (!banned && !pending) text = [NSString stringWithFormat:@"%lu.  %@",(unsigned long)++rank,text];
            UILabel *name = [self label:text size:font bold:best];
            name.numberOfLines = details ? 0 : 2;
            NSString *numbers = stringValue(r[@"prob"]);
            if (details && !pending && !banned) numbers = [numbers stringByAppendingFormat:@"  /  %@",stringValue(r[@"delta"])];
            UILabel *prob = [self label:numbers size:font-1 bold:best];
            prob.font = [UIFont monospacedDigitSystemFontOfSize:font-1 weight:UIFontWeightSemibold];
            [prob setContentHuggingPriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
            [prob setContentCompressionResistancePriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
            if (best) name.textColor = prob.textColor = gold();
            if (banned) name.textColor = prob.textColor = muted;
            UIStackView *row = [[UIStackView alloc] initWithArrangedSubviews:@[name,prob]];
            row.alignment = UIStackViewAlignmentFirstBaseline; row.spacing = 8;
            [self.lines addArrangedSubview:row];
            if (details && !pending && !banned) {
                UIProgressView *bar = [UIProgressView new];
                bar.progress = [r[@"weight"] floatValue];
                bar.progressTintColor = best ? gold() : [UIColor colorWithRed:.46 green:.76 blue:.83 alpha:1];
                bar.trackTintColor = [UIColor colorWithWhite:1 alpha:.12];
                bar.isAccessibilityElement = NO;
                [self.lines setCustomSpacing:4 afterView:row];
                [self.lines addArrangedSubview:bar];
            }
        }
        if (details) {
            if (rows.count && !pending)
                [self addText:zh ? @"百分比表示模型选这个动作的概率。分差越接近 0，单个动作的评分越接近首选。同牌概率相加，排序按单个动作。" : @"Probabilities describe action choice. Scores closer to 0 are closer to the best. Identical cards share a total probability but rank individually." size:font-2 color:muted];
            [self addText:stringValue(s[@"model"]) size:font-1 color:gold()];
            for (NSString *key in @[@"metrics",@"footer"]) [self addText:stringValue(s[key]) size:font-2 color:muted];
        }
        if (reset) self.scroll.contentOffset = CGPointZero;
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
