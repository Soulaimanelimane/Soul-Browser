// // =============================================================================
// //  SBDownloadManager.m
// // =============================================================================

// #import "SBDownloadManager.h"
// #import "SBConstants.h"

// // We need to track in-flight downloads so they are not deallocated while
// // the NSSavePanel sheet is open or data is still arriving.
// // Key = WKDownload object (held weakly by the dictionary key — but we hold it
// //       strongly in the values array below), Value = destination URL (NSNull
// //       until the user confirms the save panel).

// API_AVAILABLE(macos(11.3))
// @implementation SBDownloadManager {
//     // Keeps strong references to every active WKDownload.
//     // Without this the download object would be released immediately and
//     // the transfer would be silently cancelled.
//     NSMutableArray<WKDownload *> *_activeDownloads;
// }

// // =============================================================================
// #pragma mark - Init
// // =============================================================================

// - (instancetype)init {
//     if ((self = [super init]))
//         _activeDownloads = [NSMutableArray array];
//     return self;
// }

// // =============================================================================
// #pragma mark - Public API
// // =============================================================================

// - (void)handleDownload:(WKDownload *)download {
//     // Take ownership so the object lives for the whole transfer
//     [_activeDownloads addObject:download];
//     download.delegate = self;
//     // WKDownloadDelegate will be called immediately after this returns
// }

// // =============================================================================
// #pragma mark - WKDownloadDelegate
// // =============================================================================

// /// Called once WebKit knows the suggested filename and MIME type.
// /// We present an NSSavePanel and provide the chosen URL to the completion handler.
// - (void)download:(WKDownload *)download
// decideDestinationUsingResponse:(NSURLResponse *)response
// suggestedFilename:(NSString *)suggestedFilename
// completionHandler:(void (^)(NSURL * _Nullable destination))completionHandler
// API_AVAILABLE(macos(11.3))
// {
//     NSSavePanel *panel = [NSSavePanel savePanel];
//     panel.nameFieldStringValue = suggestedFilename;
//     panel.message              = [NSString stringWithFormat:
//                                   @"Save "%@"", suggestedFilename];
//     panel.prompt               = @"Save";

//     // Present as a sheet attached to the key window, or as a standalone
//     // panel if there is no key window yet.
//     NSWindow *keyWin = [NSApp keyWindow];
//     if (keyWin) {
//         [panel beginSheetModalForWindow:keyWin
//                       completionHandler:^(NSModalResponse result) {
//             completionHandler(result == NSModalResponseOK ? panel.URL : nil);
//             // nil cancels the download gracefully inside WebKit
//         }];
//     } else {
//         NSModalResponse result = [panel runModal];
//         completionHandler(result == NSModalResponseOK ? panel.URL : nil);
//     }
// }

// /// Called when a download finishes successfully.
// - (void)downloadDidFinish:(WKDownload *)download
// API_AVAILABLE(macos(11.3))
// {
//     [_activeDownloads removeObject:download];

//     // Post a macOS user notification so the user gets feedback even if
//     // Soul Browser is in the background.
//     NSUserNotification *note = [[NSUserNotification alloc] init];
//     note.title               = @"Download Complete";
//     note.informativeText     = download.originalRequest.URL.lastPathComponent
//                                 ?: @"File downloaded successfully";
//     note.soundName           = NSUserNotificationDefaultSoundName;
//     [[NSUserNotificationCenter defaultUserNotificationCenter] deliverNotification:note];
// }

// /// Called when a download fails or is cancelled.
// - (void)download:(WKDownload *)download
// didFailWithError:(NSError *)error
// resumeData:(NSData *)resumeData
// API_AVAILABLE(macos(11.3))
// {
//     [_activeDownloads removeObject:download];

//     // Ignore user-initiated cancellations (e.g. they hit Cancel in the save panel)
//     if (error.code == NSURLErrorCancelled) return;

//     // Show a simple alert so the user knows something went wrong
//     dispatch_async(dispatch_get_main_queue(), ^{
//         NSAlert *alert       = [[NSAlert alloc] init];
//         alert.messageText    = @"Download Failed";
//         alert.informativeText = error.localizedDescription ?: @"An unknown error occurred.";
//         alert.alertStyle     = NSAlertStyleWarning;
//         [alert addButtonWithTitle:@"OK"];
//         [alert runModal];
//     });
// }

// @end

// =============================================================================
//  SBDownloadManager.m
// =============================================================================

// #import "SBDownloadManager.h"

// @implementation SBDownloadManager {
//     NSURLSession *_session;
//     NSMutableDictionary<NSURLSessionTask *, NSURL *> *_taskDestinations;
// }

// - (instancetype)init {
//     if ((self = [super init])) {
//         // Create a download session that reports back to the main UI thread
//         NSURLSessionConfiguration *config = [NSURLSessionConfiguration defaultSessionConfiguration];
//         _session = [NSURLSession sessionWithConfiguration:config
//                                                  delegate:self
//                                             delegateQueue:[NSOperationQueue mainQueue]];
//         _taskDestinations = [NSMutableDictionary new];
//     }
//     return self;
// }

// - (void)startDownloadWithURL:(NSURL *)url suggestedFilename:(NSString *)filename {
//     if (!url) return;
    
//     // 1. Show the "Save As" panel
//     NSSavePanel *panel = [NSSavePanel savePanel];
//     panel.nameFieldStringValue = filename ?: @"downloaded_file";
//     panel.message = @"Choose where to save your download:";
    
