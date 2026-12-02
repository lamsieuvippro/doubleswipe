#import <UIKit/UIKit.h>
#import <objc/runtime.h>

static NSString *const kDomain = @"com.example.doubleswipe";

static BOOL isEnabledForThisApp(void) {
    NSString *bid = NSBundle.mainBundle.bundleIdentifier;
    if (!bid) return NO;

    CFPreferencesAppSynchronize((__bridge CFStringRef)kDomain);
    CFPropertyListRef v = CFPreferencesCopyAppValue((__bridge CFStringRef)bid, (__bridge CFStringRef)kDomain);
    if (v) {
        id obj = (__bridge_transfer id)v;
        return [obj respondsToSelector:@selector(boolValue)] && [obj boolValue];
    }

    NSArray *paths = @[
        @"/var/mobile/Library/Preferences/com.example.doubleswipe.plist",
        @"/var/jb/var/mobile/Library/Preferences/com.example.doubleswipe.plist"
    ];
    for (NSString *p in paths) {
        NSDictionary *prefs = [NSDictionary dictionaryWithContentsOfFile:p];
        if (prefs[bid]) return [prefs[bid] boolValue];
    }
    return NO;
}

static UIRectEdge ds_edges(id self, SEL _cmd) { return UIRectEdgeBottom; }
static BOOL ds_hide(id self, SEL _cmd) { return YES; }

// Nhiều app (SwiftUI, Unity...) tự ghi đè 2 hàm này trong class con,
// nên ép ghi đè lại cho chính class đó.
static void patchChain(Class c) {
    static NSMutableSet *done;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ done = [NSMutableSet set]; });
    Class stop = [UIViewController class];
    while (c && c != stop) {
        NSString *n = NSStringFromClass(c);
        if (![done containsObject:n]) {
            [done addObject:n];
            class_replaceMethod(c, @selector(preferredScreenEdgesDeferringSystemGestures), (IMP)ds_edges, "Q@:");
            class_replaceMethod(c, @selector(prefersHomeIndicatorAutoHidden), (IMP)ds_hide, "B@:");
        }
        c = class_getSuperclass(c);
    }
}

%group Main
%hook UIViewController
- (void)viewWillAppear:(BOOL)animated {
    %orig;
    patchChain([self class]);
    [self setNeedsUpdateOfScreenEdgesDeferringSystemGestures];
    [self setNeedsUpdateOfHomeIndicatorAutoHidden];
}
- (void)viewDidAppear:(BOOL)animated {
    %orig;
    patchChain([self class]);
    [self setNeedsUpdateOfScreenEdgesDeferringSystemGestures];
    [self setNeedsUpdateOfHomeIndicatorAutoHidden];
}
- (UIRectEdge)preferredScreenEdgesDeferringSystemGestures {
    return UIRectEdgeBottom;
}
- (UIViewController *)childViewControllerForScreenEdgesDeferringSystemGestures {
    return nil;
}
- (BOOL)prefersHomeIndicatorAutoHidden {
    return YES;
}
%end
%end

%ctor {
    if (isEnabledForThisApp()) {
        %init(Main);
    }
}
