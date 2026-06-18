// =============================================================================
//  SBConstants.h
//  Soul Browser — shared colors, geometry, KVO context tokens, and search URL.
//
//  Everything visual lives here. To retheme the browser, only this file
//  needs to change. To swap the search engine, change SB_SEARCH_BASE_URL.
// =============================================================================
// =============================================================================
//  SBConstants.h
// =============================================================================

#pragma once
#import <Cocoa/Cocoa.h>

typedef NS_ENUM(NSInteger, SBSearchEngine) {
    SBSearchEngineBrave = 0,
    SBSearchEngineDuckDuckGo = 1,
    SBSearchEngineChrome = 2
};

NS_INLINE NSString *SB_SearchURLForEngine(SBSearchEngine engine) {
    switch (engine) {
        case SBSearchEngineBrave:      return @"https://search.brave.com/search?q=";
        case SBSearchEngineDuckDuckGo: return @"https://duckduckgo.com/?q=";
        case SBSearchEngineChrome:     return @"https://www.google.com/search?q=";
        default:                       return @"https://search.brave.com/search?q=";
    }
}

NS_INLINE NSString *SB_SearchNameForEngine(SBSearchEngine engine) {
    switch (engine) {
        case SBSearchEngineBrave:      return @"Brave";
        case SBSearchEngineDuckDuckGo: return @"DuckDuckGo";
        case SBSearchEngineChrome:     return @"Google";
        default:                       return @"Brave";
    }
}

// ── Color Palette ────────────────────────────────────────────────────────────
NS_INLINE NSColor *SB_WinBG()       { return [NSColor colorWithRed:0.10 green:0.12 blue:0.14 alpha:1.0]; }
NS_INLINE NSColor *SB_ToolbarBG()   { return [NSColor colorWithRed:0.13 green:0.16 blue:0.19 alpha:1.0]; }
NS_INLINE NSColor *SB_TabActiveBG() { return [NSColor colorWithRed:0.17 green:0.21 blue:0.25 alpha:1.0]; }
NS_INLINE NSColor *SB_URLBg()       { return [NSColor colorWithRed:0.11 green:0.14 blue:0.17 alpha:1.0]; }
NS_INLINE NSColor *SB_Accent()      { return [NSColor colorWithRed:0.98 green:0.47 blue:0.19 alpha:1.0]; }
NS_INLINE NSColor *SB_Text()        { return [NSColor colorWithRed:0.90 green:0.92 blue:0.95 alpha:1.0]; }
NS_INLINE NSColor *SB_Muted()       { return [NSColor colorWithRed:0.53 green:0.59 blue:0.67 alpha:1.0]; }
NS_INLINE NSColor *SB_Border()      { return [NSColor colorWithRed:0.21 green:0.26 blue:0.31 alpha:1.0]; }
NS_INLINE NSColor *SB_URLBorder()   { return [NSColor colorWithWhite:1.0 alpha:0.13]; }
NS_INLINE NSColor *SB_URLFocus()    { return SB_Accent(); }

// ── Geometry Constants ───────────────────────────────────────────────────────
static const CGFloat kTabBarH  = 40.0;
static const CGFloat kToolbarH = 50.0;
static const CGFloat kTabW     = 180.0;
static const CGFloat kTabH     = 32.0;
static const CGFloat kTabGap   = 2.0;
static const CGFloat kTabY     = 4.0;

// ── KVO Context Tokens ───────────────────────────────────────────────────────
extern void *kSBProgressContext;
extern void *kSBTitleContext;
extern void *kSBLoadingContext;