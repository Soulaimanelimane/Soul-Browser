// =============================================================================
//  SBTabCell.h
//  Soul Browser — self-contained tab-strip cell (view recycling pool).
//
//  DESIGN: AppDelegate keeps an NSMutableArray<SBTabCell *> pool.
//  On every tab-strip refresh, existing cells are updated in-place via
//  -configureWithInfo:index:active:, never destroyed and recreated.
//  This keeps refreshTabBar at O(N) with zero AppKit subview mutations
//  for the common case of switching tabs or updating titles.
// =============================================================================

// #import <Cocoa/Cocoa.h>
// @class TabInfo;

// @interface SBTabCell : NSView

// // ── Routing targets ──────────────────────────────────────────────────────────
// // Set once when a cell is first added to the pool.
// // -configureWithInfo:… forwards these to the internal buttons' .tag / .target / .action.

// @property (nonatomic, weak)   id  selectTarget;
// @property (nonatomic, assign) SEL selectAction;
// @property (nonatomic, weak)   id  closeTarget;
// @property (nonatomic, assign) SEL closeAction;

// /// Update all visual state in O(1) — no subview creation or destruction.
// /// Called on every refreshTabBar pass.
// - (void)configureWithInfo:(TabInfo *)info index:(NSInteger)idx active:(BOOL)active;

// @end


#import <Cocoa/Cocoa.h>
@class TabInfo;

@interface SBTabCell : NSView

@property (nonatomic, weak) id selectTarget;
@property (nonatomic, assign) SEL selectAction;
@property (nonatomic, weak) id closeTarget;
@property (nonatomic, assign) SEL closeAction;

- (void)configureWithInfo:(TabInfo *)info index:(NSInteger)idx active:(BOOL)active;

@end