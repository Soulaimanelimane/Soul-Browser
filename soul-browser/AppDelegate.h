// =============================================================================
//  AppDelegate.h
//  Soul Browser — Main Application Coordinator
// =============================================================================

#import <Cocoa/Cocoa.h>
#import <WebKit/WebKit.h>

@interface AppDelegate : NSObject <NSApplicationDelegate,
                                   WKNavigationDelegate,
                                   WKUIDelegate,
                                   WKDownloadDelegate,
                                   NSWindowDelegate,
                                   NSTextFieldDelegate>

- (void)newTab;
- (void)newPrivateTab;
- (void)focusURL;

@end
