// =============================================================================
//  SBURLField.h
//  Soul Browser — borderless, centred URL / search text field.
//
//  The visible rounded pill is drawn by its parent container NSView in
//  AppDelegate. SBURLField itself is fully transparent so there are no
//  competing borders or backgrounds. Text is centre-aligned while the
//  field is idle (matching Brave), left-aligned while editing.
// =============================================================================

// #import <Cocoa/Cocoa.h>

// @interface SBURLField : NSTextField
// @end

#import <Cocoa/Cocoa.h>

@interface SBURLField : NSTextField
@end