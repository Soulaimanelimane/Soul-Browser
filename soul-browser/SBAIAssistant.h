// =============================================================================
//  SBAIAssistant.h
//  Soul Browser — Privacy-First AI Page Assistant
// =============================================================================

#import <Foundation/Foundation.h>

@interface SBAIAssistant : NSObject

@property (nonatomic, copy) NSString *apiKey;
@property (nonatomic, copy) NSString *apiEndpoint;
@property (nonatomic, copy) NSString *modelName;

+ (instancetype)sharedAssistant;

/// Sends a user prompt along with optional page context (only when explicitly invoked by user).
- (void)askWithPrompt:(NSString *)prompt
          pageTitle:(NSString *)pageTitle
        pageContent:(NSString *)pageContent
         completion:(void (^)(NSString *responseText, NSError *error))completion;

@end
