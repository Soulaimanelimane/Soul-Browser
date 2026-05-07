// =============================================================================
//  AppDelegate.h
//  Soul Browser — main application controller.
//
//  Responsibilities:
//    • Build and own the NSWindow, tab bar, toolbar, and web container
//    • Manage the ordered list of tabs (TabInfo objects)
//    • Recycle SBTabCell pool for zero-allocation tab-strip refreshes
//    • Drive the animated orange progress bar via KVO
//    • Spin-animate the reload button on every page load
//    • Route navigation requests (Brave Search fallback, URL heuristics)
//    • Block ads/trackers via WKContentRuleList
//    • Hand file downloads to SBDownloadManager
// =============================================================================

#import <Cocoa/Cocoa.h>
#import <WebKit/WebKit.h>

@interface AppDelegate : NSObject <
    NSApplicationDelegate,
    NSWindowDelegate,
    WKNavigationDelegate,
    NSTextFieldDelegate    // URL field focus/blur → border colour animation
>

// Exposed for testing or future scripting; not needed by other source files.
- (void)newTab;
- (void)closeCurrentTab;
- (void)focusURL;

@end