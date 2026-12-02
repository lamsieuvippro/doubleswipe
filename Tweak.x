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
static BOOL ds_hide(id self, SEL _cmd) { return NO; }
static id ds_nil(id self, SEL _cmd) { return nil; }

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
            // UIHostingController (SwiftUI) trả về view controller con -> iOS hỏi con thay vì hỏi chính nó.
            class_replaceMethod(c, @selector(childViewControllerForScreenEdgesDeferringSystemGestures), (IMP)ds_nil, "@@:");
            class_replaceMethod(c, @selector(childViewControllerForHomeIndicatorAutoHidden), (IMP)ds_nil, "@@:");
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
    // Phải để NO: nếu ẩn thanh Home thì iOS bỏ qua yêu cầu "vuốt 2 lần".
    return NO;
}
%end
%end

// ===== CHẾ ĐỘ DEBUG: hiện hộp thoại báo tình trạng. Xong việc kiểm tra thì đổi 1 thành 0 =====
#define DS_DEBUG 0

#if DS_DEBUG
static void showDebugAlert(BOOL on) {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        UIWindow *w = nil;
        for (UIScene *sc in UIApplication.sharedApplication.connectedScenes) {
            if (![sc isKindOfClass:[UIWindowScene class]]) continue;
            for (UIWindow *x in ((UIWindowScene *)sc).windows) {
                if (x.isKeyWindow) w = x;
            }
        }
        UIViewController *top = w.rootViewController;
        while (top.presentedViewController) top = top.presentedViewController;
        if (!top) return;
        UIViewController *root = w.rootViewController;
        UIViewController *child = [root childViewControllerForScreenEdgesDeferringSystemGestures];
        NSString *info = [NSString stringWithFormat:
            @"%@\nroot: %@\nroot edges: %lu (can 4)\ntop: %@\ntop edges: %lu (can 4)\nroot hideHome: %d (can 0)\nroot child: %@ (can nil)\nwindows: %lu",
            (on ? @"BẬT cho app này" : @"TẮT cho app này"),
            NSStringFromClass([root class]),
            (unsigned long)[root preferredScreenEdgesDeferringSystemGestures],
            NSStringFromClass([top class]),
            (unsigned long)[top preferredScreenEdgesDeferringSystemGestures],
            (int)[root prefersHomeIndicatorAutoHidden],
            child ? NSStringFromClass([child class]) : @"nil",
            (unsigned long)UIApplication.sharedApplication.windows.count];
        UIAlertController *a = [UIAlertController alertControllerWithTitle:@"DoubleSwipe"
            message:info
            preferredStyle:UIAlertControllerStyleAlert];
        [a addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
        [top presentViewController:a animated:YES completion:nil];
    });
}
#endif

%ctor {
    BOOL on = isEnabledForThisApp();
    if (on) {
        %init(Main);
    }
#if DS_DEBUG
    NSString *bid = NSBundle.mainBundle.bundleIdentifier;
    if (bid && ![bid hasPrefix:@"com.apple."]) {
        __block BOOL shown = NO;
        [[NSNotificationCenter defaultCenter] addObserverForName:UIApplicationDidBecomeActiveNotification
                                                          object:nil
                                                           queue:[NSOperationQueue mainQueue]
                                                      usingBlock:^(NSNotification *n) {
            if (shown) return;
            shown = YES;
            showDebugAlert(on);
        }];
    }
#endif
}
