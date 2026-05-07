// =============================================================================
//  AppDelegate.m
// =============================================================================

#import "AppDelegate.h"
#import "SBConstants.h"
#import "TabInfo.h"
#import "SBTabCell.h"
#import "SBURLField.h"
#import "SBDownloadManager.h"
#import <QuartzCore/QuartzCore.h> // FIXED: Explicit import for CABasicAnimation

// Define KVO Tokens
void *kSBProgressContext = &kSBProgressContext;
void *kSBTitleContext    = &kSBTitleContext;
void *kSBLoadingContext  = &kSBLoadingContext;

@implementation AppDelegate {
    NSWindow *_window;
    NSVisualEffectView *_tabBar;
    NSVisualEffectView *_toolbar;
    NSView *_progressBar;
    NSView *_webContainer;
    
    // Toolbar elements
    NSView      *_urlPillBg;
    SBURLField  *_urlField;
    NSButton    *_backBtn, *_fwdBtn, *_reloadBtn, *_shieldBtn, *_addTabBtn;
    
    // State
    NSMutableArray<TabInfo *>   *_tabs;
    NSMutableArray<SBTabCell *> *_tabCells;
    NSInteger _currentTab;
    
    SBDownloadManager *_downloadManager; // Custom NSURLSession downloader
    WKContentRuleList *_adblockRuleList;
}

// =============================================================================
#pragma mark - Application Launch
// =============================================================================

- (void)applicationDidFinishLaunching:(NSNotification *)notification {
    [NSApp setAppearance:[NSAppearance appearanceNamed:NSAppearanceNameDarkAqua]];

    NSRect frame = NSMakeRect(0, 0, 1100, 720);
    _window = [[NSWindow alloc] initWithContentRect:frame
                                          styleMask:(NSWindowStyleMaskTitled | NSWindowStyleMaskClosable |
                                                     NSWindowStyleMaskMiniaturizable | NSWindowStyleMaskResizable)
                                            backing:NSBackingStoreBuffered defer:NO];
    _window.title = @"Soul Browser";
    _window.titlebarAppearsTransparent = YES;
    _window.movableByWindowBackground = YES;
    _window.backgroundColor = SB_WinBG();
    _window.delegate = self;

    CGFloat W = frame.size.width, H = frame.size.height;

    _tabBar = [[NSVisualEffectView alloc] initWithFrame:NSMakeRect(0, H - kTabBarH, W, kTabBarH)];
    _tabBar.material = NSVisualEffectMaterialDark;
    _tabBar.blendingMode = NSVisualEffectBlendingModeBehindWindow;
    _tabBar.state = NSVisualEffectStateActive;
    _tabBar.autoresizingMask = NSViewWidthSizable | NSViewMinYMargin;
    [_window.contentView addSubview:_tabBar];

    _toolbar = [[NSVisualEffectView alloc] initWithFrame:NSMakeRect(0, H - kTabBarH - kToolbarH, W, kToolbarH)];
    _toolbar.material = NSVisualEffectMaterialTitlebar;
    _toolbar.autoresizingMask = NSViewWidthSizable | NSViewMinYMargin;
    
    NSView *sep = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, W, 0.5)];
    sep.wantsLayer = YES;
    sep.layer.backgroundColor = SB_Border().CGColor;
    sep.autoresizingMask = NSViewWidthSizable;
    [_toolbar addSubview:sep];
    [_window.contentView addSubview:_toolbar];

    _webContainer = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, W, H - kTabBarH - kToolbarH)];
    _webContainer.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
    [_window.contentView addSubview:_webContainer];

    _progressBar = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 0, 2)];
    _progressBar.wantsLayer = YES;
    _progressBar.layer.backgroundColor = SB_Accent().CGColor;
    [_toolbar addSubview:_progressBar];

    _tabs = [NSMutableArray new];
    _tabCells = [NSMutableArray new];
    _currentTab = -1;
    _downloadManager = [[SBDownloadManager alloc] init]; // Initialize downloader
    
    [self buildToolbar];
    [self compileAdBlockerAndStart];

    [_window center];
    [_window makeKeyAndOrderFront:nil];
}

