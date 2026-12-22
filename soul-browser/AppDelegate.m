// =============================================================================
//  AppDelegate.m
//  Soul Browser — Main Application Coordinator
// =============================================================================

#import "AppDelegate.h"
#import "SBConstants.h"
#import "TabInfo.h"
#import "SBTabCell.h"
#import "SBURLField.h"
#import "SBDownloadManager.h"
#import "SBPrivacyManager.h"
#import "SBAIAssistant.h"
#import "SBLocalization.h"
#import <QuartzCore/QuartzCore.h>

void *kSBProgressContext = &kSBProgressContext;
void *kSBTitleContext    = &kSBTitleContext;
void *kSBLoadingContext  = &kSBLoadingContext;

static const CGFloat kAISidebarW = 320.0;

@implementation AppDelegate {
    NSWindow *_window;
    NSVisualEffectView *_tabBar;
    NSVisualEffectView *_toolbar;
    NSView *_progressBar;
    NSView *_webContainer;

    // Toolbar elements
    NSView        *_urlPillBg;
    SBURLField    *_urlField;
    NSButton      *_backBtn, *_fwdBtn, *_reloadBtn, *_downloadsBtn, *_shieldBtn, *_aiBtn, *_langBtn, *_addTabBtn;
    NSPopUpButton *_engineSelector;

    // AI Sidebar
    NSVisualEffectView *_aiSidebar;
    NSTextField        *_aiHeaderLabel;
    NSButton           *_aiSettingsBtn, *_aiSumBtn, *_aiKeyBtn;
    NSTextView         *_aiOutputView;
    NSTextField        *_aiInputField;
    BOOL                _aiSidebarVisible;

    // State
    NSMutableArray<TabInfo *>   *_tabs;
    NSMutableArray<SBTabCell *> *_tabCells;
    NSInteger _currentTab;
    SBSearchEngine _currentEngine;

    SBDownloadManager *_downloadManager;
}

// =============================================================================
#pragma mark - Application Launch & Menu Bar
// =============================================================================

- (void)applicationDidFinishLaunching:(NSNotification *)notification {
    [NSApp setAppearance:[NSAppearance appearanceNamed:NSAppearanceNameDarkAqua]];
    _currentEngine = SBSearchEngineBrave;
    _aiSidebarVisible = NO;

    [self buildMainMenu];

    NSRect frame = NSMakeRect(0, 0, 1200, 780);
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
    _downloadManager = [[SBDownloadManager alloc] init];

    [self buildToolbar];
    [self buildAISidebar];

    [[SBPrivacyManager sharedManager] compileRulesWithCompletion:^(WKContentRuleList *ruleList, NSError *error) {
        [self newTab];
    }];

    [_window center];
    [_window makeKeyAndOrderFront:nil];
    [NSApp activateIgnoringOtherApps:YES];
}

- (void)buildMainMenu {
    NSMenu *mainMenu = [[NSMenu alloc] init];

    // App Menu
    NSMenuItem *appItem = [[NSMenuItem alloc] init];
    NSMenu *appMenu = [[NSMenu alloc] initWithTitle:@"Soul Browser"];
    [appMenu addItemWithTitle:@"Clear Browsing Data..." action:@selector(clearBrowsingData) keyEquivalent:@""];
    [appMenu addItem:[NSMenuItem separatorItem]];
    [appMenu addItemWithTitle:@"Quit Soul Browser" action:@selector(terminate:) keyEquivalent:@"q"];
    appItem.submenu = appMenu;
    [mainMenu addItem:appItem];

    // File Menu
    NSMenuItem *fileItem = [[NSMenuItem alloc] init];
    NSMenu *fileMenu = [[NSMenu alloc] initWithTitle:@"File"];
    [fileMenu addItemWithTitle:@"New Tab" action:@selector(newTab) keyEquivalent:@"t"];
    NSMenuItem *privItem = [[NSMenuItem alloc] initWithTitle:@"New Private Tab" action:@selector(newPrivateTab) keyEquivalent:@"N"];
    privItem.keyEquivalentModifierMask = NSEventModifierFlagCommand | NSEventModifierFlagShift;
    [fileMenu addItem:privItem];
    [fileMenu addItemWithTitle:@"Close Tab" action:@selector(closeCurrentTab) keyEquivalent:@"w"];
    [fileMenu addItem:[NSMenuItem separatorItem]];
    [fileMenu addItemWithTitle:@"Open Location..." action:@selector(focusURL) keyEquivalent:@"l"];
    fileItem.submenu = fileMenu;
    [mainMenu addItem:fileItem];

    // Edit Menu (enables Cmd+C, Cmd+V, Cmd+X, Cmd+A, Cmd+Z)
    NSMenuItem *editItem = [[NSMenuItem alloc] init];
    NSMenu *editMenu = [[NSMenu alloc] initWithTitle:@"Edit"];
    [editMenu addItemWithTitle:@"Undo" action:@selector(undo:) keyEquivalent:@"z"];
    NSMenuItem *redoItem = [[NSMenuItem alloc] initWithTitle:@"Redo" action:@selector(redo:) keyEquivalent:@"Z"];
    redoItem.keyEquivalentModifierMask = NSEventModifierFlagCommand | NSEventModifierFlagShift;
    [editMenu addItem:redoItem];
    [editMenu addItem:[NSMenuItem separatorItem]];
    [editMenu addItemWithTitle:@"Cut" action:@selector(cut:) keyEquivalent:@"x"];
    [editMenu addItemWithTitle:@"Copy" action:@selector(copy:) keyEquivalent:@"c"];
    [editMenu addItemWithTitle:@"Paste" action:@selector(paste:) keyEquivalent:@"v"];
    [editMenu addItemWithTitle:@"Select All" action:@selector(selectAll:) keyEquivalent:@"a"];
    editItem.submenu = editMenu;
    [mainMenu addItem:editItem];

    // View / Navigation Menu
    NSMenuItem *viewItem = [[NSMenuItem alloc] init];
    NSMenu *viewMenu = [[NSMenu alloc] initWithTitle:@"View"];
    [viewMenu addItemWithTitle:@"Reload Page" action:@selector(reloadPage) keyEquivalent:@"r"];
    [viewMenu addItemWithTitle:@"Back" action:@selector(goBack) keyEquivalent:@"["];
    [viewMenu addItemWithTitle:@"Forward" action:@selector(goForward) keyEquivalent:@"]"];
    [viewMenu addItem:[NSMenuItem separatorItem]];
    [viewMenu addItemWithTitle:@"Zoom In" action:@selector(zoomIn) keyEquivalent:@"+"];
    [viewMenu addItemWithTitle:@"Zoom Out" action:@selector(zoomOut) keyEquivalent:@"-"];
    [viewMenu addItemWithTitle:@"Actual Size" action:@selector(zoomReset) keyEquivalent:@"0"];
    [viewMenu addItem:[NSMenuItem separatorItem]];
    [viewMenu addItemWithTitle:@"Toggle Soul AI" action:@selector(toggleAISidebar) keyEquivalent:@"i"];
    viewItem.submenu = viewMenu;
    [mainMenu addItem:viewItem];

    [NSApp setMainMenu:mainMenu];
}

