// =============================================================================
//  SBPrivacyManager.h
//  Soul Browser — Ad/Tracker Blocking, HTTPS Upgrade & Anti-Leak Protection
// =============================================================================

#import <Foundation/Foundation.h>
#import <WebKit/WebKit.h>

@interface SBPrivacyManager : NSObject

@property (nonatomic, assign) BOOL adBlockEnabled;
@property (nonatomic, assign) BOOL httpsUpgradeEnabled;
@property (nonatomic, assign) BOOL stripTrackingParamsEnabled;
@property (nonatomic, assign) BOOL antiFingerprintEnabled;

@property (nonatomic, strong, readonly) WKContentRuleList *contentRuleList;
@property (nonatomic, assign, readonly) NSInteger totalBlockedCount;

+ (instancetype)sharedManager;

/// Compiles the WKContentRuleList asynchronously and invokes completion on main queue.
- (void)compileRulesWithCompletion:(void (^)(WKContentRuleList *ruleList, NSError *error))completion;

/// Returns a WKUserScript that hardens privacy (anti-fingerprinting, beacon/tracker guard).
- (WKUserScript *)privacyUserScript;

/// Strips known tracking query parameters (utm_*, fbclid, gclid, etc.) and optionally upgrades http -> https.
- (NSURL *)sanitizedURLFromURL:(NSURL *)url;

/// Clears all cookies, cache, and website data from the default data store.
- (void)clearAllBrowsingDataWithCompletion:(void (^)(void))completion;

@end