//     NSWindow *keyWin = [NSApp keyWindow];
//     if (keyWin) {
//         [panel beginSheetModalForWindow:keyWin completionHandler:^(NSModalResponse result) {
//             if (result == NSModalResponseOK && panel.URL) {
//                 [self beginTaskForURL:url destination:panel.URL];
//             }
//         }];
//     } else {
//         if ([panel runModal] == NSModalResponseOK && panel.URL) {
//             [self beginTaskForURL:url destination:panel.URL];
//         }
//     }
// }

// - (void)beginTaskForURL:(NSURL *)url destination:(NSURL *)dest {
//     // 2. Start the actual download in the background
//     NSURLSessionDownloadTask *task = [_session downloadTaskWithURL:url];
//     _taskDestinations[task] = dest;
//     [task resume];
// }

// // =============================================================================
// #pragma mark - NSURLSessionDownloadDelegate
// // =============================================================================

// // 3. Called automatically when the file finishes downloading
// - (void)URLSession:(NSURLSession *)session downloadTask:(NSURLSessionDownloadTask *)downloadTask didFinishDownloadingToURL:(NSURL *)tempLocation {
    
//     NSURL *finalDestination = _taskDestinations[downloadTask];
//     if (finalDestination) {
//         NSFileManager *fm = [NSFileManager defaultManager];
        
//         // Remove any existing file with the same name, then move the new one in
//         [fm removeItemAtURL:finalDestination error:nil];
//         [fm moveItemAtURL:tempLocation toURL:finalDestination error:nil];
        
//         [_taskDestinations removeObjectForKey:downloadTask];
        
//         // 4. Show a macOS Notification when it's done!
//         NSUserNotification *note = [[NSUserNotification alloc] init];
//         note.title = @"Download Complete";
//         note.informativeText = finalDestination.lastPathComponent;
//         note.soundName = NSUserNotificationDefaultSoundName;
//         [[NSUserNotificationCenter defaultUserNotificationCenter] deliverNotification:note];
//     }
// }

// // Handle errors (like losing internet connection)
// - (void)URLSession:(NSURLSession *)session task:(NSURLSessionTask *)task didCompleteWithError:(NSError *)error {
//     if (error) {
//         [_taskDestinations removeObjectForKey:task];
//         NSAlert *alert = [[NSAlert alloc] init];
//         alert.messageText = @"Download Failed";
//         alert.informativeText = error.localizedDescription;
//         alert.alertStyle = NSAlertStyleWarning;
//         [alert runModal];
//     }
// }

// @end

#import "SBDownloadManager.h"

@implementation SBDownloadManager {
    NSURLSession *_session;
    NSMutableDictionary<NSURLSessionTask *, NSURL *> *_taskDestinations;
}

- (instancetype)init {
    if ((self = [super init])) {
        NSURLSessionConfiguration *config = [NSURLSessionConfiguration defaultSessionConfiguration];
        _session = [NSURLSession sessionWithConfiguration:config delegate:self delegateQueue:[NSOperationQueue mainQueue]];
        _taskDestinations = [NSMutableDictionary new];
    }
    return self;
}

- (void)startDownloadWithURL:(NSURL *)url suggestedFilename:(NSString *)filename {
    if (!url) return;
    
    NSSavePanel *panel = [NSSavePanel savePanel];
    panel.nameFieldStringValue = filename ?: @"downloaded_file";
    panel.message = @"Choose where to save your download:";
    
    NSWindow *keyWin = [NSApp keyWindow];
    if (keyWin) {
        [panel beginSheetModalForWindow:keyWin completionHandler:^(NSModalResponse result) {
            if (result == NSModalResponseOK && panel.URL) {
                [self beginTaskForURL:url destination:panel.URL];
            }
        }];
    } else {
        if ([panel runModal] == NSModalResponseOK && panel.URL) {
            [self beginTaskForURL:url destination:panel.URL];
        }
    }
}

- (void)beginTaskForURL:(NSURL *)url destination:(NSURL *)dest {
    NSURLSessionDownloadTask *task = [_session downloadTaskWithURL:url];
    _taskDestinations[task] = dest;
    [task resume];
}

- (void)URLSession:(NSURLSession *)session downloadTask:(NSURLSessionDownloadTask *)downloadTask didFinishDownloadingToURL:(NSURL *)tempLocation {
    NSURL *finalDestination = _taskDestinations[downloadTask];
    if (finalDestination) {
        NSFileManager *fm = [NSFileManager defaultManager];
        [fm removeItemAtURL:finalDestination error:nil];
        [fm moveItemAtURL:tempLocation toURL:finalDestination error:nil];
        [_taskDestinations removeObjectForKey:downloadTask];
        
        NSUserNotification *note = [[NSUserNotification alloc] init];
        note.title = @"Download Complete";
        note.informativeText = finalDestination.lastPathComponent;
        note.soundName = NSUserNotificationDefaultSoundName;
        [[NSUserNotificationCenter defaultUserNotificationCenter] deliverNotification:note];
    }
}

- (void)URLSession:(NSURLSession *)session task:(NSURLSessionTask *)task didCompleteWithError:(NSError *)error {
    if (error) {
        [_taskDestinations removeObjectForKey:task];
        NSAlert *alert = [[NSAlert alloc] init];
        alert.messageText = @"Download Failed";
        alert.informativeText = error.localizedDescription;
        alert.alertStyle = NSAlertStyleWarning;
        [alert addButtonWithTitle:@"OK"];
        [alert runModal];
    }
}

@end
