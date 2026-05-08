// =============================================================================
//  AppDelegate.m
//  Soul Browser Implementation
// =============================================================================

#import "AppDelegate.h"
#import "Theme.h"
#import "TabInfo.h"

@implementation AppDelegate
{
    // ── Main window ───────────────────────────────────────────
    NSWindow *_window;

    // ── Layout views (stacked top→bottom) ────────────────────
    NSView *_tabBar;        // 40 px  – tab strip + "+" button
    NSView *_toolbar;       // 48 px  – nav buttons + URL bar + shield
    NSView *_progressBar;   // 3 px   – orange loading indicator
    NSView *_webContainer;  // fills remaining height

    // ── Toolbar controls ──────────────────────────────────────
    NSTextField *_urlField;    // address / search bar
    NSButton    *_backBtn;     // ◀ go back
    NSButton    *_fwdBtn;      // ▶ go forward
    NSButton    *_reloadBtn;   // ↺ reload / stop
    NSButton    *_shieldBtn;   // 🦁 N  – tracker blocker badge

    // ── Tab state ─────────────────────────────────────────────
    NSMutableArray<TabInfo *> *_tabs;   // ordered list of open tabs
    NSInteger _currentTab;              // index into _tabs (-1 = none)
}

// ================================================================
#pragma mark - Application Launch
// ================================================================

- (void)applicationDidFinishLaunching:(NSNotification *)notification
{
    // Force dark appearance so all system controls match our palette
    [NSApp setAppearance:[NSAppearance appearanceNamed:NSAppearanceNameDarkAqua]];

    // ── 1. Create main window ─────────────────────────────────
    NSRect frame = NSMakeRect(0, 0, 1200, 800);
    _window = [[NSWindow alloc]
        initWithContentRect:frame
                  styleMask:(NSWindowStyleMaskTitled           |
                             NSWindowStyleMaskClosable         |
                             NSWindowStyleMaskMiniaturizable   |
                             NSWindowStyleMaskResizable)
                    backing:NSBackingStoreBuffered
                      defer:NO];
    _window.title                      = @"Soul Browser";
    _window.delegate                   = self;
    _window.titlebarAppearsTransparent = YES;
    _window.movableByWindowBackground  = YES;
    _window.backgroundColor            = SB_Chrome();
    _window.minSize                    = NSMakeSize(800, 500);

    NSView *root        = _window.contentView;
    root.wantsLayer     = YES;
    root.layer.backgroundColor = SB_Chrome().CGColor;

    CGFloat W = frame.size.width, H = frame.size.height;

    // ── 2. Tab bar (top 40 px) ───────────────────────────────
    _tabBar = [[NSView alloc] initWithFrame:NSMakeRect(0, H - 40, W, 40)];
    _tabBar.wantsLayer              = YES;
    _tabBar.layer.backgroundColor   = SB_Chrome().CGColor;
    _tabBar.autoresizingMask        = NSViewWidthSizable | NSViewMinYMargin;
    [root addSubview:_tabBar];

    // ── 3. Toolbar (next 48 px) ──────────────────────────────
    _toolbar = [[NSView alloc] initWithFrame:NSMakeRect(0, H - 88, W, 48)];
    _toolbar.wantsLayer                  = YES;
    _toolbar.layer.backgroundColor       = SB_Toolbar().CGColor;
    _toolbar.layer.masksToBounds         = NO;
    _toolbar.autoresizingMask            = NSViewWidthSizable | NSViewMinYMargin;

    // 1-px separator between toolbar and web content
    NSView *sep = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, W, 1)];
    sep.wantsLayer             = YES;
    sep.layer.backgroundColor  = SB_Border().CGColor;
    sep.autoresizingMask       = NSViewWidthSizable;
    [_toolbar addSubview:sep];
    [root addSubview:_toolbar];

    // ── 4. Progress bar (3 px, child of toolbar) ─────────────
    _progressBar = [[NSView alloc] initWithFrame:NSMakeRect(0, -3, 0, 3)];
    _progressBar.wantsLayer            = YES;
    _progressBar.layer.backgroundColor = SB_Accent().CGColor;
    _progressBar.layer.cornerRadius    = 1.5;
    _progressBar.hidden                = YES;
    [_toolbar addSubview:_progressBar];

    // ── 5. Web container (fills below toolbar) ───────────────
    CGFloat webH = H - 88;
    _webContainer = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, W, webH)];
    _webContainer.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
    [root addSubview:_webContainer];

    // ── 6. Build toolbar controls ────────────────────────────
    [self buildToolbar];

    // ── 7. Build menu bar ────────────────────────────────────
    [self buildMenu];

    // ── 8. Initialize tab state ─────────────────────────────
    _tabs       = [[NSMutableArray alloc] init];
    _currentTab = -1;
    [self newTab];

    [_window center];
    [_window makeKeyAndOrderFront:nil];
}

