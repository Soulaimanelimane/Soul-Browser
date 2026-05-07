// =============================================================================
//  SBConstants.h
//  Soul Browser — shared colors, geometry, KVO context tokens, and search URL.
//
//  Everything visual lives here. To retheme the browser, only this file
//  needs to change. To swap the search engine, change SB_SEARCH_BASE_URL.
// =============================================================================

#pragma once
#import <Cocoa/Cocoa.h>


// =============================================================================
#pragma mark - Search Engine
// =============================================================================
// Base URL for the default search engine query string.
// The raw (percent-encoded) query is appended directly after the '='.

#define SB_SEARCH_BASE_URL  @"https://search.brave.com/search?q="


// =============================================================================
#pragma mark - Color Palette  (Brave dark)
// =============================================================================
// NS_INLINE gives us zero-overhead helper functions; the compiler inlines each
// call site rather than generating a real function-call instruction.

NS_INLINE NSColor *SB_WinBG()       { return [NSColor colorWithRed:0.10 green:0.12 blue:0.14 alpha:1.0]; }  // #191f24
NS_INLINE NSColor *SB_ToolbarBG()   { return [NSColor colorWithRed:0.13 green:0.16 blue:0.19 alpha:1.0]; }  // #212930
NS_INLINE NSColor *SB_TabActiveBG() { return [NSColor colorWithRed:0.17 green:0.21 blue:0.25 alpha:1.0]; }  // #2b3540
NS_INLINE NSColor *SB_URLBg()       { return [NSColor colorWithRed:0.11 green:0.14 blue:0.17 alpha:1.0]; }  // #1c242b
NS_INLINE NSColor *SB_Accent()      { return [NSColor colorWithRed:0.98 green:0.47 blue:0.19 alpha:1.0]; }  // #fb7830  Brave orange
NS_INLINE NSColor *SB_Text()        { return [NSColor colorWithRed:0.90 green:0.92 blue:0.95 alpha:1.0]; }  // #e6ebf2
NS_INLINE NSColor *SB_Muted()       { return [NSColor colorWithRed:0.53 green:0.59 blue:0.67 alpha:1.0]; }  // #8797ab
NS_INLINE NSColor *SB_Border()      { return [NSColor colorWithRed:0.21 green:0.26 blue:0.31 alpha:1.0]; }  // #35424f
NS_INLINE NSColor *SB_URLBorder()   { return [NSColor colorWithWhite:1.0 alpha:0.13];                     }  // subtle pill border
NS_INLINE NSColor *SB_URLFocus()    { return SB_Accent();                                                  }  // accent on focus


// =============================================================================
#pragma mark - Layout Geometry
// =============================================================================
// All sizes in points (1 pt = 2 physical pixels on Retina).

static const CGFloat kTabBarH  = 40.0;   // height of the tab strip
static const CGFloat kToolbarH = 50.0;   // height of the navigation toolbar
static const CGFloat kTabW     = 180.0;  // nominal width of each tab cell
static const CGFloat kTabH     = 32.0;   // height of each tab cell
static const CGFloat kTabGap   =  2.0;   // horizontal gap between tab cells
static const CGFloat kTabY     =  4.0;   // top margin inside the tab bar


// =============================================================================
#pragma mark - KVO Context Tokens
// =============================================================================
// Using unique pointer-sized tokens instead of string comparisons prevents
// false matches if WKWebView's superclass uses KVO on the same key paths.
// Declare extern here; define (allocate) once in AppDelegate.m.

extern void *kSBProgressContext;  // WKWebView.estimatedProgress
extern void *kSBTitleContext;     // WKWebView.title
extern void *kSBLoadingContext;   // WKWebView.loading