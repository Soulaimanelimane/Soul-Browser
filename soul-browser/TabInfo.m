// =============================================================================
//  TabInfo.m
// =============================================================================


// #import "TabInfo.h"

// @implementation TabInfo

// - (instancetype)init {
//     if ((self = [super init])) {
//         // Sensible defaults so the tab strip shows something immediately
//         _title        = @"New Tab";
//         _blockedCount = 0;
//     }
//     return self;
// }

// @end

#import "TabInfo.h"

@implementation TabInfo
- (instancetype)init {
    if ((self = [super init])) {
        _title = @"New Tab";
        _blockedCount = 0;
    }
    return self;
}
@end