// ================================================================
#pragma mark - Toolbar Builder
// ================================================================

- (void)buildToolbar
{
    CGFloat W  = _toolbar.frame.size.width;
    CGFloat cy = 24; // vertical centre of the 48-px toolbar

    // ── Back button ──────────────────────────────────────────
    _backBtn = [self toolbarButton:NSMakeRect(12, cy - 14, 30, 28)
                             title:@"◀" tip:@"Go Back (⌘[)"];
    [_backBtn setTarget:self]; [_backBtn setAction:@selector(goBack)];
    [_toolbar addSubview:_backBtn];

    // ── Forward button ───────────────────────────────────────
    _fwdBtn = [self toolbarButton:NSMakeRect(46, cy - 14, 30, 28)
                            title:@"▶" tip:@"Go Forward (⌘])"];
    [_fwdBtn setTarget:self]; [_fwdBtn setAction:@selector(goForward)];
    [_toolbar addSubview:_fwdBtn];

    // ── Reload button ────────────────────────────────────────
    _reloadBtn = [self toolbarButton:NSMakeRect(80, cy - 14, 30, 28)
                               title:@"↺" tip:@"Reload (⌘R)"];
    [_reloadBtn setTarget:self]; [_reloadBtn setAction:@selector(reloadPage)];
    [_toolbar addSubview:_reloadBtn];

    // ── Home button ──────────────────────────────────────────
    NSButton *homeBtn = [self toolbarButton:NSMakeRect(114, cy - 14, 30, 28)
                                      title:@"⌂" tip:@"New Tab Page"];
    [homeBtn setTarget:self]; [homeBtn setAction:@selector(goHome)];
    [_toolbar addSubview:homeBtn];

    // ── URL / search bar (stretches with window) ─────────────
    CGFloat urlX = 152, urlW = W - urlX - 104, urlH = 30;
    _urlField = [[NSTextField alloc]
        initWithFrame:NSMakeRect(urlX, cy - urlH / 2, urlW, urlH)];
    _urlField.placeholderString  = @"Search with DuckDuckGo or enter URL";
    _urlField.drawsBackground    = YES;
    _urlField.backgroundColor    = SB_URLBar();
    _urlField.textColor          = SB_Text();
    _urlField.font               = [NSFont systemFontOfSize:13];
    _urlField.bezelStyle         = NSTextFieldRoundedBezel;
    _urlField.focusRingType      = NSFocusRingTypeNone;
    _urlField.target             = self;
    _urlField.action             = @selector(goToURL);
    _urlField.autoresizingMask   = NSViewWidthSizable | NSViewMinYMargin;
    [_toolbar addSubview:_urlField];

    // ── Shield / blocker badge ───────────────────────────────
    _shieldBtn = [self toolbarButton:NSMakeRect(W - 100, cy - 14, 92, 28)
                               title:@"🦁  0" tip:@"Trackers & ads blocked"];
    _shieldBtn.font                  = [NSFont systemFontOfSize:11
                                                       weight:NSFontWeightSemibold];
    _shieldBtn.layer.backgroundColor = SB_TabActive().CGColor;
    _shieldBtn.layer.cornerRadius    = 6;
    _shieldBtn.autoresizingMask      = NSViewMinXMargin | NSViewMinYMargin;
    [_toolbar addSubview:_shieldBtn];
}