// =============================================================================
#pragma mark - Toolbar & AI Sidebar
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

    _engineSelector = [[NSPopUpButton alloc] initWithFrame:NSMakeRect(122, cy - 14, 120, 28) pullsDown:NO];
    [_engineSelector addItemWithTitle:@"🦁 Brave"];
    [_engineSelector addItemWithTitle:@"🦆 DuckDuckGo"];
    [_engineSelector addItemWithTitle:@"🌐 Google"];
    _engineSelector.bordered = NO;
    _engineSelector.wantsLayer = YES;
    _engineSelector.layer.backgroundColor = SB_TabActiveBG().CGColor;
    _engineSelector.layer.cornerRadius = 5;
    _engineSelector.target = self;
    _engineSelector.action = @selector(engineSelectionChanged:);
    _engineSelector.autoresizingMask = NSViewMaxXMargin;
    [_toolbar addSubview:_engineSelector];

    CGFloat urlX = 252;
    CGFloat urlW = W - urlX - 275;
    _urlPillBg = [[NSView alloc] initWithFrame:NSMakeRect(urlX, cy - 16, urlW, 32)];
    _urlPillBg.wantsLayer = YES;
    _urlPillBg.layer.backgroundColor = SB_URLBg().CGColor;
    _urlPillBg.layer.cornerRadius = 10;
    _urlPillBg.layer.borderWidth = 1.0;
    _urlPillBg.layer.borderColor = SB_URLBorder().CGColor;
    _urlPillBg.autoresizingMask = NSViewWidthSizable;
    [_toolbar addSubview:_urlPillBg];

    _urlField = [[SBURLField alloc] initWithFrame:NSMakeRect(8, 7, urlW - 16, 18)];
    _urlField.autoresizingMask = NSViewWidthSizable;
    _urlField.delegate = self;
    _urlField.target = self;
    _urlField.action = @selector(goToURL);
    [_urlPillBg addSubview:_urlField];

    _downloadsBtn = [self createToolbarBtn:NSMakeRect(W - 265, cy - 14, 34, 28) title:@"⬇"];
    _downloadsBtn.toolTip = SB_LOC(@"downloads");
    _downloadsBtn.autoresizingMask = NSViewMinXMargin;
    _downloadsBtn.action = @selector(openDownloadsFolder);

    _langBtn = [self createToolbarBtn:NSMakeRect(W - 226, cy - 14, 46, 28) title:([SBLocalization shared].currentLanguage == SBLanguageTamazight ? @"ⵜⵎⵣ" : @"EN")];
    _langBtn.toolTip = @"Switch Language (English / Tamazight)";
    _langBtn.autoresizingMask = NSViewMinXMargin;
    _langBtn.action = @selector(toggleLanguage);

    _shieldBtn = [self createToolbarBtn:NSMakeRect(W - 175, cy - 14, 90, 28) title:SB_LOC(@"shield")];
    _shieldBtn.autoresizingMask = NSViewMinXMargin;
    _shieldBtn.action = @selector(showPrivacyPopover:);

    _aiBtn = [self createToolbarBtn:NSMakeRect(W - 80, cy - 14, 68, 28) title:@"✨ AI"];
    _aiBtn.autoresizingMask = NSViewMinXMargin;
    _aiBtn.layer.backgroundColor = SB_TabActiveBG().CGColor;
    _aiBtn.action = @selector(toggleAISidebar);

    _addTabBtn = [self createToolbarBtn:NSMakeRect(0, 0, 30, 30) title:@"+"];
    _addTabBtn.font = [NSFont systemFontOfSize:17 weight:NSFontWeightLight];
    _addTabBtn.action = @selector(newTab);
    [_tabBar addSubview:_addTabBtn];
}