// =============================================================================
#pragma mark - Toolbar Builder
// =============================================================================

- (void)buildToolbar {
    CGFloat W = _toolbar.frame.size.width;
    CGFloat cy = kToolbarH / 2.0;

    _backBtn = [self createToolbarBtn:NSMakeRect(10, cy - 14, 32, 28) title:@"◀"];
    _backBtn.action = @selector(goBack);
    
    _fwdBtn = [self createToolbarBtn:NSMakeRect(45, cy - 14, 32, 28) title:@"▶"];
    _fwdBtn.action = @selector(goForward);
    
    _reloadBtn = [self createToolbarBtn:NSMakeRect(80, cy - 14, 32, 28) title:@"↺"];
    _reloadBtn.action = @selector(reloadPage);
    
    CGFloat urlX = 125;
    CGFloat urlW = W - urlX - 115;
    _urlPillBg = [[NSView alloc] initWithFrame:NSMakeRect(urlX, cy - 16, urlW, 32)];
    _urlPillBg.wantsLayer = YES;
    _urlPillBg.layer.backgroundColor = SB_URLBg().CGColor;
    _urlPillBg.layer.cornerRadius = 10;
    _urlPillBg.layer.borderWidth = 1.0;
    _urlPillBg.layer.borderColor = SB_URLBorder().CGColor;
    _urlPillBg.autoresizingMask = NSViewWidthSizable;
    [_toolbar addSubview:_urlPillBg];

    _urlField = [[SBURLField alloc] initWithFrame:NSMakeRect(5, 7, urlW - 10, 18)];
    _urlField.autoresizingMask = NSViewWidthSizable;
    _urlField.delegate = self;
    _urlField.target = self;
    _urlField.action = @selector(goToURL);
    [_urlPillBg addSubview:_urlField];

    _shieldBtn = [self createToolbarBtn:NSMakeRect(W - 105, cy - 14, 95, 28) title:@"🦁 0"];
    _shieldBtn.autoresizingMask = NSViewMinXMargin;
    
    _addTabBtn = [self createToolbarBtn:NSMakeRect(0, 0, 30, 30) title:@"+"];
    _addTabBtn.font = [NSFont systemFontOfSize:17 weight:NSFontWeightLight];
    _addTabBtn.action = @selector(newTab);
    [_tabBar addSubview:_addTabBtn];
}

- (NSButton *)createToolbarBtn:(NSRect)f title:(NSString *)t {
    NSButton *b = [[NSButton alloc] initWithFrame:f];
    b.title = t; b.bordered = NO; b.wantsLayer = YES;
    b.layer.cornerRadius = 5;
    [b setContentTintColor:SB_Text()];
    b.target = self;
    [_toolbar addSubview:b];
    return b;
}

// =============================================================================
#pragma mark - Content Blocker
// =============================================================================

- (void)compileAdBlockerAndStart {
    NSString *jsonRules = @"["
        "{\"trigger\":{\"url-filter\":\".*(google-analytics|doubleclick|taboola|outbrain|tracker).*\"}, \"action\":{\"type\":\"block\"}},"
        "{\"trigger\":{\"url-filter\":\".*(pixel\\.gif|beacon\\.js|/ads/).*\"}, \"action\":{\"type\":\"block\"}}"
    "]";

    [WKContentRuleListStore.defaultStore
        compileContentRuleListForIdentifier:@"SoulBlocker"
        encodedContentRuleList:jsonRules
        completionHandler:^(WKContentRuleList *list, NSError *err) {
            if (list) self->_adblockRuleList = list;
            dispatch_async(dispatch_get_main_queue(), ^{
                [self newTab];
            });
    }];
}

// =============================================================================
#pragma mark - Tab Management & View Recycling
// =============================================================================