// Helper: create a dark-themed toolbar button
- (NSButton *)toolbarButton:(NSRect)frame title:(NSString *)title tip:(NSString *)tip
{
    NSButton *btn    = [[NSButton alloc] initWithFrame:frame];
    btn.title        = title;
    btn.toolTip      = tip;
    btn.bordered     = NO;
    btn.wantsLayer   = YES;
    btn.layer.cornerRadius       = 6;
    btn.layer.backgroundColor    = [NSColor clearColor].CGColor;
    [btn setContentTintColor:SB_Text()];
    btn.font         = [NSFont systemFontOfSize:15 weight:NSFontWeightMedium];
    btn.autoresizingMask = NSViewMinYMargin;
    return btn;
}

// ================================================================
#pragma mark - Menu Builder
// ================================================================

- (void)buildMenu
{
    NSMenu *bar     = [[NSMenu alloc] init];
    NSMenu *appMenu = [[NSMenu alloc] init];
    NSMenu *navMenu = [[NSMenu alloc] initWithTitle:@"Navigation"];

    NSMenuItem *appItem = [[NSMenuItem alloc] init];
    [appItem setSubmenu:appMenu];
    [bar addItem:appItem];
    [appMenu addItemWithTitle:@"Quit Soul Browser"
                       action:@selector(terminate:)
                keyEquivalent:@"q"];

    NSMenuItem *navItem = [[NSMenuItem alloc] initWithTitle:@"Navigation"
                                                     action:nil
                                              keyEquivalent:@""];
    [navItem setSubmenu:navMenu];
    [bar addItem:navItem];

    [navMenu addItemWithTitle:@"New Tab"      action:@selector(newTab)      keyEquivalent:@"t"];
    [navMenu addItemWithTitle:@"Reload"       action:@selector(reloadPage)  keyEquivalent:@"r"];
    [navMenu addItemWithTitle:@"Focus URL Bar"action:@selector(focusURL)    keyEquivalent:@"l"];
    [navMenu addItemWithTitle:@"Back"         action:@selector(goBack)      keyEquivalent:@"["];
    [navMenu addItemWithTitle:@"Forward"      action:@selector(goForward)   keyEquivalent:@"]"];

    [NSApp setMainMenu:bar];
}

// ================================================================
#pragma mark - Tab Management
// ================================================================

- (void)newTab
{
    WKWebViewConfiguration *config = [[WKWebViewConfiguration alloc] init];

    WKWebView *wv = [[WKWebView alloc]
        initWithFrame:_webContainer.bounds
        configuration:config];

    wv.customUserAgent = @"Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36";
    wv.navigationDelegate  = self;
    wv.autoresizingMask    = NSViewWidthSizable | NSViewHeightSizable;

    [wv addObserver:self
         forKeyPath:@"estimatedProgress"
            options:NSKeyValueObservingOptionNew
            context:NULL];

    TabInfo *info = [[TabInfo alloc] init];
    info.webView  = wv;
    [_tabs addObject:info];

    [self switchToTab:(NSInteger)_tabs.count - 1];
    [self loadNewTabPage];
    [self refreshTabBar];
}

- (void)switchToTab:(NSInteger)index
{
    if (index < 0 || index >= (NSInteger)_tabs.count) return;

    if (_currentTab >= 0)
        [_tabs[_currentTab].webView removeFromSuperview];

    _currentTab = index;
    WKWebView *wv = _tabs[index].webView;

    [_webContainer addSubview:wv];
    wv.frame = _webContainer.bounds;

    [self syncToolbar];
    [self refreshTabBar];
}

- (void)closeTabAtIndex:(NSInteger)idx
{
    if ((NSInteger)_tabs.count == 1) {
        [_window close];
        return;
    }

    [_tabs[idx].webView removeObserver:self forKeyPath:@"estimatedProgress"];
    [_tabs[idx].webView removeFromSuperview];
    [_tabs removeObjectAtIndex:idx];

    NSInteger next = _currentTab;
    if (idx < _currentTab)         next = _currentTab - 1;
    else if (idx == _currentTab)   next = MIN(idx, (NSInteger)_tabs.count - 1);

    _currentTab = -1;
    [self switchToTab:next];
}

