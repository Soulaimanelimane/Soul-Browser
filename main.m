// ================================================================
//  SoulBrowser.m
//  A Brave-inspired macOS web browser built with Objective-C + WebKit
//
//  Architecture:
//    TabInfo      – Lightweight model pairing a WKWebView with its
//                   display title and blocked-request count.
//    AppDelegate  – Single-controller: window, toolbar, tab bar,
//                   navigation, ad/tracker blocking, KVO progress.
//
//  Build (Terminal):
//    clang -framework Cocoa -framework WebKit SoulBrowser.m \
//          -o SoulBrowser && ./SoulBrowser
// ================================================================

#import <Cocoa/Cocoa.h>
#import <WebKit/WebKit.h>


// ================================================================
#pragma mark - Brave-Inspired Color Palette
// ================================================================
// Centralised color helpers — change any value here to retheme
// the entire browser without hunting through layout code.

static NSColor *SB_Chrome()     { return [NSColor colorWithRed:0.10 green:0.12 blue:0.14 alpha:1]; } // #191f24  – window chrome
static NSColor *SB_Toolbar()    { return [NSColor colorWithRed:0.13 green:0.16 blue:0.19 alpha:1]; } // #212930  – toolbar strip
static NSColor *SB_TabActive()  { return [NSColor colorWithRed:0.17 green:0.21 blue:0.25 alpha:1]; } // #2b3540  – selected tab
static NSColor *SB_URLBar()     { return [NSColor colorWithRed:0.11 green:0.14 blue:0.17 alpha:1]; } // #1c242b  – address bar bg
static NSColor *SB_Accent()     { return [NSColor colorWithRed:0.98 green:0.47 blue:0.19 alpha:1]; } // #fb7830  – Brave orange
static NSColor *SB_Text()       { return [NSColor colorWithRed:0.90 green:0.92 blue:0.95 alpha:1]; } // #e6ebf2  – primary text
static NSColor *SB_Muted()      { return [NSColor colorWithRed:0.53 green:0.59 blue:0.67 alpha:1]; } // #8797ab  – secondary text
static NSColor *SB_Border()     { return [NSColor colorWithRed:0.21 green:0.26 blue:0.31 alpha:1]; } // #35424f  – dividers


// ================================================================
#pragma mark - TabInfo Model
// ================================================================
// Each browser tab is represented by one TabInfo object.
// It holds the live WKWebView, the page title shown in the
// tab strip, and a running count of blocked network requests.

@interface TabInfo : NSObject
@property (nonatomic, strong) WKWebView *webView;      // the actual web engine
@property (nonatomic, copy)   NSString  *title;        // current page <title>
@property (nonatomic, assign) NSInteger  blockedCount; // ads/trackers blocked
@end

@implementation TabInfo
- (instancetype)init {
    self = [super init];
    if (self) {
        _title        = @"New Tab";
        _blockedCount = 0;
    }
    return self;
}
@end


// ================================================================
#pragma mark - AppDelegate Interface
// ================================================================

@interface AppDelegate : NSObject <NSApplicationDelegate,
                                   WKNavigationDelegate,
                                   NSWindowDelegate>
{
    // ── Main window ───────────────────────────────────────────
    NSWindow *_window;

    // ── Layout views (stacked top→bottom) ────────────────────
    NSView *_tabBar;        // 40 px  – tab strip + "+" button
    NSView *_toolbar;       // 48 px  – nav buttons + URL bar + shield
    NSView *_progressBar;   // 3 px   – orange loading indicator (child of toolbar)
    NSView *_webContainer;  // fills remaining height – hosts the active WKWebView

    // ── Toolbar controls ──────────────────────────────────────
    NSTextField *_urlField;    // address / search bar
    NSButton    *_backBtn;     // ◀ go back
    NSButton    *_fwdBtn;      // ▶ go forward
    NSButton    *_reloadBtn;   // ↺ reload / stop
    NSButton    *_shieldBtn;   // 🦁 N  – Brave-shields badge

    // ── Tab state ─────────────────────────────────────────────
    NSMutableArray<TabInfo *> *_tabs;   // ordered list of open tabs
    NSInteger _currentTab;              // index into _tabs (-1 = none)
}
@end


// ================================================================
#pragma mark - AppDelegate Implementation
// ================================================================