- (void)newTab {
    TabInfo *info = [[TabInfo alloc] init];
    
    WKWebViewConfiguration *config = [[WKWebViewConfiguration alloc] init];
    if (_adblockRuleList) {
        [config.userContentController addContentRuleList:_adblockRuleList];
    }
    
    info.webView = [[WKWebView alloc] initWithFrame:_webContainer.bounds configuration:config];
    info.webView.customUserAgent = @"Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36";
    info.webView.navigationDelegate = self;
    info.webView.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
    
    [info.webView addObserver:self forKeyPath:@"estimatedProgress" options:NSKeyValueObservingOptionNew context:kSBProgressContext];
    [info.webView addObserver:self forKeyPath:@"title" options:NSKeyValueObservingOptionNew context:kSBTitleContext];
    [info.webView addObserver:self forKeyPath:@"loading" options:NSKeyValueObservingOptionNew context:kSBLoadingContext];

    [_tabs addObject:info];
    [self switchToTab:_tabs.count - 1];
    
    [info.webView loadRequest:[NSURLRequest requestWithURL:[NSURL URLWithString:@"https://search.brave.com"]]];
}

- (void)switchToTab:(NSInteger)idx {
    if (idx < 0 || idx >= _tabs.count) return;
    
    if (_currentTab >= 0 && _currentTab < _tabs.count) {
        [_tabs[_currentTab].webView removeFromSuperview];
    }
    
    _currentTab = idx;
    [_webContainer addSubview:_tabs[_currentTab].webView];
    
    [self refreshTabBar];
    [self syncToolbar];
}

- (void)closeTabAtIndex:(NSInteger)idx {
    if (_tabs.count <= 1) { [_window close]; return; }
    
    TabInfo *info = _tabs[idx];
    [info.webView removeObserver:self forKeyPath:@"estimatedProgress"];
    [info.webView removeObserver:self forKeyPath:@"title"];
    [info.webView removeObserver:self forKeyPath:@"loading"];
    [info.webView removeFromSuperview];
    [_tabs removeObjectAtIndex:idx];
    
    NSInteger next = _currentTab;
    if (idx < _currentTab) next = _currentTab - 1;
    else if (idx == _currentTab) next = MIN(idx, _tabs.count - 1);
    
    _currentTab = -1;
    [self switchToTab:next];
}

- (void)refreshTabBar {
    CGFloat xOffset = 10;
    
    for (NSInteger i = 0; i < _tabs.count; i++) {
        if (i >= _tabCells.count) {
            SBTabCell *newCell = [[SBTabCell alloc] initWithFrame:NSMakeRect(0, 0, kTabW, kTabH)];
            newCell.selectTarget = self; newCell.selectAction = @selector(onTabClicked:);
            newCell.closeTarget = self;  newCell.closeAction = @selector(onTabClose:);
            [_tabCells addObject:newCell];
            [_tabBar addSubview:newCell];
        }
        
        SBTabCell *cell = _tabCells[i];
        cell.hidden = NO;
        cell.frame = NSMakeRect(xOffset, kTabY, kTabW, kTabH);
        [cell configureWithInfo:_tabs[i] index:i active:(i == _currentTab)];
        
        xOffset += kTabW + kTabGap;
    }
    
    for (NSInteger i = _tabs.count; i < _tabCells.count; i++) {
        _tabCells[i].hidden = YES;
    }
    
    _addTabBtn.frame = NSMakeRect(xOffset + 5, kTabY, 30, 30);
}

- (void)onTabClicked:(NSButton *)s { [self switchToTab:s.tag]; }
- (void)onTabClose:(NSButton *)s   { [self closeTabAtIndex:s.tag]; }

// =============================================================================
#pragma mark - Actions & KVO
// =============================================================================

- (void)goToURL {
    NSString *s = _urlField.stringValue;
    if (![s hasPrefix:@"http"]) s = [SB_SEARCH_BASE_URL stringByAppendingString:[s stringByAddingPercentEncodingWithAllowedCharacters:NSCharacterSet.URLQueryAllowedCharacterSet]];
    [_tabs[_currentTab].webView loadRequest:[NSURLRequest requestWithURL:[NSURL URLWithString:s]]];
    [_window makeFirstResponder:_webContainer];
}