- (void)refreshTabBar
{
    for (NSView *v in _tabBar.subviews.copy)
        [v removeFromSuperview];

    CGFloat tabW = 160, gap = 2, tabH = 30, tabY = 5;

    for (NSInteger i = 0; i < (NSInteger)_tabs.count; i++) {
        TabInfo *info  = _tabs[i];
        BOOL    active = (i == _currentTab);

        // ── Tab background pill ──────────────────────────────
        NSView *bg = [[NSView alloc]
            initWithFrame:NSMakeRect(i * (tabW + gap) + 4, tabY, tabW, tabH)];
        bg.wantsLayer                 = YES;
        bg.layer.backgroundColor     = active ? SB_TabActive().CGColor
                                               : [NSColor clearColor].CGColor;
        bg.layer.cornerRadius         = 7;
        [_tabBar addSubview:bg];

        // ── Page title ───────────────────────────────────────
        NSTextField *lbl = [[NSTextField alloc]
            initWithFrame:NSMakeRect(10, 7, tabW - 32, 16)];
        lbl.stringValue     = info.title.length ? info.title : @"New Tab";
        lbl.editable        = NO;
        lbl.bordered        = NO;
        lbl.drawsBackground = NO;
        lbl.textColor       = active ? SB_Text() : SB_Muted();
        lbl.font            = [NSFont systemFontOfSize:11
                                              weight:NSFontWeightMedium];
        lbl.lineBreakMode   = NSLineBreakByTruncatingTail;
        [bg addSubview:lbl];

        // ── Click target for tab ─────────────────────────────
        NSButton *tap = [[NSButton alloc] initWithFrame:NSMakeRect(0, 0, tabW - 24, tabH)];
        tap.title     = @"";
        tap.bordered  = NO;
        tap.tag       = i;
        tap.target    = self;
        tap.action    = @selector(onTabClicked:);
        [bg addSubview:tap];

        // ── Close button (×) ─────────────────────────────────
        NSButton *cls = [[NSButton alloc]
            initWithFrame:NSMakeRect(tabW - 22, (tabH - 16) / 2, 16, 16)];
        cls.title  = @"×";
        cls.bordered = NO;
        cls.font   = [NSFont systemFontOfSize:12 weight:NSFontWeightLight];
        [cls setContentTintColor:SB_Muted()];
        cls.tag    = i;
        cls.target = self;
        cls.action = @selector(onTabClose:);
        [bg addSubview:cls];

        // ── Active tab underline ─────────────────────────────
        if (active) {
            NSView *line = [[NSView alloc]
                initWithFrame:NSMakeRect(12, 1, tabW - 24, 2)];
            line.wantsLayer              = YES;
            line.layer.backgroundColor   = SB_Accent().CGColor;
            line.layer.cornerRadius      = 1;
            [bg addSubview:line];
        }
    }

    // ── "+" New Tab button ───────────────────────────────────
    NSButton *add = [[NSButton alloc]
        initWithFrame:NSMakeRect((NSInteger)_tabs.count * (tabW + gap) + 8,
                                 tabY + 3, 26, 24)];
    add.title    = @"+";
    add.bordered = NO;
    add.font     = [NSFont systemFontOfSize:17 weight:NSFontWeightLight];
    [add setContentTintColor:SB_Muted()];
    add.target   = self;
    add.action   = @selector(newTab);
    [_tabBar addSubview:add];
}

- (void)onTabClicked:(NSButton *)sender { [self switchToTab:sender.tag]; }
- (void)onTabClose:(NSButton *)sender   { [self closeTabAtIndex:sender.tag]; }

// ================================================================
#pragma mark - Toolbar Sync
// ================================================================

- (void)syncToolbar
{
    if (_currentTab < 0) return;
    TabInfo *tab = _tabs[_currentTab];

    NSString *urlStr = tab.webView.URL.absoluteString ?: @"";
    if ([urlStr isEqualToString:@"about:blank"] || [urlStr hasPrefix:@"data:"])
        urlStr = @"";
    [_urlField setStringValue:urlStr];

    _backBtn.enabled = tab.webView.canGoBack;
    _fwdBtn.enabled  = tab.webView.canGoForward;

    [_shieldBtn setTitle:[NSString stringWithFormat:@"🦁  %ld", tab.blockedCount]];
}

