// =============================================================================
//  SBURLField.m
// =============================================================================

// #import "SBURLField.h"
// #import "SBConstants.h"

// @implementation SBURLField

// - (instancetype)initWithFrame:(NSRect)frame {
//     if (!(self = [super initWithFrame:frame])) return nil;

//     self.bordered        = NO;                       // no bezel — pill drawn by parent
//     self.drawsBackground = NO;                       // transparent — pill drawn by parent
//     self.focusRingType   = NSFocusRingTypeNone;      // we draw our own border on focus
//     self.textColor       = SB_Text();
//     self.font            = [NSFont systemFontOfSize:13];
//     self.alignment       = NSTextAlignmentCenter;    // centred while idle (Brave look)

//     // Styled placeholder: centred + muted colour
//     NSMutableParagraphStyle *ps = [NSMutableParagraphStyle new];
//     ps.alignment = NSTextAlignmentCenter;

//     self.placeholderAttributedString = [[NSAttributedString alloc]
//         initWithString:@"Search Brave or enter URL"
//             attributes:@{
//                 NSForegroundColorAttributeName : SB_Muted(),
//                 NSFontAttributeName            : [NSFont systemFontOfSize:13],
//                 NSParagraphStyleAttributeName  : ps,
//             }];

//     return self;
// }

// @end
#import "SBURLField.h"
#import "SBConstants.h"

@implementation SBURLField

- (instancetype)initWithFrame:(NSRect)frameRect {
    if ((self = [super initWithFrame:frameRect])) {
        self.bordered = NO;
        self.drawsBackground = NO;
        self.textColor = SB_Text();
        self.font = [NSFont systemFontOfSize:13];
        self.alignment = NSTextAlignmentCenter;
        self.focusRingType = NSFocusRingTypeNone;
        self.lineBreakMode = NSLineBreakByTruncatingTail;
    }
    return self;
}

@end