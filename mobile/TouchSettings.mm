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
    self.scroll=[UIScrollView new]; self.scroll.translatesAutoresizingMaskIntoConstraints=NO; [self addSubview:self.scroll];
    self.list=stack(@[],UILayoutConstraintAxisVertical); self.list.spacing=9; self.list.translatesAutoresizingMaskIntoConstraints=NO;
    [self.scroll addSubview:self.list];
    UILayoutGuide *guide=self.scroll.contentLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [head.topAnchor constraintEqualToAnchor:self.topAnchor constant:8], [head.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:14],
        [head.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:-14], [self.scroll.topAnchor constraintEqualToAnchor:head.bottomAnchor constant:8],
        [self.scroll.bottomAnchor constraintEqualToAnchor:self.bottomAnchor constant:-8], [self.scroll.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:14],
        [self.scroll.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:-14], [self.list.topAnchor constraintEqualToAnchor:guide.topAnchor],
        [self.list.bottomAnchor constraintEqualToAnchor:guide.bottomAnchor], [self.list.leadingAnchor constraintEqualToAnchor:guide.leadingAnchor],
        [self.list.trailingAnchor constraintEqualToAnchor:guide.trailingAnchor], [self.list.widthAnchor constraintEqualToAnchor:self.scroll.frameLayoutGuide.widthAnchor]]];
    return self;
}
- (void)apply:(NSDictionary *)form {
    CGPoint offset=self.scroll.contentOffset;
    BOOL zh=[form[@"zh"] boolValue];
    self.titleLabel.text=zh ? @"SpireAdvisor 完整设置" : @"SpireAdvisor settings";
    [self.closeButton setTitle:zh ? @"关闭" : @"Close" forState:UIControlStateNormal];
    for (UIView *v in self.list.arrangedSubviews) [v removeFromSuperview];
    for (NSDictionary *field in form[@"items"]) {
        NSString *type=field[@"type"], *name=field[@"label"];
        int idx=[field[@"id"] intValue], v=[field[@"value"] intValue];
        NSString *ident=[NSString stringWithFormat:@"advisor.field.%d",idx];
        UIView *row;
        if ([type isEqual:@"section"]) {
            UILabel *section=label(name,17,YES); section.textColor=accent(); row=section;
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
            UILabel *value=label(field[@"display"],15,YES); value.textAlignment=NSTextAlignmentCenter;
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
    if ([form[@"status"] length]) [self.list addArrangedSubview:label(form[@"status"],14,NO)];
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