// ================================================================
#pragma mark - Navigation Actions
// ================================================================

- (void)goToURL
{
    if (_currentTab < 0) return;
    NSString *input = [[_urlField stringValue]
        stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceCharacterSet];
    if (!input.length) return;

    NSURL *url = [self resolveInput:input];
    [_tabs[_currentTab].webView loadRequest:[NSURLRequest requestWithURL:url]];
}

- (NSURL *)resolveInput:(NSString *)raw
{
    if ([raw hasPrefix:@"http://"] || [raw hasPrefix:@"https://"] ||
        [raw hasPrefix:@"file://"])
        return [NSURL URLWithString:raw];

    if ([raw containsString:@"."] && ![raw containsString:@" "])
        return [NSURL URLWithString:[@"https://" stringByAppendingString:raw]];

    NSString *encoded = [raw stringByAddingPercentEncodingWithAllowedCharacters:
                         NSCharacterSet.URLQueryAllowedCharacterSet];
    return [NSURL URLWithString:
            [@"https://duckduckgo.com/?q=" stringByAppendingString:encoded]];
}

- (void)goBack    { if (_currentTab >= 0) [_tabs[_currentTab].webView goBack]; }
- (void)goForward { if (_currentTab >= 0) [_tabs[_currentTab].webView goForward]; }
- (void)reloadPage { if (_currentTab >= 0) [_tabs[_currentTab].webView reload]; }
- (void)goHome { [self loadNewTabPage]; }

- (void)focusURL {
    [_window makeFirstResponder:_urlField];
    [_urlField selectText:nil];
}

// ================================================================
#pragma mark - New Tab Page
// ================================================================

- (void)loadNewTabPage
{
    if (_currentTab < 0) return;

    NSString *html =
    @"<!DOCTYPE html><html lang='en'><head><meta charset='utf-8'>"
    "<style>"
    "  *, *::before, *::after { box-sizing: border-box; margin: 0; padding: 0; }"
    "  :root {"
    "    --bg:   #13181c;"
    "    --card: #1e262d;"
    "    --border:#2e3d4a;"
    "    --accent:#fb7830;"
    "    --text:  #e6ebf2;"
    "    --muted: #8797ab;"
    "  }"
    "  body {"
    "    background: var(--bg); color: var(--text);"
    "    font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', sans-serif;"
    "    display: flex; flex-direction: column;"
    "    align-items: center; justify-content: center;"
    "    min-height: 100vh; gap: 0;"
    "  }"
    "  .logo  { font-size: 72px; line-height: 1; margin-bottom: 20px; }"
    "  h1     { font-size: 26px; font-weight: 700; letter-spacing: -.5px; margin-bottom: 6px; }"
    "  .sub   { font-size: 13px; color: var(--muted); margin-bottom: 36px; }"
    "  .bar   { display: flex; gap: 10px; width: 520px; }"
    "  input  {"
    "    flex: 1; height: 44px; background: var(--card);"
    "    border: 1.5px solid var(--border); border-radius: 10px;"
    "    color: var(--text); font-size: 15px; padding: 0 16px; outline: none;"
    "    transition: border-color .2s;"
    "  }"
    "  input:focus { border-color: var(--accent); }"
    "  button {"
    "    height: 44px; padding: 0 22px; background: var(--accent);"
    "    color: #fff; border: none; border-radius: 10px;"
    "    font-size: 14px; font-weight: 700; cursor: pointer;"
    "    transition: background .2s, transform .1s;"
    "  }"
    "  button:hover  { background: #e56920; }"
    "  button:active { transform: scale(.97); }"
    "  .stats { display: flex; gap: 48px; margin-top: 52px; }"
    "  .stat  { text-align: center; }"
    "  .stat-n { font-size: 22px; font-weight: 800; color: var(--accent); }"
    "  .stat-l { font-size: 10px; color: var(--muted); letter-spacing: .08em; margin-top: 4px; }"
    "</style></head><body>"
    "<div class='logo'>🦁</div>"
    "<h1>Soul Browser</h1>"
    "<p class='sub'>Privacy-first · WebKit engine · Built with Objective-C</p>"
    "<div class='bar'>"
    "  <input id='q' placeholder='Search DuckDuckGo or enter a URL…' autofocus"
    "    onkeydown=\"if(event.key==='Enter'){"
    "      var v=document.getElementById('q').value.trim();"
    "      window.location = v.includes('.')?'https://'+v:'https://duckduckgo.com/?q='+encodeURIComponent(v);"
    "    }\">"
    "  <button onclick=\""
    "    var v=document.getElementById('q').value.trim();"
    "    window.location = v.includes('.')?'https://'+v:'https://duckduckgo.com/?q='+encodeURIComponent(v);"
    "  \">Search</button>"
    "</div>"
    "<div class='stats'>"
    "  <div class='stat'><div class='stat-n'>WebKit</div><div class='stat-l'>ENGINE</div></div>"
    "  <div class='stat'><div class='stat-n'>0 Blocked</div><div class='stat-l'>THIS PAGE</div></div>"
    "  <div class='stat'><div class='stat-n'>DuckDuckGo</div><div class='stat-l'>DEFAULT SEARCH</div></div>"
    "</div>"
    "</body></html>";

    [_tabs[_currentTab].webView loadHTMLString:html baseURL:nil];
}

