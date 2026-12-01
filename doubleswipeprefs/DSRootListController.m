#import <objc/message.h>
#import <Preferences/PSListController.h>
#import <Preferences/PSSpecifier.h>

static NSString *const kDomain = @"com.example.doubleswipe";

@interface DSRootListController : PSListController
@end

@implementation DSRootListController

- (NSArray *)specifiers {
    if (!_specifiers) {
        NSMutableArray *specs = [NSMutableArray array];

        PSSpecifier *group = [PSSpecifier groupSpecifierWithName:@"Chọn app cần vuốt 2 lần mới thoát"];
        [group setProperty:@"Bật công tắc cho app muốn áp dụng. Sau khi đổi, hãy tắt hẳn app rồi mở lại." forKey:@"footerText"];
        [specs addObject:group];

        NSMutableArray *items = [NSMutableArray array];
        Class wsClass = NSClassFromString(@"LSApplicationWorkspace");
        id ws = ((id (*)(id, SEL))objc_msgSend)(wsClass, NSSelectorFromString(@"defaultWorkspace"));
NSArray *apps = ((NSArray *(*)(id, SEL))objc_msgSend)(ws, NSSelectorFromString(@"allInstalledApplications"));
        for (id proxy in apps) {
            NSString *type = [proxy valueForKey:@"applicationType"];
            if (![type isEqualToString:@"User"]) continue;
            NSString *bid = [proxy valueForKey:@"applicationIdentifier"];
            NSString *name = [proxy valueForKey:@"localizedName"];
            if (!bid || !name) continue;
            [items addObject:@{@"bid": bid, @"name": name}];
        }

        [items sortUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
            return [a[@"name"] caseInsensitiveCompare:b[@"name"]];
        }];

        for (NSDictionary *item in items) {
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
        _specifiers = specs;
    }
    return _specifiers;
}

@end
