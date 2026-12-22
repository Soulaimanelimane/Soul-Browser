// =============================================================================
//  SBLocalization.m
//  Soul Browser — English & Tamazight (ⵜⴰⵎⴰⵣⵉⵖⵜ) Localization
// =============================================================================

#import "SBLocalization.h"

static NSString * const kSBLangDefaultsKey = @"SoulBrowser.Language";

@implementation SBLocalization

+ (instancetype)shared {
    static SBLocalization *instance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        instance = [[SBLocalization alloc] init];
    });
    return instance;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _currentLanguage = (SBLanguage)[[NSUserDefaults standardUserDefaults] integerForKey:kSBLangDefaultsKey];
    }
    return self;
}

- (void)setCurrentLanguage:(SBLanguage)currentLanguage {
    _currentLanguage = currentLanguage;
    [[NSUserDefaults standardUserDefaults] setInteger:currentLanguage forKey:kSBLangDefaultsKey];
}

- (NSString *)stringForKey:(NSString *)key {
    static NSDictionary<NSString *, NSDictionary<NSString *, NSString *> *> *table = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        table = @{
            @"new_tab": @{@"en": @"New Tab", @"tzm": @"ⵜⴰⵙⵏⴰ ⵜⴰⵎⴰⵢⵏⵓⵜ"},
            @"search_placeholder": @{@"en": @"Search or enter URL...", @"tzm": @"ⵔⵣⵓ ⵏⵖ ⴰⵔⴰ ⴰⵙⵖⵡⵏ..."},
            @"search_btn": @{@"en": @"Search", @"tzm": @"ⵔⵣⵓ"},
            @"shield": @{@"en": @"🛡️ Shield", @"tzm": @"🛡️ ⴰⴼⵔⴰⴳ"},
            @"ai_title": @{@"en": @"✨ Soul AI", @"tzm": @"✨ ⴰⵎⴰⵡⴰⵙ AI"},
            @"summarize": @{@"en": @"Summarize Page", @"tzm": @"ⴰⴳⵣⵣⵓⵎ ⵏ ⵜⴰⵙⵏⴰ"},
            @"takeaways": @{@"en": @"Key Takeaways", @"tzm": @"ⵉⵙⴼⴽⴰ ⵉⵎⵇⵇⵔⴰⵏⵏ"},
            @"ask_ai": @{@"en": @"Ask about this page...", @"tzm": @"ⵙⵇⵙⴰ ⵖⴼ ⵜⴰⵙⵏⴰ ⴰⴷ..."},
            @"settings": @{@"en": @"Settings", @"tzm": @"ⵉⵙⵖⴰⵍⵏ"},
            @"downloads": @{@"en": @"Downloads", @"tzm": @"ⵉⵣⴷⴰⵎⵏ"},
            @"privacy_badge": @{@"en": @"Ad & Tracker Shield Active • Anti-Leak Protection", @"tzm": @"ⴰⴼⵔⴰⴳ ⵏ ⵉⵙⵏⵖⵎⵉⵙⵏ ⵉⵔⵎⴷ • ⵜⴰⵏⴼⵔⵓⵜ ⵏ ⵉⵙⴼⴽⴰ"},
            @"private_badge": @{@"en": @"Private Tab • Zero History & Cookies", @"tzm": @"ⵜⴰⵙⵏⴰ ⵜⵓⵙⵍⵉⴳⵜ • ⵓⵍⴰⵛ ⴰⵎⵣⵔⵓⵢ"}
        };
    });

    NSString *lang = (self.currentLanguage == SBLanguageTamazight) ? @"tzm" : @"en";
    NSString *val = table[key][lang];
    return val ?: (table[key][@"en"] ?: key);
}

@end