// ================================================================
#pragma mark - KVO – Progress Bar
// ================================================================

- (void)observeValueForKeyPath:(NSString *)keyPath
                      ofObject:(id)object
                        change:(NSDictionary *)change
                       context:(void *)context
{
    if (![keyPath isEqualToString:@"estimatedProgress"]) return;
    if (_currentTab < 0 || object != _tabs[_currentTab].webView) return;

    double progress = _tabs[_currentTab].webView.estimatedProgress;
    CGFloat barW    = _toolbar.frame.size.width * (CGFloat)progress;

    _progressBar.hidden = (progress <= 0.0);

    [NSAnimationContext runAnimationGroup:^(NSAnimationContext *ctx) {
        ctx.duration = 0.2;
        [self->_progressBar.animator setFrame:NSMakeRect(0, -3, barW, 3)];
    } completionHandler:nil];
}

// ================================================================
#pragma mark - WKNavigationDelegate
// ================================================================

- (void)webView:(WKWebView *)webView
decidePolicyForNavigationAction:(WKNavigationAction *)navigationAction
decisionHandler:(void (^)(WKNavigationActionPolicy))decisionHandler
{
    // For now, allow all navigation
    decisionHandler(WKNavigationActionPolicyAllow);
}

- (void)webView:(WKWebView *)webView
didCommitNavigation:(WKNavigation *)navigation
{
    if (_currentTab >= 0 && _tabs[_currentTab].webView == webView) {
        [self syncToolbar];
        _progressBar.hidden = NO;
    }
}

- (void)webView:(WKWebView *)webView
didFinishNavigation:(WKNavigation *)navigation
{
    [webView evaluateJavaScript:@"document.title"
              completionHandler:^(id result, NSError *err) {
        NSString *title = ([result isKindOfClass:[NSString class]] && [result length])
                          ? result : @"Untitled";

        for (TabInfo *tab in self->_tabs) {
            if (tab.webView == webView) {
                tab.title = title;
                break;
            }
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            [self refreshTabBar];
        });
    }];

    _progressBar.hidden = YES;
    [self syncToolbar];
}

- (void)webView:(WKWebView *)webView
didFailNavigation:(WKNavigation *)navigation
      withError:(NSError *)error
{
    _progressBar.hidden = YES;
}

- (void)webView:(WKWebView *)webView
didFailProvisionalNavigation:(WKNavigation *)navigation
      withError:(NSError *)error
{
    _progressBar.hidden = YES;
}

// ================================================================
#pragma mark - Window Delegate
// ================================================================

- (void)windowWillClose:(NSNotification *)notification
{
    for (TabInfo *tab in _tabs)
        [tab.webView removeObserver:self forKeyPath:@"estimatedProgress"];
}

- (BOOL)applicationShouldTerminateAfterLastWindowClosed:(NSApplication *)app
{
    return YES;
}

@end
