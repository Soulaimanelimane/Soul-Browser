// =============================================================================
//  TabInfo.h
//  Soul Browser — lightweight model for a single browser tab.
//
//  One TabInfo exists per open tab. It is the single source of truth for
//  everything the tab strip and toolbar need to know about a tab.
// =============================================================================

// #import <WebKit/WebKit.h>

// @interface TabInfo : NSObject

// /// The live WebKit rendering engine for this tab.
// @property (nonatomic, strong) WKWebView *webView;

// /// Current page <title>, updated via KVO on WKWebView.title.
// @property (nonatomic, copy)   NSString  *title;

// /// Number of ad/tracker requests blocked on this tab (lifetime, not per page).
// @property (nonatomic, assign) NSInteger  blockedCount;

// @end

#import <Cocoa/Cocoa.h>
#import <WebKit/WebKit.h>

@interface TabInfo : NSObject
@property (nonatomic, strong) WKWebView *webView;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, assign) NSInteger blockedCount;
@end