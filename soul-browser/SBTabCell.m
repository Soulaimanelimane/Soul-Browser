// =============================================================================
//  SBTabCell.m
// =============================================================================

// #import "SBTabCell.h"
// #import "SBConstants.h"
// #import "TabInfo.h"

// @implementation SBTabCell {
//     NSTextField *_titleLabel;  // page title, truncates with ellipsis
//     NSButton    *_selectBtn;   // transparent full-cell tap target (behind close btn)
//     NSButton    *_closeBtn;    // × dismiss
//     NSView      *_underline;   // 2-pt Brave-orange accent at the bottom (active only)
// }

// // =============================================================================
// #pragma mark - Init
// // =============================================================================

// - (instancetype)initWithFrame:(NSRect)fr {
//     if (!(self = [super initWithFrame:fr])) return nil;

//     // The cell view itself is the rounded pill background.
//     self.wantsLayer          = YES;
//     self.layer.cornerRadius  = 7;
//     self.layer.masksToBounds = YES;

//     // ── Title label ──────────────────────────────────────────────────────────
//     // Left-padded 10 pt; right edge stops before the close button (24 pt wide).
//     _titleLabel = [[NSTextField alloc]
//         initWithFrame:NSMakeRect(10, (kTabH - 16) / 2.0, kTabW - 34, 16)];
//     _titleLabel.editable        = NO;
//     _titleLabel.bordered        = NO;
//     _titleLabel.drawsBackground = NO;
//     _titleLabel.font            = [NSFont systemFontOfSize:11.5 weight:NSFontWeightMedium];
//     _titleLabel.lineBreakMode   = NSLineBreakByTruncatingTail;
//     _titleLabel.autoresizingMask = NSViewWidthSizable;
//     [self addSubview:_titleLabel];

//     // ── Select overlay button ─────────────────────────────────────────────────
//     // Covers the full cell width minus the right-most 24 pt (close zone).
//     // Being added before the close button means close clicks don't mis-fire it.
//     _selectBtn = [[NSButton alloc]
//         initWithFrame:NSMakeRect(0, 0, kTabW - 24, kTabH)];
//     _selectBtn.bordered         = NO;
//     _selectBtn.title            = @"";   // no visible text — purely a hit area
//     _selectBtn.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
//     [self addSubview:_selectBtn];

//     // ── Close (×) button ──────────────────────────────────────────────────────
//     // 16×16, vertically centred, right-aligned inside the pill.
//     CGFloat cSz = 16;
//     _closeBtn = [[NSButton alloc]
//         initWithFrame:NSMakeRect(kTabW - 22, (kTabH - cSz) / 2.0, cSz, cSz)];
//     _closeBtn.bordered         = NO;
//     _closeBtn.title            = @"×";
//     _closeBtn.font             = [NSFont systemFontOfSize:13 weight:NSFontWeightLight];
//     [_closeBtn setContentTintColor:SB_Muted()];
//     _closeBtn.autoresizingMask = NSViewMinXMargin; // stays pinned to right edge
//     [self addSubview:_closeBtn];

//     // ── Orange underline ──────────────────────────────────────────────────────
//     // A 2-pt strip flush with the bottom of the pill. Hidden unless tab is active.
//     _underline = [[NSView alloc]
//         initWithFrame:NSMakeRect(8, 0, kTabW - 16, 2)];
//     _underline.wantsLayer            = YES;
//     _underline.layer.backgroundColor = SB_Accent().CGColor;
//     _underline.layer.cornerRadius    = 1;
//     _underline.autoresizingMask      = NSViewWidthSizable;
//     _underline.hidden                = YES;
//     [self addSubview:_underline];

//     return self;
// }

// // =============================================================================
// #pragma mark - Configure (O(1) update, called every refreshTabBar)
// // =============================================================================

// - (void)configureWithInfo:(TabInfo *)info index:(NSInteger)idx active:(BOOL)active {

