// =============================================================================
//  SBDownloadManager.h
//  Soul Browser — handles file downloads initiated by WKWebView.
//
//  How downloads flow:
//    1. AppDelegate's -webView:decidePolicyForNavigationResponse:decisionHandler:
//       calls decisionHandler(WKNavigationResponsePolicyDownload) when WebKit
//       cannot display the MIME type (e.g. .zip, .dmg, .pdf attachment, etc.).
//    2. WebKit creates a WKDownload and calls
//       -webView:navigationResponse:didBecomeDownload: on the AppDelegate,
//       which hands the download off to SBDownloadManager here.
//    3. SBDownloadManager implements WKDownloadDelegate:
//         a. Asks the user WHERE to save via NSSavePanel.
//         b. Receives data chunks via the native network stack (no URLSession needed).
//         c. Posts a macOS notification when done or failed.
//
//  Requires macOS 11.3+ (WKDownload API).
// =============================================================================

// =============================================================================
//  SBDownloadManager.h
// =============================================================================

// #import <Cocoa/Cocoa.h>

// @interface SBDownloadManager : NSObject <NSURLSessionDownloadDelegate>

// // Starts a download using the standard macOS networking stack
// - (void)startDownloadWithURL:(NSURL *)url suggestedFilename:(NSString *)filename;

// @end

#import <Cocoa/Cocoa.h>

@interface SBDownloadManager : NSObject <NSURLSessionDownloadDelegate>
- (void)startDownloadWithURL:(NSURL *)url suggestedFilename:(NSString *)filename;
@end