@implementation AppDelegate


// ----------------------------------------------------------------
#pragma mark  Blocklist
// ----------------------------------------------------------------
// Any navigation request whose URL contains one of these substrings
// is silently cancelled and counted in the tab's blockedCount.
// This list covers the most common ad networks and tracker beacons.

- (NSArray<NSString *> *)blocklist {
    return @[
        // ── Google ad infrastructure ─────────────────────────
        @"doubleclick.net",       @"googlesyndication.com",
        @"adservice.google.",     @"googleadservices.com",
        @"pagead2.googlesyndication",

        // ── Major ad networks ─────────────────────────────────
        @"ads.pubmatic.com",      @"amazon-adsystem.com",
        @"criteo.com",            @"taboola.com",
        @"outbrain.com",          @"revcontent.com",
        @"moatads.com",           @"media.net",

        // ── Analytics & telemetry ─────────────────────────────
        @"google-analytics.com",  @"googletagmanager.com",
        @"hotjar.com",            @"mixpanel.com",
        @"segment.io",            @"segment.com",
        @"quantserve.com",        @"scorecardresearch.com",
        @"omtrdc.net",            @"fullstory.com",

        // ── Social tracking pixels ────────────────────────────
        @"facebook.com/tr",       @"connect.facebook.net",
        @"analytics.twitter.com", @"bat.bing.com",
        @"snap.licdn.com",

        // ── Generic patterns ──────────────────────────────────
        @"tracker",               @"telemetry",
        @"pixel.gif",             @"beacon.min.js",
        @"/ads/",                 @"/ad/",
    ];
}


// ================================================================
#pragma mark - Application Launch
// ================================================================

- (void)applicationDidFinishLaunching:(NSNotification *)notification
{
    // ── 1. Force dark appearance ──────────────────────────────
    // This makes all standard AppKit controls (buttons, text fields,
    // scroll bars) render in dark mode automatically, so our
    // custom dark palette integrates seamlessly.
    [NSApp setAppearance:[NSAppearance appearanceNamed:NSAppearanceNameDarkAqua]];

    // ── 2. Create the main window ─────────────────────────────
    NSRect frame = NSMakeRect(0, 0, 4000, 1530);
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
    _window.minSize                    = NSMakeSize(700, 450);

    // Paint the content view background
    NSView *root        = _window.contentView;
    root.wantsLayer     = YES;
    root.layer.backgroundColor = SB_Chrome().CGColor;

    CGFloat W = frame.size.width, H = frame.size.height;

    // ── 3. Tab bar – top 40 px ───────────────────────────────
    // NSViewMinYMargin keeps it pinned to the top as the window resizes.
    // NSViewWidthSizable stretches it horizontally.
    _tabBar = [[NSView alloc] initWithFrame:NSMakeRect(0, H - 40, W, 40)];
    _tabBar.wantsLayer              = YES;
    _tabBar.layer.backgroundColor   = SB_Chrome().CGColor;
    _tabBar.autoresizingMask        = NSViewWidthSizable | NSViewMinYMargin;
    [root addSubview:_tabBar];

    // ── 4. Toolbar – next 48 px ───────────────────────────────
    // Same autoresizing strategy as the tab bar.
    // masksToBounds = NO lets the 3-px progress bar bleed below
    // the toolbar boundary without being clipped.
    _toolbar = [[NSView alloc] initWithFrame:NSMakeRect(0, H - 88, W, 48)];
    _toolbar.wantsLayer                  = YES;
    _toolbar.layer.backgroundColor       = SB_Toolbar().CGColor;
    _toolbar.layer.masksToBounds         = NO;   // ← progress bar can overflow
    _toolbar.autoresizingMask            = NSViewWidthSizable | NSViewMinYMargin;

    // 1-px bottom separator between toolbar and web content
    NSView *sep = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, W, 1)];
    sep.wantsLayer             = YES;
    sep.layer.backgroundColor  = SB_Border().CGColor;
    sep.autoresizingMask       = NSViewWidthSizable;
    [_toolbar addSubview:sep];
    [root addSubview:_toolbar];

    // ── 5. Progress bar – 3 px, child of toolbar ─────────────
    // Width starts at 0 and is animated toward the toolbar's full
    // width as WKWebView.estimatedProgress changes (KVO below).
    _progressBar = [[NSView alloc] initWithFrame:NSMakeRect(0, -3, 0, 3)];
    _progressBar.wantsLayer            = YES;
    _progressBar.layer.backgroundColor = SB_Accent().CGColor;
    _progressBar.layer.cornerRadius    = 1.5;
    _progressBar.hidden                = YES;
    [_toolbar addSubview:_progressBar];

    // ── 6. Web container – fills everything below toolbar ────
    CGFloat webH = H - 88;
    _webContainer = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, W, webH)];
    _webContainer.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
    [root addSubview:_webContainer];

    // ── 7. Build toolbar controls (buttons + URL bar) ─────────
    [self buildToolbar];

    // ── 8. Keyboard shortcuts via app menu ────────────────────
    [self buildMenu];

    // ── 9. Open first tab ─────────────────────────────────────
    _tabs       = [[NSMutableArray alloc] init];
    _currentTab = -1;
    [self newTab];

    [_window center];
    [_window makeKeyAndOrderFront:nil];
}


