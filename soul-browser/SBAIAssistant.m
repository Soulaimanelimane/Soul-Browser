// =============================================================================
//  SBAIAssistant.m
//  Soul Browser — Privacy-First AI Page Assistant
// =============================================================================

#import "SBAIAssistant.h"

static NSString * const kSBAIApiKeyDefaultsKey   = @"SoulBrowser.AI.ApiKey";
static NSString * const kSBAIEndpointDefaultsKey = @"SoulBrowser.AI.Endpoint";
static NSString * const kSBAIModelDefaultsKey    = @"SoulBrowser.AI.Model";

@implementation SBAIAssistant

+ (instancetype)sharedAssistant {
    static SBAIAssistant *instance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        instance = [[SBAIAssistant alloc] init];
    });
    return instance;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
        _apiKey = [defaults stringForKey:kSBAIApiKeyDefaultsKey] ?: @"";
        _apiEndpoint = [defaults stringForKey:kSBAIEndpointDefaultsKey] ?: @"https://api.openai.com/v1/chat/completions";
        _modelName = [defaults stringForKey:kSBAIModelDefaultsKey] ?: @"gpt-4o-mini";
    }
    return self;
}

- (void)setApiKey:(NSString *)apiKey {
    _apiKey = [apiKey copy] ?: @"";
    [[NSUserDefaults standardUserDefaults] setObject:_apiKey forKey:kSBAIApiKeyDefaultsKey];
}

- (void)setApiEndpoint:(NSString *)apiEndpoint {
    _apiEndpoint = [apiEndpoint copy] ?: @"https://api.openai.com/v1/chat/completions";
    [[NSUserDefaults standardUserDefaults] setObject:_apiEndpoint forKey:kSBAIEndpointDefaultsKey];
}

- (void)setModelName:(NSString *)modelName {
    _modelName = [modelName copy] ?: @"gpt-4o-mini";
    [[NSUserDefaults standardUserDefaults] setObject:_modelName forKey:kSBAIModelDefaultsKey];
}

- (void)askWithPrompt:(NSString *)prompt
          pageTitle:(NSString *)pageTitle
        pageContent:(NSString *)pageContent
         completion:(void (^)(NSString *responseText, NSError *error))completion {

    NSString *trimmedKey = [self.apiKey stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (trimmedKey.length == 0) {
        // Offline local fallback: extractive summary so zero data leaves the device
        NSString *offline = [self localExtractiveResponseForPrompt:prompt pageTitle:pageTitle pageContent:pageContent];
        dispatch_async(dispatch_get_main_queue(), ^{
            if (completion) completion(offline, nil);
        });
        return;
    }

    NSURL *url = [NSURL URLWithString:self.apiEndpoint];
    if (!url) {
        NSError *err = [NSError errorWithDomain:@"SBAIAssistant" code:400 userInfo:@{NSLocalizedDescriptionKey: @"Invalid API endpoint URL."}];
        dispatch_async(dispatch_get_main_queue(), ^{ if (completion) completion(nil, err); });
        return;
    }

    // Truncate page content to ~8000 chars to keep requests fast and bounded
    NSString *clippedContent = pageContent ?: @"";
    if (clippedContent.length > 8000) {
        clippedContent = [[clippedContent substringToIndex:8000] stringByAppendingString:@"\n...[truncated]"];
    }

    NSString *userMessage = [NSString stringWithFormat:@"Page Title: %@\n\nPage Content:\n%@\n\nUser Request: %@",
                             pageTitle ?: @"Untitled", clippedContent, prompt ?: @"Summarize this page."];

    NSDictionary *body = @{
        @"model": self.modelName,
        @"messages": @[
            @{@"role": @"system", @"content": @"You are Soul AI, a concise, helpful browser assistant. Answer clearly based on the provided page content."},
            @{@"role": @"user", @"content": userMessage}
        ],
        @"temperature": @0.3
    };

    NSError *jsonErr = nil;
    NSData *bodyData = [NSJSONSerialization dataWithJSONObject:body options:0 error:&jsonErr];
    if (jsonErr || !bodyData) {
        dispatch_async(dispatch_get_main_queue(), ^{ if (completion) completion(nil, jsonErr); });
        return;
    }

    NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:url];
    req.HTTPMethod = @"POST";
    req.HTTPBody = bodyData;
    req.timeoutInterval = 30.0;
    [req setValue:@"application/json" forHTTPHeaderField:@"Content-Type"];
    [req setValue:[NSString stringWithFormat:@"Bearer %@", trimmedKey] forHTTPHeaderField:@"Authorization"];

    NSURLSessionDataTask *task = [[NSURLSession sharedSession] dataTaskWithRequest:req completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        if (error) {
            dispatch_async(dispatch_get_main_queue(), ^{ if (completion) completion(nil, error); });
            return;
        }
        NSError *parseErr = nil;
        NSDictionary *json = [NSJSONSerialization JSONObjectWithData:data options:0 error:&parseErr];
        if (parseErr || ![json isKindOfClass:[NSDictionary class]]) {
            dispatch_async(dispatch_get_main_queue(), ^{ if (completion) completion(nil, parseErr); });
            return;
        }
        NSArray *choices = json[@"choices"];
        if ([choices isKindOfClass:[NSArray class]] && choices.count > 0) {
            NSString *content = choices[0][@"message"][@"content"];
            dispatch_async(dispatch_get_main_queue(), ^{ if (completion) completion(content ?: @"(Empty response)", nil); });
        } else {
            NSString *errMsg = json[@"error"][@"message"] ?: @"Unexpected API response.";
            NSError *apiErr = [NSError errorWithDomain:@"SBAIAssistant" code:500 userInfo:@{NSLocalizedDescriptionKey: errMsg}];
            dispatch_async(dispatch_get_main_queue(), ^{ if (completion) completion(nil, apiErr); });
        }
    }];
    [task resume];
}

- (NSString *)localExtractiveResponseForPrompt:(NSString *)prompt pageTitle:(NSString *)pageTitle pageContent:(NSString *)pageContent {
    NSString *clean = [pageContent stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (clean.length == 0) {
        return @"No readable text found on this page.\n\n(Tip: Set an API key in AI Settings to enable full LLM responses.)";
    }
    NSArray<NSString *> *lines = [clean componentsSeparatedByCharactersInSet:[NSCharacterSet newlineCharacterSet]];
    NSMutableArray<NSString *> *highlights = [NSMutableArray array];
    for (NSString *line in lines) {
        NSString *t = [line stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
        if (t.length > 40) {
            [highlights addObject:[NSString stringWithFormat:@"• %@", t]];
            if (highlights.count >= 5) break;
        }
    }
    NSString *summary = highlights.count > 0 ? [highlights componentsJoinedByString:@"\n\n"] : [clean substringToIndex:MIN(clean.length, (NSUInteger)400)];
    return [NSString stringWithFormat:@"Offline Summary — %@\n\n%@\n\n(Set an API key in AI Settings for full conversational AI.)", pageTitle ?: @"Current Page", summary];
}

@end
