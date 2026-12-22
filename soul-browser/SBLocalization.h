// =============================================================================
//  SBLocalization.h
//  Soul Browser — English & Tamazight (ⵜⴰⵎⴰⵣⵉⵖⵜ) Localization
// =============================================================================

#import <Foundation/Foundation.h>

typedef NS_ENUM(NSInteger, SBLanguage) {
    SBLanguageEnglish = 0,
    SBLanguageTamazight = 1
};

@interface SBLocalization : NSObject

@property (nonatomic, assign) SBLanguage currentLanguage;

+ (instancetype)shared;
- (NSString *)stringForKey:(NSString *)key;

@end

#define SB_LOC(key) [[SBLocalization shared] stringForKey:(key)]