- (void)buildAISidebar {
    CGFloat W = _window.contentView.bounds.size.width;
    CGFloat H = _window.contentView.bounds.size.height - kTabBarH - kToolbarH;

    _aiSidebar = [[NSVisualEffectView alloc] initWithFrame:NSMakeRect(W - kAISidebarW, 0, kAISidebarW, H)];
    _aiSidebar.material = NSVisualEffectMaterialSidebar;
    _aiSidebar.blendingMode = NSVisualEffectBlendingModeBehindWindow;
    _aiSidebar.state = NSVisualEffectStateActive;
    _aiSidebar.autoresizingMask = NSViewMinXMargin | NSViewHeightSizable;
    _aiSidebar.hidden = YES;

    NSView *leftBorder = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 1, H)];
    leftBorder.wantsLayer = YES;
    leftBorder.layer.backgroundColor = SB_Border().CGColor;
    leftBorder.autoresizingMask = NSViewHeightSizable;
    [_aiSidebar addSubview:leftBorder];

    _aiHeaderLabel = [NSTextField labelWithString:SB_LOC(@"ai_title")];
    _aiHeaderLabel.frame = NSMakeRect(14, H - 36, 200, 22);
    _aiHeaderLabel.font = [NSFont systemFontOfSize:14 weight:NSFontWeightSemibold];
    _aiHeaderLabel.textColor = SB_Text();
    _aiHeaderLabel.autoresizingMask = NSViewMinYMargin;
    [_aiSidebar addSubview:_aiHeaderLabel];

    _aiSettingsBtn = [[NSButton alloc] initWithFrame:NSMakeRect(kAISidebarW - 80, H - 38, 68, 24)];
    _aiSettingsBtn.title = SB_LOC(@"settings");
    _aiSettingsBtn.bezelStyle = NSBezelStyleRounded;
    _aiSettingsBtn.target = self;
    _aiSettingsBtn.action = @selector(showAISettings);
    _aiSettingsBtn.autoresizingMask = NSViewMinYMargin;
    [_aiSidebar addSubview:_aiSettingsBtn];

    _aiSumBtn = [[NSButton alloc] initWithFrame:NSMakeRect(14, H - 72, 140, 26)];
    _aiSumBtn.title = SB_LOC(@"summarize");
    _aiSumBtn.bezelStyle = NSBezelStyleRounded;
    _aiSumBtn.target = self;
    _aiSumBtn.action = @selector(aiSummarizePage);
    _aiSumBtn.autoresizingMask = NSViewMinYMargin;
    [_aiSidebar addSubview:_aiSumBtn];

    _aiKeyBtn = [[NSButton alloc] initWithFrame:NSMakeRect(162, H - 72, 144, 26)];
    _aiKeyBtn.title = SB_LOC(@"takeaways");
    _aiKeyBtn.bezelStyle = NSBezelStyleRounded;
    _aiKeyBtn.target = self;
    _aiKeyBtn.action = @selector(aiKeyTakeaways);
    _aiKeyBtn.autoresizingMask = NSViewMinYMargin;
    [_aiSidebar addSubview:_aiKeyBtn];

    NSScrollView *scroll = [[NSScrollView alloc] initWithFrame:NSMakeRect(12, 54, kAISidebarW - 24, H - 138)];
    scroll.hasVerticalScroller = YES;
    scroll.drawsBackground = NO;
    scroll.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;

    _aiOutputView = [[NSTextView alloc] initWithFrame:scroll.bounds];
    _aiOutputView.editable = NO;
    _aiOutputView.drawsBackground = NO;
    _aiOutputView.textColor = SB_Text();
    _aiOutputView.font = [NSFont systemFontOfSize:13];
    _aiOutputView.string = @"Ask Soul AI anything about the current page.\n\nPrivacy Guarantee: Page content is never sent anywhere unless you click an AI action.";
    scroll.documentView = _aiOutputView;
    [_aiSidebar addSubview:scroll];

    _aiInputField = [[NSTextField alloc] initWithFrame:NSMakeRect(12, 12, kAISidebarW - 24, 30)];
    _aiInputField.placeholderString = @"Ask about this page...";
    _aiInputField.target = self;
    _aiInputField.action = @selector(aiSendCustomPrompt);
    _aiInputField.autoresizingMask = NSViewWidthSizable | NSViewMaxYMargin;
    [_aiSidebar addSubview:_aiInputField];

    [_window.contentView addSubview:_aiSidebar];
}

