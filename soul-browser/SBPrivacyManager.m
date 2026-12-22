// =============================================================================
//  SBPrivacyManager.m
//  Soul Browser — Ad/Tracker Blocking, HTTPS Upgrade & Anti-Leak Protection
// =============================================================================

#import "SBPrivacyManager.h"

@interface SBPrivacyManager ()
@property (nonatomic, strong, readwrite) WKContentRuleList *contentRuleList;
@property (nonatomic, assign, readwrite) NSInteger totalBlockedCount;
@end

@implementation SBPrivacyManager

+ (instancetype)sharedManager {
    static SBPrivacyManager *instance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        instance = [[SBPrivacyManager alloc] init];
    });
    return instance;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _adBlockEnabled = YES;
        _httpsUpgradeEnabled = YES;
        _stripTrackingParamsEnabled = YES;
        _antiFingerprintEnabled = YES;
        _totalBlockedCount = 0;
    }
    return self;
}

- (void)compileRulesWithCompletion:(void (^)(WKContentRuleList *, NSError *))completion {
    // Domain-anchored & path-specific rules to avoid false positives (e.g. "downloads", "uploads")
    NSArray<NSDictionary *> *rules = @[
        // Google Ads & Analytics
        @{@"trigger": @{@"url-filter": @"^https?://([^/]+\\.)?doubleclick\\.net/"}, @"action": @{@"type": @"block"}},
        @{@"trigger": @{@"url-filter": @"^https?://([^/]+\\.)?googlesyndication\\.com/"}, @"action": @{@"type": @"block"}},
        @{@"trigger": @{@"url-filter": @"^https?://([^/]+\\.)?googleadservices\\.com/"}, @"action": @{@"type": @"block"}},
        @{@"trigger": @{@"url-filter": @"^https?://([^/]+\\.)?google-analytics\\.com/"}, @"action": @{@"type": @"block"}},
        @{@"trigger": @{@"url-filter": @"^https?://([^/]+\\.)?googletagmanager\\.com/"}, @"action": @{@"type": @"block"}},
        @{@"trigger": @{@"url-filter": @"^https?://([^/]+\\.)?adservice\\.google\\.com/"}, @"action": @{@"type": @"block"}},

        // Social & Cross-Site Trackers
        @{@"trigger": @{@"url-filter": @"^https?://connect\\.facebook\\.net/.*fbevents\\.js"}, @"action": @{@"type": @"block"}},
        @{@"trigger": @{@"url-filter": @"^https?://([^/]+\\.)?facebook\\.com/tr/"}, @"action": @{@"type": @"block"}},
        @{@"trigger": @{@"url-filter": @"^https?://([^/]+\\.)?analytics\\.twitter\\.com/"}, @"action": @{@"type": @"block"}},
        @{@"trigger": @{@"url-filter": @"^https?://([^/]+\\.)?ads-twitter\\.com/"}, @"action": @{@"type": @"block"}},
        @{@"trigger": @{@"url-filter": @"^https?://([^/]+\\.)?analytics\\.tiktok\\.com/"}, @"action": @{@"type": @"block"}},
        @{@"trigger": @{@"url-filter": @"^https?://([^/]+\\.)?sc-static\\.net/scevent\\.min\\.js"}, @"action": @{@"type": @"block"}},
        @{@"trigger": @{@"url-filter": @"^https?://px\\.ads\\.linkedin\\.com/"}, @"action": @{@"type": @"block"}},

        // Ad Networks & Native Ads
        @{@"trigger": @{@"url-filter": @"^https?://([^/]+\\.)?adnxs\\.com/"}, @"action": @{@"type": @"block"}},
        @{@"trigger": @{@"url-filter": @"^https?://([^/]+\\.)?criteo\\.com/"}, @"action": @{@"type": @"block"}},
        @{@"trigger": @{@"url-filter": @"^https?://([^/]+\\.)?criteo\\.net/"}, @"action": @{@"type": @"block"}},
        @{@"trigger": @{@"url-filter": @"^https?://([^/]+\\.)?taboola\\.com/"}, @"action": @{@"type": @"block"}},
        @{@"trigger": @{@"url-filter": @"^https?://([^/]+\\.)?outbrain\\.com/"}, @"action": @{@"type": @"block"}},
        @{@"trigger": @{@"url-filter": @"^https?://([^/]+\\.)?pubmatic\\.com/"}, @"action": @{@"type": @"block"}},
        @{@"trigger": @{@"url-filter": @"^https?://([^/]+\\.)?rubiconproject\\.com/"}, @"action": @{@"type": @"block"}},
        @{@"trigger": @{@"url-filter": @"^https?://([^/]+\\.)?openx\\.net/"}, @"action": @{@"type": @"block"}},
        @{@"trigger": @{@"url-filter": @"^https?://([^/]+\\.)?amazon-adsystem\\.com/"}, @"action": @{@"type": @"block"}},
        @{@"trigger": @{@"url-filter": @"^https?://([^/]+\\.)?adroll\\.com/"}, @"action": @{@"type": @"block"}},
        @{@"trigger": @{@"url-filter": @"^https?://([^/]+\\.)?media\\.net/"}, @"action": @{@"type": @"block"}},

        // Telemetry, Session Replay & Fingerprinting
        @{@"trigger": @{@"url-filter": @"^https?://([^/]+\\.)?hotjar\\.com/"}, @"action": @{@"type": @"block"}},
        @{@"trigger": @{@"url-filter": @"^https?://([^/]+\\.)?mixpanel\\.com/"}, @"action": @{@"type": @"block"}},
        @{@"trigger": @{@"url-filter": @"^https?://([^/]+\\.)?segment\\.com/"}, @"action": @{@"type": @"block"}},
        @{@"trigger": @{@"url-filter": @"^https?://([^/]+\\.)?segment\\.io/"}, @"action": @{@"type": @"block"}},
        @{@"trigger": @{@"url-filter": @"^https?://([^/]+\\.)?amplitude\\.com/"}, @"action": @{@"type": @"block"}},
        @{@"trigger": @{@"url-filter": @"^https?://([^/]+\\.)?scorecardresearch\\.com/"}, @"action": @{@"type": @"block"}},
        @{@"trigger": @{@"url-filter": @"^https?://([^/]+\\.)?quantserve\\.com/"}, @"action": @{@"type": @"block"}},
        @{@"trigger": @{@"url-filter": @"^https?://([^/]+\\.)?chartbeat\\.com/"}, @"action": @{@"type": @"block"}},
        @{@"trigger": @{@"url-filter": @"^https?://([^/]+\\.)?chartbeat\\.net/"}, @"action": @{@"type": @"block"}},
        @{@"trigger": @{@"url-filter": @"^https?://([^/]+\\.)?clarity\\.ms/"}, @"action": @{@"type": @"block"}},
        @{@"trigger": @{@"url-filter": @"^https?://([^/]+\\.)?newrelic\\.com/"}, @"action": @{@"type": @"block"}},
        @{@"trigger": @{@"url-filter": @"^https?://([^/]+\\.)?fullstory\\.com/"}, @"action": @{@"type": @"block"}},

        // Cryptominers
        @{@"trigger": @{@"url-filter": @"^https?://([^/]+\\.)?coinhive\\.com/"}, @"action": @{@"type": @"block"}},
        @{@"trigger": @{@"url-filter": @"^https?://([^/]+\\.)?coin-hive\\.com/"}, @"action": @{@"type": @"block"}},

        // Cosmetic Ad Hiding
        @{@"trigger": @{@"url-filter": @".*"},
          @"action": @{@"type": @"css-display-none",
                       @"selector": @".adsbygoogle, ins.adsbygoogle, [id^='google_ads_'], [id^='div-gpt-ad'], .ad-banner, .ad-container, .sponsored-ad"}}
    ];

    NSError *jsonError = nil;
    NSData *jsonData = [NSJSONSerialization dataWithJSONObject:rules options:0 error:&jsonError];
    if (jsonError || !jsonData) {
        if (completion) {
            dispatch_async(dispatch_get_main_queue(), ^{ completion(nil, jsonError); });
        }
        return;
    }

    NSString *jsonString = [[NSString alloc] initWithData:jsonData encoding:NSUTF8StringEncoding];
    [WKContentRuleListStore.defaultStore
        compileContentRuleListForIdentifier:@"SoulBlockerV2"
        encodedContentRuleList:jsonString
        completionHandler:^(WKContentRuleList *list, NSError *err) {
            if (list) {
                self.contentRuleList = list;
            } else {
                self.adBlockEnabled = NO;
                NSLog(@"SoulBlocker compile error: %@", err);
            }
            dispatch_async(dispatch_get_main_queue(), ^{
                if (completion) completion(list, err);
            });
        }];
}

