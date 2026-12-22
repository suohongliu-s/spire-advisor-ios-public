#import <UIKit/UIKit.h>
#include <deque>
#include <mutex>
extern void advisor_close_form();
namespace {
std::mutex formMutex;
std::deque<std::pair<int,int>> edits;
void edit(int field, int value) {
    std::lock_guard<std::mutex> lock(formMutex);
    edits.emplace_back(field, value);
}
UIColor *accent() { return [UIColor colorWithRed:.97 green:.82 blue:.53 alpha:1]; }
UILabel *label(NSString *name, CGFloat size, BOOL bold) {
    UILabel *view = [UILabel new]; view.text = name; view.numberOfLines = 0;
    view.textColor = UIColor.whiteColor;
    view.font = [UIFont systemFontOfSize:size weight:bold ? UIFontWeightSemibold : UIFontWeightRegular];
    return view;
}
UIButton *button(NSString *title, NSString *identifier, void (^action)(void)) {
    UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
    [b setTitle:title forState:UIControlStateNormal]; b.tintColor=accent(); b.accessibilityIdentifier=identifier;
    b.titleLabel.font = [UIFont systemFontOfSize:16 weight:UIFontWeightSemibold];
    b.titleLabel.numberOfLines = 0;
    b.titleLabel.textAlignment = NSTextAlignmentCenter;
    b.backgroundColor=[UIColor colorWithWhite:1 alpha:.085]; b.layer.cornerRadius=8;
    [b addAction:[UIAction actionWithHandler:^(__kindof UIAction *sender){ action(); }] forControlEvents:UIControlEventTouchUpInside];
    [b.heightAnchor constraintGreaterThanOrEqualToConstant:44].active=YES;
    [b.widthAnchor constraintGreaterThanOrEqualToConstant:44].active=YES;
    return b;
}
UIStackView *stack(NSArray<UIView *> *children, UILayoutConstraintAxis axis) {
    UIStackView *v=[[UIStackView alloc] initWithArrangedSubviews:children]; v.axis=axis; v.spacing=6; return v;
}
}

@interface SATouchSettings : UIView
@property UIScrollView *scroll;
@property UIStackView *list;
@property UILabel *titleLabel;
@property UIButton *closeButton;
@property UISegmentedControl *tabs;
@property NSDictionary *form;
@property UILabel *status;
@end

