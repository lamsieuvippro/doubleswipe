#import <Preferences/PSListController.h>
#import <Preferences/PSSpecifier.h>
#import <objc/message.h>

static NSString *const kDomain = @"com.example.doubleswipe";

@interface DSRootListController : PSListController
@end

@implementation DSRootListController

static id safeValue(id obj, NSString *key) {
    if (![obj respondsToSelector:NSSelectorFromString(key)]) return nil;
    return [obj valueForKey:key];
}

- (void)addGroup:(NSString *)title items:(NSArray *)items to:(NSMutableArray *)specs {
    if (!items.count) return;
    NSArray *sorted = [items sortedArrayUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
        return [a[@"name"] caseInsensitiveCompare:b[@"name"]];
    }];
    PSSpecifier *group = [PSSpecifier groupSpecifierWithName:title];
    [specs addObject:group];
    for (NSDictionary *item in sorted) {
        PSSpecifier *s = [PSSpecifier preferenceSpecifierNamed:item[@"name"]
                                                        target:self
                                                           set:@selector(setPreferenceValue:specifier:)
                                                           get:@selector(readPreferenceValue:)
                                                        detail:nil
                                                          cell:PSSwitchCell
                                                          edit:nil];
        [s setProperty:item[@"bid"] forKey:@"key"];
        [s setProperty:kDomain forKey:@"defaults"];
        [s setProperty:@NO forKey:@"default"];
        [specs addObject:s];
    }
}

- (NSArray *)specifiers {
    if (!_specifiers) {
        NSMutableArray *specs = [NSMutableArray array];
        NSMutableArray *user = [NSMutableArray array];
        NSMutableArray *jb = [NSMutableArray array];
        NSMutableArray *sys = [NSMutableArray array];

        Class wsClass = NSClassFromString(@"LSApplicationWorkspace");
        id ws = ((id (*)(id, SEL))objc_msgSend)(wsClass, NSSelectorFromString(@"defaultWorkspace"));
        NSArray *apps = ((NSArray *(*)(id, SEL))objc_msgSend)(ws, NSSelectorFromString(@"allInstalledApplications"));

        for (id proxy in apps) {
            NSString *bid = safeValue(proxy, @"applicationIdentifier");
            NSString *name = safeValue(proxy, @"localizedName");
            NSString *type = safeValue(proxy, @"applicationType");
            if (!bid || !name) continue;

            NSArray *tags = safeValue(proxy, @"appTags");
            if ([tags isKindOfClass:[NSArray class]] && [tags containsObject:@"hidden"]) continue;

            NSString *path = [(NSURL *)safeValue(proxy, @"bundleURL") path] ?: @"";
            NSDictionary *item = @{@"bid": bid, @"name": name};

            if ([type isEqualToString:@"User"]) {
                [user addObject:item];
            } else if ([path containsString:@"procursus"] || [path hasPrefix:@"/var/jb"] || [path containsString:@"/jb/"]) {
                [jb addObject:item];
            } else {
                [sys addObject:item];
            }
        }

        [self addGroup:@"App đã cài" items:user to:specs];
        [self addGroup:@"App jailbreak" items:jb to:specs];
        [self addGroup:@"App hệ thống" items:sys to:specs];

        PSSpecifier *foot = [PSSpecifier groupSpecifierWithName:nil];
        [foot setProperty:@"Bật công tắc cho app muốn vuốt 2 lần mới thoát. Sau khi đổi, hãy tắt hẳn app rồi mở lại." forKey:@"footerText"];
        [specs insertObject:foot atIndex:0];

        _specifiers = specs;
    }
    return _specifiers;
}

@end