// ================================================================
#pragma mark - Toolbar Builder
// ================================================================
// Creates and positions every control inside _toolbar.
// Called once during launch; controls are repositioned by their
// autoresizingMask when the window is resized.

- (void)buildToolbar
{
    CGFloat W  = _toolbar.frame.size.width;
    CGFloat cy = 24; // vertical centre of the 48-px toolbar

    // ── Back button ───────────────────────────────────────────
    _backBtn = [self toolbarButton:NSMakeRect(12, cy - 14, 30, 28)
                             title:@"◀" tip:@"Go Back (⌘[)"];
    [_backBtn setTarget:self]; [_backBtn setAction:@selector(goBack)];
    [_toolbar addSubview:_backBtn];

    // ── Forward button ────────────────────────────────────────
    _fwdBtn = [self toolbarButton:NSMakeRect(46, cy - 14, 30, 28)
                            title:@"▶" tip:@"Go Forward (⌘])"];
    [_fwdBtn setTarget:self]; [_fwdBtn setAction:@selector(goForward)];
    [_toolbar addSubview:_fwdBtn];

    // ── Reload button ─────────────────────────────────────────
    _reloadBtn = [self toolbarButton:NSMakeRect(80, cy - 14, 30, 28)
                               title:@"↺" tip:@"Reload (⌘R)"];
    [_reloadBtn setTarget:self]; [_reloadBtn setAction:@selector(reloadPage)];
    [_toolbar addSubview:_reloadBtn];

    // ── Home button ───────────────────────────────────────────
    NSButton *homeBtn = [self toolbarButton:NSMakeRect(114, cy - 14, 30, 28)
                                      title:@"⌂" tip:@"New Tab Page"];
    [homeBtn setTarget:self]; [homeBtn setAction:@selector(goHome)];
    [_toolbar addSubview:homeBtn];

    // ── URL / search bar (stretches with window) ──────────────
    // NSViewWidthSizable is key — the field grows as the window widens.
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
    _urlField.action             = @selector(goToURL); // fires on ↩ Enter
    _urlField.autoresizingMask   = NSViewWidthSizable | NSViewMinYMargin;
    [_toolbar addSubview:_urlField];

    // ── Shield / blocker badge ────────────────────────────────
    // Shows the Brave lion 🦁 and the number of requests blocked
    // on the current page. Pinned to the right edge of the toolbar.
    _shieldBtn = [self toolbarButton:NSMakeRect(W - 100, cy - 14, 92, 28)
                               title:@"🦁  0" tip:@"Soul Shields – ads & trackers blocked"];
    _shieldBtn.font                     = [NSFont systemFontOfSize:11
                                                           weight:NSFontWeightSemibold];
    _shieldBtn.layer.backgroundColor    = SB_TabActive().CGColor;
    _shieldBtn.layer.cornerRadius       = 6;
    _shieldBtn.autoresizingMask         = NSViewMinXMargin | NSViewMinYMargin;
    [_toolbar addSubview:_shieldBtn];
}

// Helper: creates a minimal, dark-transparent toolbar button.
// Subviews that don't specify autoresizingMask here are fine because
// buildToolbar is only called once with the initial frame width.