//     // Title text + colour
//     _titleLabel.stringValue = info.title.length ? info.title : @"New Tab";
//     _titleLabel.textColor   = active ? SB_Text() : SB_Muted();

//     // Pill background: subtle fill for active, transparent for inactive
//     // (transparent lets the parent NSVisualEffectView vibrancy show through)
//     self.layer.backgroundColor = active
//         ? SB_TabActiveBG().CGColor
//         : [NSColor clearColor].CGColor;

//     // Orange underline indicator
//     _underline.hidden = !active;

//     // Wire buttons to current index — tag carries the index to the callback
//     _selectBtn.tag    = idx;
//     _selectBtn.target = _selectTarget;
//     _selectBtn.action = _selectAction;

//     _closeBtn.tag     = idx;
//     _closeBtn.target  = _closeTarget;
//     _closeBtn.action  = _closeAction;
// }

// @end
#import "SBTabCell.h"
#import "SBConstants.h"
#import "TabInfo.h"

@implementation SBTabCell {
    NSTextField *_titleLabel;
    NSButton *_selectBtn;
    NSButton *_closeBtn;
    NSView *_underline;
}

- (instancetype)initWithFrame:(NSRect)fr {
    if (!(self = [super initWithFrame:fr])) return nil;

    self.wantsLayer = YES;
    self.layer.cornerRadius = 7;
    self.layer.masksToBounds = YES;

    _titleLabel = [[NSTextField alloc] initWithFrame:NSMakeRect(10, (kTabH - 16) / 2.0, kTabW - 34, 16)];
    _titleLabel.editable = NO;
    _titleLabel.bordered = NO;
    _titleLabel.drawsBackground = NO;
    _titleLabel.font = [NSFont systemFontOfSize:11.5 weight:NSFontWeightMedium];
    _titleLabel.lineBreakMode = NSLineBreakByTruncatingTail;
    _titleLabel.autoresizingMask = NSViewWidthSizable;
    [self addSubview:_titleLabel];

    _selectBtn = [[NSButton alloc] initWithFrame:NSMakeRect(0, 0, kTabW - 24, kTabH)];
    _selectBtn.bordered = NO;
    _selectBtn.title = @"";
    _selectBtn.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
    [self addSubview:_selectBtn];

    _closeBtn = [[NSButton alloc] initWithFrame:NSMakeRect(kTabW - 22, (kTabH - 16) / 2.0, 16, 16)];
    _closeBtn.bordered = NO;
    _closeBtn.title = @"×";
    _closeBtn.font = [NSFont systemFontOfSize:13 weight:NSFontWeightLight];
    [_closeBtn setContentTintColor:SB_Muted()];
    _closeBtn.autoresizingMask = NSViewMinXMargin;
    [self addSubview:_closeBtn];

    _underline = [[NSView alloc] initWithFrame:NSMakeRect(8, 0, kTabW - 16, 2)];
    _underline.wantsLayer = YES;
    _underline.layer.backgroundColor = SB_Accent().CGColor;
    _underline.layer.cornerRadius = 1;
    _underline.autoresizingMask = NSViewWidthSizable;
    _underline.hidden = YES;
    [self addSubview:_underline];

    return self;
}

- (void)configureWithInfo:(TabInfo *)info index:(NSInteger)idx active:(BOOL)active {
    _titleLabel.stringValue = info.title.length ? info.title : @"New Tab";
    _titleLabel.textColor = active ? SB_Text() : SB_Muted();

    self.layer.backgroundColor = active ? SB_TabActiveBG().CGColor : [NSColor clearColor].CGColor;
    _underline.hidden = !active;

    _selectBtn.tag = idx;
    _selectBtn.target = _selectTarget;
    _selectBtn.action = _selectAction;

    _closeBtn.tag = idx;
    _closeBtn.target = _closeTarget;
    _closeBtn.action = _closeAction;
}

@end