@implementation SATouchSettings
- (instancetype)initWithFrame:(CGRect)f {
    if (!(self=[super initWithFrame:f])) return nil;
    self.accessibilityIdentifier=@"advisor.fullSettings";
    self.backgroundColor=[UIColor colorWithRed:.09 green:.10 blue:.12 alpha:.99];
    self.layer.cornerRadius=14; self.layer.borderWidth=1; self.layer.borderColor=[accent() colorWithAlphaComponent:.6].CGColor;
    self.clipsToBounds=YES;
    self.titleLabel=label(@"SpireAdvisor",19,YES);
    self.closeButton=button(@"关闭", @"advisor.closeSettings", ^{advisor_close_form();});
    UIView *head=stack(@[self.titleLabel,self.closeButton], UILayoutConstraintAxisHorizontal);
    head.translatesAutoresizingMaskIntoConstraints=NO; [self addSubview:head];
    [self.closeButton setContentHuggingPriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
    self.tabs = [[UISegmentedControl alloc] initWithItems:@[@"常用",@"显示",@"预设",@"时长"]];
    self.tabs.selectedSegmentIndex = 0;
    self.tabs.accessibilityIdentifier = @"advisor.tabs";
    self.tabs.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    self.tabs.selectedSegmentTintColor = accent();
    [self.tabs setTitleTextAttributes:@{NSForegroundColorAttributeName:UIColor.blackColor,NSFontAttributeName:[UIFont boldSystemFontOfSize:16]} forState:UIControlStateSelected];
    [self.tabs setTitleTextAttributes:@{NSForegroundColorAttributeName:UIColor.whiteColor,NSFontAttributeName:[UIFont systemFontOfSize:16]} forState:UIControlStateNormal];
    [self.tabs addTarget:self action:@selector(changeTab) forControlEvents:UIControlEventValueChanged];
    self.tabs.translatesAutoresizingMaskIntoConstraints = NO;
    [self addSubview:self.tabs];
    self.status = label(@"",14,NO);
    self.status.textColor = accent();
    self.status.translatesAutoresizingMaskIntoConstraints = NO;
    [self addSubview:self.status];
    self.scroll=[UIScrollView new]; self.scroll.translatesAutoresizingMaskIntoConstraints=NO; [self addSubview:self.scroll];
    self.list=stack(@[],UILayoutConstraintAxisVertical); self.list.spacing=9; self.list.translatesAutoresizingMaskIntoConstraints=NO;
    [self.scroll addSubview:self.list];
    UILayoutGuide *guide=self.scroll.contentLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [head.topAnchor constraintEqualToAnchor:self.topAnchor constant:8], [head.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:14],
        [head.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:-14], [self.tabs.topAnchor constraintEqualToAnchor:head.bottomAnchor constant:4],
        [self.tabs.heightAnchor constraintEqualToConstant:44],
        [self.tabs.leadingAnchor constraintEqualToAnchor:head.leadingAnchor], [self.tabs.trailingAnchor constraintEqualToAnchor:head.trailingAnchor],
        [self.scroll.topAnchor constraintEqualToAnchor:self.tabs.bottomAnchor constant:8],
        [self.scroll.bottomAnchor constraintEqualToAnchor:self.status.topAnchor constant:-4],
        [self.status.leadingAnchor constraintEqualToAnchor:head.leadingAnchor], [self.status.trailingAnchor constraintEqualToAnchor:head.trailingAnchor],
        [self.status.bottomAnchor constraintEqualToAnchor:self.bottomAnchor constant:-8], [self.scroll.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:14],
        [self.scroll.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:-14], [self.list.topAnchor constraintEqualToAnchor:guide.topAnchor],
        [self.list.bottomAnchor constraintEqualToAnchor:guide.bottomAnchor], [self.list.leadingAnchor constraintEqualToAnchor:guide.leadingAnchor],
        [self.list.trailingAnchor constraintEqualToAnchor:guide.trailingAnchor], [self.list.widthAnchor constraintEqualToAnchor:self.scroll.frameLayoutGuide.widthAnchor]]];
    return self;
}
- (void)changeTab {
    self.scroll.contentOffset = CGPointZero;
    [self apply:self.form];
}
- (UIButton *)confirm:(NSString *)name identifier:(NSString *)ident action:(void (^)(void))action {
    __block __weak UIButton *weakButton;
    BOOL zh = [self.form[@"zh"] boolValue];
    UIButton *b = button(name,ident,^{
        UIButton *sender = weakButton;
        if (sender.selected) { action(); return; }
        sender.selected = YES;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 3*NSEC_PER_SEC),dispatch_get_main_queue(),^{weakButton.selected = NO;});
    });
    weakButton = b;
    [b setTitle:zh ? @"确认" : @"Confirm" forState:UIControlStateSelected];
    b.tintColor = UIColor.systemRedColor;
    return b;
}
- (void)apply:(NSDictionary *)form {
    self.form = form;
    CGPoint offset=self.scroll.contentOffset;
    BOOL zh=[form[@"zh"] boolValue];
    NSArray *titles = zh ? @[@"常用",@"显示",@"预设",@"时长"] : @[@"Main",@"Display",@"Presets",@"Timers"];
    for (int i=0;i<4;i++) [self.tabs setTitle:titles[i] forSegmentAtIndex:i];
    self.status.text = form[@"status"];
    self.titleLabel.text=zh ? @"SpireAdvisor 完整设置" : @"SpireAdvisor settings";
    [self.closeButton setTitle:zh ? @"关闭" : @"Close" forState:UIControlStateNormal];
    for (UIView *v in self.list.arrangedSubviews) [v removeFromSuperview];
    for (NSDictionary *field in form[@"items"]) {
        if ([field[@"tab"] integerValue] != self.tabs.selectedSegmentIndex) continue;
        NSString *type=field[@"type"], *name=field[@"label"];
        int idx=[field[@"id"] intValue], v=[field[@"value"] intValue];
        NSString *ident=[NSString stringWithFormat:@"advisor.field.%d",idx];
        UIView *row;
        if ([type isEqual:@"section"]) {
            UILabel *section=label(name,17,YES); section.textColor=accent(); row=section;
        } else if ([type isEqual:@"choice"]) {
            BOOL selected = [field[@"on"] boolValue];
            row = button(selected ? [@"✓  " stringByAppendingString:name] : name,ident,^{edit(idx,0);});
            if (selected) row.backgroundColor = [accent() colorWithAlphaComponent:.19];
        } else if ([type isEqual:@"presets"]) {
            int pos = 0;
            for (NSString *preset in field[@"names"]) {
                int slot = pos++;
                UIButton *use = button(preset,@"advisor.usePreset",^{edit(idx,slot);});
                UIButton *del = [self confirm:zh ? @"删除" : @"Delete" identifier:@"advisor.deletePreset" action:^{edit(idx,~slot);}];
                [del.widthAnchor constraintEqualToConstant:86].active = YES;
                [self.list addArrangedSubview:stack(@[use,del],UILayoutConstraintAxisHorizontal)];
            }
            continue;
        } else if ([type isEqual:@"reset"]) {
            row = [self confirm:name identifier:ident action:^{edit(idx,0);}];
        } else if ([type isEqual:@"button"]) {
            row=button(name,ident,^{edit(idx,0);});
        } else if ([type isEqual:@"toggle"]) {
            UISwitch *sw=[UISwitch new]; sw.on=[field[@"on"] boolValue]; sw.accessibilityLabel=name; sw.accessibilityIdentifier=ident;
            [sw addAction:[UIAction actionWithHandler:^(__kindof UIAction *sender){edit(idx,((UISwitch *)sender.sender).on);}] forControlEvents:UIControlEventValueChanged];
            UIStackView *r=stack(@[label(name,16,NO),sw], UILayoutConstraintAxisHorizontal); r.alignment=UIStackViewAlignmentCenter;
            [r.heightAnchor constraintGreaterThanOrEqualToConstant:44].active=YES;
            [sw setContentHuggingPriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal]; row=r;
        } else {
            BOOL timer=[type isEqual:@"timer"];
            int step=timer ? [field[@"step"] intValue] : 1, lo=[field[@"min"] intValue];
            int hi=[field[timer ? @"limit" : @"max"] intValue];
            int down=timer ? MAX(lo,v-step) : (v>0 ? v-1 : hi), up=timer ? MIN(hi,v+step) : (v<hi ? v+1 : 0);
            UIButton *minus=button(@"−",[ident stringByAppendingString:@".minus"],^{edit(idx,down);});
            UIButton *plus=button(@"+",[ident stringByAppendingString:@".plus"],^{edit(idx,up);});
            minus.accessibilityLabel=[NSString stringWithFormat:@"%@ −",name]; plus.accessibilityLabel=[NSString stringWithFormat:@"%@ +",name];
            UILabel *value=label(field[@"display"],16,YES); value.textAlignment=NSTextAlignmentCenter;
            UIStackView *controls=stack(@[minus,value,plus],UILayoutConstraintAxisHorizontal);
            [minus.widthAnchor constraintEqualToConstant:44].active=YES; [plus.widthAnchor constraintEqualToConstant:44].active=YES;
            UIStackView *r=stack(@[label(name,16,NO),controls],UILayoutConstraintAxisVertical);
            if (timer) {
                UISlider *sl=[UISlider new]; sl.minimumValue=lo; sl.maximumValue=[field[@"max"] intValue]; sl.value=v;
                sl.accessibilityLabel=name; sl.accessibilityIdentifier=ident; sl.continuous=NO; sl.minimumTrackTintColor=accent();
                [sl addAction:[UIAction actionWithHandler:^(__kindof UIAction *sender){
                    float raw=((UISlider *)sender.sender).value; edit(idx,MAX(lo,MIN(hi,lo+(int)lroundf((raw-lo)/step)*step)));
                }] forControlEvents:UIControlEventValueChanged];
                [sl.heightAnchor constraintGreaterThanOrEqualToConstant:44].active=YES; [r addArrangedSubview:sl];
            }
            row=r;
        }
        [self.list addArrangedSubview:row];
    }

    [self layoutIfNeeded];
    CGFloat maxY=MAX(0,self.scroll.contentSize.height-self.scroll.bounds.size.height);
    self.scroll.contentOffset=CGPointMake(0,MIN(offset.y,maxY));
}
@end

static SATouchSettings *sheet;
UIView *advisor_settings_view() {
    if (!sheet) sheet=[SATouchSettings new];
    return sheet;
}
extern "C" __attribute__((visibility("default"))) void advisor_form_update(const char *text) {
    NSDictionary *form=[NSJSONSerialization JSONObjectWithData:[NSData dataWithBytes:text length:strlen(text)] options:0 error:nil];
    if (!form) return;
    dispatch_async(dispatch_get_main_queue(), ^{[(SATouchSettings *)advisor_settings_view() apply:form];});
}
extern "C" __attribute__((visibility("default"))) int advisor_form_next(int *value) {
    std::lock_guard<std::mutex> lock(formMutex);
    if (edits.empty()) { *value=0; return -1; }
    auto pair=edits.front(); edits.pop_front(); *value=pair.second; return pair.first;
}
