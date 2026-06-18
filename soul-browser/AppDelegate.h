// =============================================================================
//  AppDelegate.h
//  Soul Browser — Main Application Coordinator
//
//  Responsibilities:
//    • Build and own the NSWindow (main browser chrome)
//    • Create and manage all browser tabs
//    • Route user actions (navigation, tab switching, etc.)
//    • Implement WebKit delegation (navigation, blocking)
//    • Handle application lifecycle
//
//  Should NOT contain:
//    • UI drawing logic (use separate view classes)
//    • Download handling (use separate manager)
//    • Individual button/control layout
// =============================================================================

// #import <Cocoa/Cocoa.h>
// #import <WebKit/WebKit.h>

// @interface AppDelegate : NSObject <NSApplicationDelegate,
//                                    WKNavigationDelegate,
//                                    NSWindowDelegate>

// // Public tab management (exposed for testing/scripting)
// - (void)newTab;
// - (void)focusURL;

// @end


// =============================================================================
//  AppDelegate.h
// =============================================================================
#import <Cocoa/Cocoa.h>
#import <WebKit/WebKit.h>

@interface AppDelegate : NSObject <NSApplicationDelegate, WKNavigationDelegate, NSWindowDelegate, NSTextFieldDelegate>
- (void)newTab;
- (void)focusURL;
@end