- (NSButton *)toolbarButton:(NSRect)frame title:(NSString *)title tip:(NSString *)tip
{
    NSButton *btn    = [[NSButton alloc] initWithFrame:frame];
    btn.title        = title;
    btn.toolTip      = tip;
    btn.bordered     = NO;
    btn.wantsLayer   = YES;
    btn.layer.cornerRadius   = 6;
    btn.layer.backgroundColor = [NSColor clearColor].CGColor;
    [btn setContentTintColor:SB_Text()];
    btn.font         = [NSFont systemFontOfSize:15 weight:NSFontWeightMedium];
    btn.autoresizingMask = NSViewMinYMargin; // stays vertically centred
    return btn;
}


// ================================================================
#pragma mark - Application Menu (Keyboard Shortcuts)
// ================================================================
// A minimal menu bar so system-standard shortcuts work.
// Cmd+T → new tab | Cmd+L → focus URL bar | Cmd+R → reload
// Cmd+[ → back    | Cmd+] → forward

- (void)buildMenu
{
    NSMenu *bar     = [[NSMenu alloc] init];
    NSMenu *appMenu = [[NSMenu alloc] init];
    NSMenu *navMenu = [[NSMenu alloc] initWithTitle:@"Navigation"];

    // ── Soul Browser menu ─────────────────────────────────────
    NSMenuItem *appItem = [[NSMenuItem alloc] init];
    [appItem setSubmenu:appMenu];
    [bar addItem:appItem];
    [appMenu addItemWithTitle:@"Quit Soul Browser"
                       action:@selector(terminate:)
                keyEquivalent:@"q"];

    // ── Navigation menu ───────────────────────────────────────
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

// ── Open a new tab ────────────────────────────────────────────
// Creates a fresh WKWebView, wraps it in a TabInfo, registers
// for progress KVO, switches to it, and loads the welcome page.

- (void)newTab
{
    WKWebViewConfiguration *config = [[WKWebViewConfiguration alloc] init];

    WKWebView *wv = [[WKWebView alloc]
        initWithFrame:_webContainer.bounds
        configuration:config];
        
    // <-- THIS FIXES THE CSS AND WEBSITE STYLING BUGS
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
// ── Switch the visible tab ────────────────────────────────────
// Removes the old WKWebView from _webContainer and adds the new one.

- (void)switchToTab:(NSInteger)index
{
    if (index < 0 || index >= (NSInteger)_tabs.count) return;

    // Detach the previously visible web view
    if (_currentTab >= 0)
        [_tabs[_currentTab].webView removeFromSuperview];

    _currentTab = index;
    WKWebView *wv = _tabs[index].webView;

    // Attach new web view and resize it to fill the container
    [_webContainer addSubview:wv];
    wv.frame = _webContainer.bounds;

    [self syncToolbar];
    [self refreshTabBar];
}

// ── Close a tab ───────────────────────────────────────────────
// Handles edge cases: last tab closes the window; closing the
// current tab switches to the nearest remaining tab.

- (void)closeTabAtIndex:(NSInteger)idx
{
    if ((NSInteger)_tabs.count == 1) {
        // Last tab – close the window
        [_window close];
        return;
    }

    // Unregister KVO before the web view is released
    [_tabs[idx].webView removeObserver:self forKeyPath:@"estimatedProgress"];
    [_tabs[idx].webView removeFromSuperview];
    [_tabs removeObjectAtIndex:idx];

    // Determine which tab to activate after the removal
    NSInteger next = _currentTab;
    if (idx < _currentTab)         next = _currentTab - 1;  // tab before closed one
    else if (idx == _currentTab)   next = MIN(idx, (NSInteger)_tabs.count - 1);

    _currentTab = -1; // force re-attach in switchToTab:
    [self switchToTab:next];
}

// ── Redraw the tab strip ──────────────────────────────────────
// Rebuilds every button in _tabBar from scratch each time a tab
// is opened, closed, renamed, or activated.

- (void)refreshTabBar
{
    for (NSView *v in _tabBar.subviews.copy)
        [v removeFromSuperview];

    CGFloat tabW = 160, gap = 2, tabH = 30, tabY = 5;

    for (NSInteger i = 0; i < (NSInteger)_tabs.count; i++) {
        TabInfo *info  = _tabs[i];
        BOOL    active = (i == _currentTab);

        // ── Tab background pill ───────────────────────────────
        NSView *bg = [[NSView alloc]
            initWithFrame:NSMakeRect(i * (tabW + gap) + 4, tabY, tabW, tabH)];
        bg.wantsLayer                 = YES;
        bg.layer.backgroundColor     = active ? SB_TabActive().CGColor
                                               : [NSColor clearColor].CGColor;
        bg.layer.cornerRadius         = 7;
        [_tabBar addSubview:bg];

        // ── Page title ────────────────────────────────────────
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

        // ── Invisible click target (whole tab width minus close) ─
        NSButton *tap = [[NSButton alloc] initWithFrame:NSMakeRect(0, 0, tabW - 24, tabH)];
        tap.title     = @""; // <-- THIS FIXES THE OVERLAPPING TEXT BUG
        tap.bordered  = NO;
        tap.tag       = i;
        tap.target    = self;
        tap.action    = @selector(onTabClicked:);
        [bg addSubview:tap];

        // ── Close button (×) ──────────────────────────────────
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

        // ── Active tab: orange underline accent ───────────────
        if (active) {
            NSView *line = [[NSView alloc]
                initWithFrame:NSMakeRect(12, 1, tabW - 24, 2)];
            line.wantsLayer              = YES;
            line.layer.backgroundColor   = SB_Accent().CGColor;
            line.layer.cornerRadius      = 1;
            [bg addSubview:line];
        }
    }

    // ── "+" New Tab button ────────────────────────────────────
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
// Called every time the active tab changes or a navigation finishes.
// Pushes the current tab's URL, nav-button states, and shield count
// into the toolbar controls.

- (void)syncToolbar
{
    if (_currentTab < 0) return;
    TabInfo *tab = _tabs[_currentTab];

    // URL bar: hide internal about:blank / data: URIs (new tab page)
    NSString *urlStr = tab.webView.URL.absoluteString ?: @"";
    if ([urlStr isEqualToString:@"about:blank"] || [urlStr hasPrefix:@"data:"])
        urlStr = @"";
    [_urlField setStringValue:urlStr];

    // Enable / disable back and forward based on history stack
    _backBtn.enabled = tab.webView.canGoBack;
    _fwdBtn.enabled  = tab.webView.canGoForward;

    // Update shield badge with current blocked count
    [_shieldBtn setTitle:[NSString stringWithFormat:@"🦁  %ld", tab.blockedCount]];
}


// ================================================================
#pragma mark - Navigation Actions
// ================================================================

// ── Navigate to URL or search query ──────────────────────────
// Resolves the URL field's text to an NSURL (adding https:// if
// needed, or falling back to a DuckDuckGo search).

- (void)goToURL
{
    if (_currentTab < 0) return;
    NSString *input = [[_urlField stringValue]
        stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceCharacterSet];
    if (!input.length) return;

    NSURL *url = [self resolveInput:input];
    [_tabs[_currentTab].webView loadRequest:[NSURLRequest requestWithURL:url]];
}

// Heuristic URL resolver:
//   1. Has a scheme → use as-is
//   2. Has a dot and no spaces → prepend https://
//   3. Anything else → DuckDuckGo search

- (NSURL *)resolveInput:(NSString *)raw
{
    // Already a full URL
    if ([raw hasPrefix:@"http://"] || [raw hasPrefix:@"https://"] ||
        [raw hasPrefix:@"file://"])
        return [NSURL URLWithString:raw];

    // Bare domain like "apple.com" or "localhost:8080"
    if ([raw containsString:@"."] && ![raw containsString:@" "])
        return [NSURL URLWithString:[@"https://" stringByAppendingString:raw]];

    // Search query
    NSString *encoded = [raw stringByAddingPercentEncodingWithAllowedCharacters:
                         NSCharacterSet.URLQueryAllowedCharacterSet];
    return [NSURL URLWithString:
            [@"https://duckduckgo.com/?q=" stringByAppendingString:encoded]];
}

- (void)goBack    { if (_currentTab >= 0) [_tabs[_currentTab].webView goBack]; }
- (void)goForward { if (_currentTab >= 0) [_tabs[_currentTab].webView goForward]; }

- (void)reloadPage {
    if (_currentTab >= 0) [_tabs[_currentTab].webView reload];
}

// Home navigates to the built-in new-tab welcome page
- (void)goHome { [self loadNewTabPage]; }

// Move keyboard focus into the URL bar and select all text so
// the user can immediately type a new address
- (void)focusURL {
    [_window makeFirstResponder:_urlField];
    [_urlField selectText:nil];
}


// ================================================================
#pragma mark - Built-in New Tab Page
// ================================================================
// Loads a self-contained HTML string that mimics Brave's dark
// New Tab page. No network request is made.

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
// WKWebView publishes estimatedProgress (0.0 … 1.0) via KVO.
// We animate the orange progress bar's width to match.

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

    // Smooth width animation (200 ms)
    [NSAnimationContext runAnimationGroup:^(NSAnimationContext *ctx) {
        ctx.duration = 0.2;
        [self->_progressBar.animator setFrame:NSMakeRect(0, -3, barW, 3)];
    } completionHandler:nil];
}


// ================================================================
#pragma mark - WKNavigationDelegate
// ================================================================

// ── Ad / tracker blocking ─────────────────────────────────────
// Called for every sub-resource request before it is made.
// Matches the URL against our blocklist; if it matches,
// the request is cancelled and the blocked counter is incremented.

- (void)webView:(WKWebView *)webView
decidePolicyForNavigationAction:(WKNavigationAction *)navigationAction
decisionHandler:(void (^)(WKNavigationActionPolicy))decisionHandler
{
    NSString *urlStr = navigationAction.request.URL.absoluteString ?: @"";

    for (NSString *pattern in self.blocklist) {
        if ([urlStr rangeOfString:pattern
                          options:NSCaseInsensitiveSearch].location != NSNotFound)
        {
            // Find the owning tab and bump its blocked count
            for (TabInfo *tab in _tabs) {
                if (tab.webView == webView) {
                    tab.blockedCount++;
                    // Refresh the shield badge only if this is the active tab
                    if (_currentTab >= 0 && _tabs[_currentTab].webView == webView)
                        [self syncToolbar];
                    break;
                }
            }
            decisionHandler(WKNavigationActionPolicyCancel);
            return;
        }
    }

    decisionHandler(WKNavigationActionPolicyAllow);
}

// ── Navigation committed ──────────────────────────────────────
// The main-frame URL is now final. Show it in the URL bar.

- (void)webView:(WKWebView *)webView
didCommitNavigation:(WKNavigation *)navigation
{
    if (_currentTab >= 0 && _tabs[_currentTab].webView == webView) {
        [self syncToolbar];
        _progressBar.hidden = NO;
    }
}

// ── Page finished loading ─────────────────────────────────────
// Update the tab title from the document's <title> element.

- (void)webView:(WKWebView *)webView
didFinishNavigation:(WKNavigation *)navigation
{
    // JavaScript evaluation is asynchronous; result is delivered
    // on the main thread so the dispatch_async is not strictly needed,
    // but it makes the threading contract explicit.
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

    // Hide the progress bar and sync toolbar state
    _progressBar.hidden = YES;
    [self syncToolbar];
}

// ── Navigation failed ─────────────────────────────────────────
// Hide the progress bar so it doesn't get stuck.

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
    // Optionally show an error page here
}


// ================================================================
#pragma mark - Window Delegate
// ================================================================

// Unregister KVO observers before any WKWebView is deallocated.
// Failing to do this causes an NSInternalInconsistencyException crash.
- (void)windowWillClose:(NSNotification *)notification
{
    for (TabInfo *tab in _tabs)
        [tab.webView removeObserver:self forKeyPath:@"estimatedProgress"];
}

// Quit the app when the last window is closed (standard macOS behaviour)
- (BOOL)applicationShouldTerminateAfterLastWindowClosed:(NSApplication *)app
{
    return YES;
}

@end


// ================================================================
#pragma mark - main()
// ================================================================

int main(int argc, const char *argv[])
{
    @autoreleasepool {
        NSApplication *app   = [NSApplication sharedApplication];
        app.activationPolicy = NSApplicationActivationPolicyRegular;

        AppDelegate *delegate = [[AppDelegate alloc] init];
        app.delegate          = delegate;

        [app run];
    }
    return 0;
}