- (NSButton *)createToolbarBtn:(NSRect)f title:(NSString *)t {
    NSButton *b = [[NSButton alloc] initWithFrame:f];
    b.title = t;
    b.bordered = NO;
    b.wantsLayer = YES;
    b.layer.cornerRadius = 5;
    [b setContentTintColor:SB_Text()];
    b.target = self;
    [_toolbar addSubview:b];
    return b;
}

// =============================================================================
#pragma mark - Tab Management
// =============================================================================

- (void)newTab {
    [self createTabWithConfiguration:nil privateMode:NO initialURL:nil];
}

- (void)newPrivateTab {
    [self createTabWithConfiguration:nil privateMode:YES initialURL:nil];
}

- (TabInfo *)createTabWithConfiguration:(WKWebViewConfiguration *)existingConfig
                            privateMode:(BOOL)privateMode
                             initialURL:(NSURL *)initialURL {
    TabInfo *info = [[TabInfo alloc] init];
    WKWebViewConfiguration *config = existingConfig;

    if (!config) {
        config = [[WKWebViewConfiguration alloc] init];
        config.websiteDataStore = privateMode
            ? [WKWebsiteDataStore nonPersistentDataStore]
            : [WKWebsiteDataStore defaultDataStore];
        config.preferences.javaScriptEnabled = YES;
        config.preferences.javaScriptCanOpenWindowsAutomatically = YES;
        config.allowsAirPlayForMediaPlayback = YES;
        config.mediaTypesRequiringUserActionForPlayback = WKAudiovisualMediaTypeNone;

        if (@available(macOS 10.15, *)) {
            config.preferences.fraudulentWebsiteWarningEnabled = YES;
        }
        if (@available(macOS 12.3, *)) {
            config.preferences.elementFullscreenEnabled = YES;
        }
        if (@available(macOS 11.3, *)) {
            config.upgradeKnownHostsToHTTPS = [SBPrivacyManager sharedManager].httpsUpgradeEnabled;
        }

        SBPrivacyManager *privacy = [SBPrivacyManager sharedManager];
        if (privacy.adBlockEnabled && privacy.contentRuleList) {
            [config.userContentController addContentRuleList:privacy.contentRuleList];
        }
        if (privacy.antiFingerprintEnabled) {
            [config.userContentController addUserScript:[privacy privacyUserScript]];
        }
    }

    info.webView = [[WKWebView alloc] initWithFrame:_webContainer.bounds configuration:config];
    info.webView.customUserAgent = @"Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Safari/605.1.15";
    info.webView.navigationDelegate = self;
    info.webView.UIDelegate = self;
    info.webView.allowsBackForwardNavigationGestures = YES;
    info.webView.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;

    [info.webView addObserver:self forKeyPath:@"estimatedProgress" options:NSKeyValueObservingOptionNew context:kSBProgressContext];
    [info.webView addObserver:self forKeyPath:@"title" options:NSKeyValueObservingOptionNew context:kSBTitleContext];
    [info.webView addObserver:self forKeyPath:@"loading" options:NSKeyValueObservingOptionNew context:kSBLoadingContext];

    [_tabs addObject:info];
    [self switchToTab:_tabs.count - 1];

    if (initialURL) {
        [info.webView loadRequest:[NSURLRequest requestWithURL:initialURL]];
    } else if (!existingConfig) {
        [self loadNewTabPageForTab:info isPrivate:privateMode];
    }

    return info;
}

- (void)switchToTab:(NSInteger)idx {
    if (idx < 0 || idx >= _tabs.count) return;
    if (_currentTab >= 0 && _currentTab < _tabs.count) {
        [_tabs[_currentTab].webView removeFromSuperview];
    }

    _currentTab = idx;
    _tabs[_currentTab].webView.frame = _webContainer.bounds;
    [_webContainer addSubview:_tabs[_currentTab].webView];

    [self refreshTabBar];
    [self syncToolbar];
}

- (void)closeCurrentTab {
    if (_currentTab >= 0) {
        [self closeTabAtIndex:_currentTab];
    }
}