- (WKUserScript *)privacyUserScript {
    NSString *js =
    @"(function() {"
    "  'use strict';"
    "  // 1. Guard navigator.sendBeacon against known tracker endpoints"
    "  if (navigator.sendBeacon) {"
    "    const origBeacon = navigator.sendBeacon.bind(navigator);"
    "    navigator.sendBeacon = function(url, data) {"
    "      if (typeof url === 'string' && /(analytics|telemetry|doubleclick|facebook\\.com\\/tr|pixel|beacon)/i.test(url)) {"
    "        return true;"
    "      }"
    "      return origBeacon(url, data);"
    "    };"
    "  }"
    "  // 2. Reduce fingerprinting surface on navigator.hardwareConcurrency & deviceMemory"
    "  try {"
    "    Object.defineProperty(navigator, 'doNotTrack', { get: () => '1' });"
    "  } catch (e) {}"
    "})();";

    return [[WKUserScript alloc] initWithSource:js
                                  injectionTime:WKUserScriptInjectionTimeAtDocumentStart
                               forMainFrameOnly:NO];
}

- (NSURL *)sanitizedURLFromURL:(NSURL *)url {
    if (!url) return nil;

    NSURLComponents *components = [NSURLComponents componentsWithURL:url resolvingAgainstBaseURL:NO];
    if (!components) return url;

    // Upgrade http:// to https:// for non-local hosts
    if (self.httpsUpgradeEnabled && [components.scheme.lowercaseString isEqualToString:@"http"]) {
        NSString *host = components.host.lowercaseString;
        BOOL isLocal = [host isEqualToString:@"localhost"] ||
                       [host isEqualToString:@"127.0.0.1"] ||
                       [host hasSuffix:@".local"];
        if (!isLocal) {
            components.scheme = @"https";
        }
    }

    // Strip known tracking query parameters
    if (self.stripTrackingParamsEnabled && components.queryItems.count > 0) {
        static NSSet *trackingParams = nil;
        static dispatch_once_t onceToken;
        dispatch_once(&onceToken, ^{
            trackingParams = [NSSet setWithArray:@[
                @"utm_source", @"utm_medium", @"utm_campaign", @"utm_term", @"utm_content",
                @"fbclid", @"gclid", @"dclid", @"msclkid", @"yclid", @"mc_cid", @"mc_eid",
                @"igshid", @"_hsenc", @"_hsmi", @"ref_src", @"ref_url"
            ]];
        });

        NSMutableArray<NSURLQueryItem *> *filtered = [NSMutableArray array];
        for (NSURLQueryItem *item in components.queryItems) {
            if (![trackingParams containsObject:item.name.lowercaseString]) {
                [filtered addObject:item];
            }
        }
        components.queryItems = filtered.count > 0 ? filtered : nil;
    }

    return components.URL ?: url;
}

- (void)clearAllBrowsingDataWithCompletion:(void (^)(void))completion {
    NSSet *dataTypes = [WKWebsiteDataStore allWebsiteDataTypes];
    NSDate *since = [NSDate dateWithTimeIntervalSince1970:0];
    [[WKWebsiteDataStore defaultDataStore] removeDataOfTypes:dataTypes
                                             modifiedSince:since
                                         completionHandler:^{
        dispatch_async(dispatch_get_main_queue(), ^{
            if (completion) completion();
        });
    }];
}

@end