- (void)goBack { [_tabs[_currentTab].webView goBack]; }
- (void)goForward { [_tabs[_currentTab].webView goForward]; }
- (void)reloadPage { [_tabs[_currentTab].webView reload]; }
- (void)focusURL { [_window makeFirstResponder:_urlField]; [_urlField selectText:nil]; }
- (void)closeCurrentTab { [self closeTabAtIndex:_currentTab]; }

- (void)syncToolbar {
    if (_currentTab < 0) return;
    TabInfo *t = _tabs[_currentTab];
    
    if (_window.firstResponder != _urlField) {
        _urlField.stringValue = t.webView.URL.absoluteString ?: @"";
    }
    _backBtn.enabled = t.webView.canGoBack;
    _fwdBtn.enabled = t.webView.canGoForward;
    [_shieldBtn setTitle:[NSString stringWithFormat:@"🦁 %ld", (long)t.blockedCount]];
}

- (void)observeValueForKeyPath:(NSString *)keyPath ofObject:(id)object change:(NSDictionary *)change context:(void *)context {
    if (_currentTab < 0 || object != _tabs[_currentTab].webView) return;

    if (context == kSBProgressContext) {
        double p = _tabs[_currentTab].webView.estimatedProgress;
        _progressBar.frame = NSMakeRect(0, -2, _toolbar.frame.size.width * p, 2);
        _progressBar.alphaValue = (p >= 1.0) ? 0 : 1;
    } 
    else if (context == kSBTitleContext) {
        _tabs[_currentTab].title = _tabs[_currentTab].webView.title;
        [self refreshTabBar];
    }
    else if (context == kSBLoadingContext) {
        if (_tabs[_currentTab].webView.loading) {
            CABasicAnimation *spin = [CABasicAnimation animationWithKeyPath:@"transform.rotation.z"];
            spin.toValue = @(-M_PI * 2.0);
            spin.duration = 1.0;
            spin.repeatCount = HUGE_VALF;
            [_reloadBtn.layer addAnimation:spin forKey:@"spinAnimation"];
        } else {
            [_reloadBtn.layer removeAllAnimations];
            [self syncToolbar];
        }
    }
}

// =============================================================================
#pragma mark - WKNavigationDelegate & TextFieldDelegate
// =============================================================================

- (void)webView:(WKWebView *)webView decidePolicyForNavigationAction:(WKNavigationAction *)navAction decisionHandler:(void (^)(WKNavigationActionPolicy))decisionHandler {
    decisionHandler(WKNavigationActionPolicyAllow);
}

// FIXED: Clean intercept for Downloads using our custom SBDownloadManager
- (void)webView:(WKWebView *)webView decidePolicyForNavigationResponse:(WKNavigationResponse *)navigationResponse decisionHandler:(void (^)(WKNavigationResponsePolicy))decisionHandler {
    if ([navigationResponse canShowMIMEType]) {
        decisionHandler(WKNavigationResponsePolicyAllow);
    } else {
        NSURL *downloadURL = navigationResponse.response.URL;
        NSString *filename = navigationResponse.response.suggestedFilename;
        [_downloadManager startDownloadWithURL:downloadURL suggestedFilename:filename];
        decisionHandler(WKNavigationResponsePolicyCancel);
    }
}

- (void)controlTextDidBeginEditing:(NSNotification *)obj {
    _urlField.alignment = NSTextAlignmentLeft;
    _urlPillBg.layer.borderColor = SB_URLFocus().CGColor;
}

- (void)controlTextDidEndEditing:(NSNotification *)obj {
    _urlField.alignment = NSTextAlignmentCenter;
    _urlPillBg.layer.borderColor = SB_URLBorder().CGColor;
}

- (void)windowWillClose:(NSNotification *)notification {
    for (TabInfo *tab in _tabs) {
        [tab.webView removeObserver:self forKeyPath:@"estimatedProgress"];
        [tab.webView removeObserver:self forKeyPath:@"title"];
        [tab.webView removeObserver:self forKeyPath:@"loading"];
    }
}

- (BOOL)applicationShouldTerminateAfterLastWindowClosed:(NSApplication *)app {
    return YES;
}

@end