- (void)closeTabAtIndex:(NSInteger)idx {
    if (idx < 0 || idx >= _tabs.count) return;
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
#pragma mark - Navigation & Actions
// =============================================================================

- (void)engineSelectionChanged:(NSPopUpButton *)sender {
    _currentEngine = (SBSearchEngine)sender.indexOfSelectedItem;
    if (_currentTab >= 0) {
        TabInfo *t = _tabs[_currentTab];
        NSString *urlStr = t.webView.URL.absoluteString;
        if (!urlStr.length || [urlStr isEqualToString:@"about:blank"]) {
            [self loadNewTabPageForTab:t isPrivate:NO];
        }
    }
}

- (void)goToURL {
    NSString *s = [_urlField.stringValue stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
    if (!s.length || _currentTab < 0) return;

    NSURL *targetURL = nil;
    if ([s hasPrefix:@"http://"] || [s hasPrefix:@"https://"] || [s hasPrefix:@"file://"]) {
        targetURL = [NSURL URLWithString:s];
    } else if ([s containsString:@"."] && ![s containsString:@" "]) {
        targetURL = [NSURL URLWithString:[@"https://" stringByAppendingString:s]];
    } else {
        NSString *base = SB_SearchURLForEngine(_currentEngine);
        NSMutableCharacterSet *allowed = [[NSCharacterSet URLQueryAllowedCharacterSet] mutableCopy];
        [allowed removeCharactersInString:@"&=+?#$"];
        NSString *escaped = [s stringByAddingPercentEncodingWithAllowedCharacters:allowed];
        targetURL = [NSURL URLWithString:[base stringByAppendingString:escaped ?: @""]];
    }

    if (targetURL) {
        targetURL = [[SBPrivacyManager sharedManager] sanitizedURLFromURL:targetURL];
        [_tabs[_currentTab].webView loadRequest:[NSURLRequest requestWithURL:targetURL]];
    }
    [_window makeFirstResponder:_webContainer];
}

- (void)goBack    { if (_currentTab >= 0) [_tabs[_currentTab].webView goBack]; }
- (void)goForward { if (_currentTab >= 0) [_tabs[_currentTab].webView goForward]; }
- (void)reloadPage{ if (_currentTab >= 0) [_tabs[_currentTab].webView reload]; }
- (void)focusURL  { [_window makeFirstResponder:_urlField]; [_urlField selectText:nil]; }

- (void)openDownloadsFolder {
    NSString *downloadsPath = [NSSearchPathForDirectoriesInDomains(NSDownloadsDirectory, NSUserDomainMask, YES) firstObject];
    if (downloadsPath) {
        [[NSWorkspace sharedWorkspace] openURL:[NSURL fileURLWithPath:downloadsPath]];
    }
}

- (void)toggleLanguage {
    SBLocalization *loc = [SBLocalization shared];
    loc.currentLanguage = (loc.currentLanguage == SBLanguageEnglish) ? SBLanguageTamazight : SBLanguageEnglish;
    _langBtn.title = (loc.currentLanguage == SBLanguageTamazight) ? @"ⵜⵎⵣ" : @"EN";
    _shieldBtn.title = SB_LOC(@"shield");
    _downloadsBtn.toolTip = SB_LOC(@"downloads");
    _aiHeaderLabel.stringValue = SB_LOC(@"ai_title");
    _aiSettingsBtn.title = SB_LOC(@"settings");
    _aiSumBtn.title = SB_LOC(@"summarize");
    _aiKeyBtn.title = SB_LOC(@"takeaways");
    _aiInputField.placeholderString = SB_LOC(@"ask_ai");
    if (_currentTab >= 0) {
        TabInfo *t = _tabs[_currentTab];
        NSString *urlStr = t.webView.URL.absoluteString;
        if (!urlStr.length || [urlStr isEqualToString:@"about:blank"]) {
            [self loadNewTabPageForTab:t isPrivate:NO];
        }
    }
}

- (void)zoomIn {
    if (_currentTab < 0) return;
    _tabs[_currentTab].webView.pageZoom = MIN(3.0, _tabs[_currentTab].webView.pageZoom + 0.1);
}

- (void)zoomOut {
    if (_currentTab < 0) return;
    _tabs[_currentTab].webView.pageZoom = MAX(0.5, _tabs[_currentTab].webView.pageZoom - 0.1);
}

- (void)zoomReset {
    if (_currentTab < 0) return;
    _tabs[_currentTab].webView.pageZoom = 1.0;
}

- (void)syncToolbar {
    if (_currentTab < 0) return;
    TabInfo *t = _tabs[_currentTab];

    NSString *urlStr = t.webView.URL.absoluteString ?: @"";
    if ([urlStr isEqualToString:@"about:blank"] || [urlStr hasPrefix:@"data:"]) {
        urlStr = @"";
    }

    if (_window.firstResponder != _urlField) {
        _urlField.stringValue = urlStr;
    }
    _backBtn.enabled = t.webView.canGoBack;
    _fwdBtn.enabled = t.webView.canGoForward;
}

- (void)loadNewTabPageForTab:(TabInfo *)tab isPrivate:(BOOL)isPrivate {
    NSString *engineName = SB_SearchNameForEngine(_currentEngine);
    NSString *engineBase = SB_SearchURLForEngine(_currentEngine);
    NSString *badge = isPrivate ? SB_LOC(@"private_badge") : SB_LOC(@"privacy_badge");
    NSString *placeholder = SB_LOC(@"search_placeholder");
    NSString *searchBtnText = SB_LOC(@"search_btn");

    NSString *html = [NSString stringWithFormat:
    @"<!DOCTYPE html><html><head><meta charset='utf-8'>"
    "<style>"
    "  body { background: #13181c; color: #e6ebf2; font-family: -apple-system, sans-serif; display: flex; flex-direction: column; align-items: center; justify-content: center; min-height: 100vh; margin: 0; }"
    "  .logo { font-size: 64px; margin-bottom: 10px; }"
    "  h1 { font-size: 28px; margin-bottom: 4px; font-weight: 600; }"
    "  .sub { font-size: 13px; color: #8797ab; margin-bottom: 30px; }"
    "  .bar { display: flex; gap: 10px; width: 520px; max-width: 90vw; }"
    "  input { flex: 1; height: 42px; background: #1e262d; border: 1.5px solid #2e3d4a; border-radius: 8px; color: #e6ebf2; font-size: 14px; padding: 0 14px; outline: none; }"
    "  input:focus { border-color: #fb7830; }"
    "  button { height: 42px; padding: 0 20px; background: #fb7830; color: #fff; border: none; border-radius: 8px; font-size: 14px; font-weight: 600; cursor: pointer; }"
    "</style></head><body>"
    "  <div class='logo'>🦁</div>"
    "  <h1>Soul Browser</h1>"
    "  <p class='sub'>%@ &bull; Search: %@</p>"
    "  <div class='bar'>"
    "    <input id='q' placeholder='%@' autofocus onkeydown=\"if(event.key==='Enter') { let v=this.value.trim(); if(v) window.location=v.includes('.')&&!v.includes(' ')?'https://'+v:'%@' + encodeURIComponent(v); }\">"
    "    <button onclick=\"let v=document.getElementById('q').value.trim(); if(v) window.location=v.includes('.')&&!v.includes(' ')?'https://'+v:'%@' + encodeURIComponent(v);\">%@</button>"
    "  </div>"
    "</body></html>", badge, engineName, placeholder, engineBase, engineBase, searchBtnText];

    [tab.webView loadHTMLString:html baseURL:nil];
}

// =============================================================================
#pragma mark - Privacy Shield & Data Clearing
// =============================================================================

- (void)showPrivacyPopover:(NSButton *)sender {
    SBPrivacyManager *pm = [SBPrivacyManager sharedManager];
    NSAlert *alert = [[NSAlert alloc] init];
    alert.messageText = @"Soul Privacy Shield";
    alert.informativeText = [NSString stringWithFormat:
        @"Ad & Tracker Blocker: %@\n"
        "HTTPS Upgrade: %@\n"
        "Tracking Param Stripping: %@\n"
        "Anti-Fingerprinting: %@",
        pm.adBlockEnabled ? @"ON" : @"OFF",
        pm.httpsUpgradeEnabled ? @"ON" : @"OFF",
        pm.stripTrackingParamsEnabled ? @"ON" : @"OFF",
        pm.antiFingerprintEnabled ? @"ON" : @"OFF"];
    [alert addButtonWithTitle:@"OK"];
    [alert addButtonWithTitle:@"Clear Browsing Data"];
    [alert beginSheetModalForWindow:_window completionHandler:^(NSModalResponse returnCode) {
        if (returnCode == NSAlertSecondButtonReturn) {
            [self clearBrowsingData];
        }
    }];
}

- (void)clearBrowsingData {
    [[SBPrivacyManager sharedManager] clearAllBrowsingDataWithCompletion:^{
        NSAlert *done = [[NSAlert alloc] init];
        done.messageText = @"Browsing Data Cleared";
        done.informativeText = @"All cookies, cache, and local website data have been removed.";
        [done beginSheetModalForWindow:self->_window completionHandler:nil];
    }];
}

// =============================================================================
#pragma mark - AI Assistant Actions
// =============================================================================

- (void)toggleAISidebar {
    _aiSidebarVisible = !_aiSidebarVisible;
    _aiSidebar.hidden = !_aiSidebarVisible;

    CGFloat W = _window.contentView.bounds.size.width;
    CGFloat H = _window.contentView.bounds.size.height - kTabBarH - kToolbarH;
    CGFloat webW = _aiSidebarVisible ? (W - kAISidebarW) : W;
    _webContainer.frame = NSMakeRect(0, 0, webW, H);
    if (_currentTab >= 0) {
        _tabs[_currentTab].webView.frame = _webContainer.bounds;
    }
}

- (void)aiSummarizePage {
    [self runAIWithPrompt:@"Provide a concise summary of this page."];
}

- (void)aiKeyTakeaways {
    [self runAIWithPrompt:@"List the key takeaways from this page as bullet points."];
}

- (void)aiSendCustomPrompt {
    NSString *prompt = [_aiInputField.stringValue stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (!prompt.length) return;
    _aiInputField.stringValue = @"";
    [self runAIWithPrompt:prompt];
}

- (void)runAIWithPrompt:(NSString *)prompt {
    if (_currentTab < 0) return;
    WKWebView *wv = _tabs[_currentTab].webView;
    NSString *title = wv.title ?: @"Current Page";
    _aiOutputView.string = @"Thinking...";

    [wv evaluateJavaScript:@"document.body ? document.body.innerText : ''" completionHandler:^(id result, NSError *error) {
        NSString *text = [result isKindOfClass:[NSString class]] ? result : @"";
        [[SBAIAssistant sharedAssistant] askWithPrompt:prompt pageTitle:title pageContent:text completion:^(NSString *responseText, NSError *aiErr) {
            if (aiErr) {
                self->_aiOutputView.string = [NSString stringWithFormat:@"Error: %@", aiErr.localizedDescription];
            } else {
                self->_aiOutputView.string = responseText ?: @"";
            }
        }];
    }];
}

- (void)showAISettings {
    NSAlert *alert = [[NSAlert alloc] init];
    alert.messageText = @"Soul AI Settings";
    alert.informativeText = @"Enter your OpenAI-compatible API Key (stored locally on your Mac, never shared):";
    NSSecureTextField *input = [[NSSecureTextField alloc] initWithFrame:NSMakeRect(0, 0, 300, 24)];
    input.stringValue = [SBAIAssistant sharedAssistant].apiKey ?: @"";
    alert.accessoryView = input;
    [alert addButtonWithTitle:@"Save"];
    [alert addButtonWithTitle:@"Cancel"];
    [alert beginSheetModalForWindow:_window completionHandler:^(NSModalResponse returnCode) {
        if (returnCode == NSAlertFirstButtonReturn) {
            [SBAIAssistant sharedAssistant].apiKey = input.stringValue;
        }
    }];
}

// =============================================================================
#pragma mark - KVO & WKNavigationDelegate
// =============================================================================

- (void)observeValueForKeyPath:(NSString *)keyPath ofObject:(id)object change:(NSDictionary *)change context:(void *)context {
    TabInfo *targetTab = nil;
    for (TabInfo *t in _tabs) {
        if (t.webView == object) { targetTab = t; break; }
    }
    if (!targetTab) return;

    BOOL isCurrent = (_currentTab >= 0 && _currentTab < _tabs.count && _tabs[_currentTab] == targetTab);

    if (context == kSBTitleContext) {
        NSString *webTitle = targetTab.webView.title;
        targetTab.title = webTitle.length ? webTitle : SB_LOC(@"new_tab");
        [self refreshTabBar];
        return;
    }

    if (!isCurrent) return;

    if (context == kSBProgressContext) {
        double p = targetTab.webView.estimatedProgress;
        _progressBar.frame = NSMakeRect(0, 0, _toolbar.frame.size.width * p, 2);
        _progressBar.alphaValue = (p >= 1.0) ? 0 : 1;
    } else if (context == kSBLoadingContext) {
        if (targetTab.webView.loading) {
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

- (void)webView:(WKWebView *)webView decidePolicyForNavigationAction:(WKNavigationAction *)navAction decisionHandler:(void (^)(WKNavigationActionPolicy))decisionHandler {
    if (navAction.targetFrame.isMainFrame &&
        navAction.navigationType == WKNavigationTypeLinkActivated &&
        [navAction.request.HTTPMethod isEqualToString:@"GET"]) {
        NSURL *origURL = navAction.request.URL;
        SBPrivacyManager *pm = [SBPrivacyManager sharedManager];
        BOOL prevUpgrade = pm.httpsUpgradeEnabled;
        pm.httpsUpgradeEnabled = NO; // Let WebKit handle HTTPS upgrade; only strip tracking params here
        NSURL *cleaned = [pm sanitizedURLFromURL:origURL];
        pm.httpsUpgradeEnabled = prevUpgrade;
        if (cleaned && ![cleaned.absoluteString isEqualToString:origURL.absoluteString]) {
            decisionHandler(WKNavigationActionPolicyCancel);
            [webView loadRequest:[NSURLRequest requestWithURL:cleaned]];
            return;
        }
    }
    decisionHandler(WKNavigationActionPolicyAllow);
}

- (void)webView:(WKWebView *)webView decidePolicyForNavigationResponse:(WKNavigationResponse *)navigationResponse decisionHandler:(void (^)(WKNavigationResponsePolicy))decisionHandler {
    if ([navigationResponse canShowMIMEType]) {
        decisionHandler(WKNavigationResponsePolicyAllow);
    } else {
        if (@available(macOS 11.3, *)) {
            decisionHandler(WKNavigationResponsePolicyDownload);
        } else {
            NSURL *downloadURL = navigationResponse.response.URL;
            NSString *filename = navigationResponse.response.suggestedFilename;
            [_downloadManager startDownloadWithURL:downloadURL suggestedFilename:filename];
            decisionHandler(WKNavigationResponsePolicyCancel);
        }
    }
}

- (void)webView:(WKWebView *)webView navigationResponse:(WKNavigationResponse *)navigationResponse didBecomeDownload:(WKDownload *)download API_AVAILABLE(macos(11.3)) {
    download.delegate = self;
}

- (void)download:(WKDownload *)download decideDestinationUsingResponse:(NSURLResponse *)response suggestedFilename:(NSString *)suggestedFilename completionHandler:(void (^)(NSURL * _Nullable))completionHandler API_AVAILABLE(macos(11.3)) {
    NSSavePanel *panel = [NSSavePanel savePanel];
    panel.nameFieldStringValue = suggestedFilename ?: @"download";
    [panel beginSheetModalForWindow:_window completionHandler:^(NSModalResponse result) {
        completionHandler(result == NSModalResponseOK ? panel.URL : nil);
    }];
}

- (void)download:(WKDownload *)download didFailWithError:(NSError *)error resumeData:(NSData *)resumeData API_AVAILABLE(macos(11.3)) {
    NSAlert *alert = [[NSAlert alloc] init];
    alert.messageText = @"Download Failed";
    alert.informativeText = error.localizedDescription ?: @"The download could not be completed.";
    [alert beginSheetModalForWindow:_window completionHandler:nil];
}

- (void)webView:(WKWebView *)webView didFailProvisionalNavigation:(WKNavigation *)navigation withError:(NSError *)error {
    if (error.code == NSURLErrorCancelled) return;
    NSString *errHTML = [NSString stringWithFormat:
        @"<html><body style='background:#13181c;color:#e6ebf2;font-family:-apple-system,sans-serif;padding:60px;'>"
        "<h2>Unable to Load Page</h2><p style='color:#8797ab;'>%@</p></body></html>",
        error.localizedDescription ?: @"Unknown network error."];
    [webView loadHTMLString:errHTML baseURL:nil];
}

// =============================================================================
#pragma mark - WKUIDelegate (Popups, Alerts, File Uploads)
// =============================================================================

- (WKWebView *)webView:(WKWebView *)webView createWebViewWithConfiguration:(WKWebViewConfiguration *)configuration forNavigationAction:(WKNavigationAction *)navigationAction windowFeatures:(WKWindowFeatures *)windowFeatures {
    // WebKit automatically loads navigationAction.request into the returned WKWebView
    TabInfo *newTab = [self createTabWithConfiguration:configuration privateMode:NO initialURL:nil];
    return newTab.webView;
}

- (void)webViewDidClose:(WKWebView *)webView {
    for (NSInteger i = 0; i < _tabs.count; i++) {
        if (_tabs[i].webView == webView) {
            [self closeTabAtIndex:i];
            break;
        }
    }
}

- (void)webView:(WKWebView *)webView runJavaScriptAlertPanelWithMessage:(NSString *)message initiatedByFrame:(WKFrameInfo *)frame completionHandler:(void (^)(void))completionHandler {
    NSAlert *alert = [[NSAlert alloc] init];
    alert.messageText = frame.request.URL.host ?: @"Page Alert";
    alert.informativeText = message ?: @"";
    [alert addButtonWithTitle:@"OK"];
    [alert beginSheetModalForWindow:_window completionHandler:^(NSModalResponse returnCode) {
        completionHandler();
    }];
}

- (void)webView:(WKWebView *)webView runJavaScriptConfirmPanelWithMessage:(NSString *)message initiatedByFrame:(WKFrameInfo *)frame completionHandler:(void (^)(BOOL))completionHandler {
    NSAlert *alert = [[NSAlert alloc] init];
    alert.messageText = frame.request.URL.host ?: @"Confirm";
    alert.informativeText = message ?: @"";
    [alert addButtonWithTitle:@"OK"];
    [alert addButtonWithTitle:@"Cancel"];
    [alert beginSheetModalForWindow:_window completionHandler:^(NSModalResponse returnCode) {
        completionHandler(returnCode == NSAlertFirstButtonReturn);
    }];
}

- (void)webView:(WKWebView *)webView runJavaScriptTextInputPanelWithPrompt:(NSString *)prompt defaultText:(NSString *)defaultText initiatedByFrame:(WKFrameInfo *)frame completionHandler:(void (^)(NSString *))completionHandler {
    NSAlert *alert = [[NSAlert alloc] init];
    alert.messageText = frame.request.URL.host ?: @"Prompt";
    alert.informativeText = prompt ?: @"";
    NSTextField *input = [[NSTextField alloc] initWithFrame:NSMakeRect(0, 0, 260, 24)];
    input.stringValue = defaultText ?: @"";
    alert.accessoryView = input;
    [alert addButtonWithTitle:@"OK"];
    [alert addButtonWithTitle:@"Cancel"];
    [alert beginSheetModalForWindow:_window completionHandler:^(NSModalResponse returnCode) {
        completionHandler(returnCode == NSAlertFirstButtonReturn ? input.stringValue : nil);
    }];
}

- (void)webView:(WKWebView *)webView runOpenPanelWithParameters:(WKOpenPanelParameters *)parameters initiatedByFrame:(WKFrameInfo *)frame completionHandler:(void (^)(NSArray<NSURL *> *))completionHandler {
    NSOpenPanel *panel = [NSOpenPanel openPanel];
    panel.allowsMultipleSelection = parameters.allowsMultipleSelection;
    panel.canChooseDirectories = parameters.allowsDirectories;
    panel.canChooseFiles = YES;
    [panel beginSheetModalForWindow:_window completionHandler:^(NSModalResponse result) {
        completionHandler(result == NSModalResponseOK ? panel.URLs : nil);
    }];
}

// =============================================================================
#pragma mark - TextField & Window Lifecycle
// =============================================================================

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
