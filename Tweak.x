#import <UIKit/UIKit.h>

static NSString *const kDomain = @"com.example.doubleswipe";

static BOOL isEnabledForThisApp(void) {
    NSString *bid = NSBundle.mainBundle.bundleIdentifier;
    if (!bid) return NO;

    NSUserDefaults *d = [[NSUserDefaults alloc] initWithSuiteName:kDomain];
    if ([d objectForKey:bid]) return [d boolForKey:bid];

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

%group Main
%hook UIViewController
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
