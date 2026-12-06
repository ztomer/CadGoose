// test_window_trail.mm
// Deterministic window trail detection test.
// Tests that window backing store is properly cleared before first display.
//
// NOTE: Screen capture APIs (CGWindowListCreateImage, CGDisplayCreateImageForRect)
// are obsoleted in macOS 15+. This test uses an alternative approach: it verifies
// that drawRect is called synchronously when display is invoked, which is the
// underlying mechanism that prevents trails.
//
// The content view IS production's ItemContentView (a subclass that only counts
// its draws), so it carries whatever backing production gives a dropped item's
// view: ItemContentView sets wantsLayer = YES, and only a layer-backed view's
// -display calls -drawRect: synchronously. A plain NSView here (the old
// TrailTestContentView) drew nothing on -display on macOS 27.2, so all five
// tests failed whenever they ran: bare, in the full suite, anywhere. They never
// passed "through the runner" either: scripts/run_tests_ci.sh (and
// run_tests_concurrent.sh, which runs it twice) excluded WindowTrailTest*
// through tests/gtest_ci_filter.txt, so it ran none of them (CG.WINDOWTRAILBARE).
//
// No test waits on the wall clock: where the old tests ran the run loop for
// 50-100 ms to let "any async draw" happen, they now force every pending draw
// now (-displayIfNeeded on the view, then a CATransaction flush), which is
// what a run loop pass would have done, without the timing.

#import <Cocoa/Cocoa.h>
#import <QuartzCore/QuartzCore.h>
#include <gtest/gtest.h>

#import "item_window.h"

// Track whether drawRect was called
static BOOL s_drawRectCalled = NO;
static int s_drawRectCallCount = 0;

// Production's item view, counting its draws. ItemContentView draws nothing
// without an item; this fills its colour so the draw is a real one.
@interface TrailTestContentView : ItemContentView
@property (nonatomic, strong) NSColor* fillColor;
@end

@implementation TrailTestContentView
- (void)drawRect:(NSRect)dirtyRect {
    s_drawRectCalled = YES;
    s_drawRectCallCount++;
    [super drawRect:dirtyRect];
    [self.fillColor setFill];
    NSRectFill(self.bounds);
}
@end

// Test window with distinctive color content, configured as ItemWindow is.
@interface TrailTestWindow : NSWindow
@end

@implementation TrailTestWindow
- (instancetype)initWithColor:(NSColor*)color frame:(NSRect)frame {
    self = [super initWithContentRect:frame
                            styleMask:NSWindowStyleMaskBorderless
                              backing:NSBackingStoreBuffered
                                defer:NO];
    if (self) {
        self.backgroundColor = [NSColor clearColor];
        [self setOpaque:NO];
        self.ignoresMouseEvents = YES;
        self.level = NSStatusWindowLevel;
        self.hasShadow = NO;
        self.releasedWhenClosed = NO;

        TrailTestContentView* contentView =
            [[TrailTestContentView alloc] initWithFrame:self.contentView.bounds item:nullptr];
        contentView.fillColor = color;
        self.contentView = contentView;
    }
    return self;
}
@end

// Draws everything pending, now: the deterministic stand-in for a run loop pass.
static void FlushPendingDraws(NSWindow* win) {
    [[win contentView] displayIfNeeded];
    [CATransaction flush];
}

// Test that display forces synchronous drawRect
TEST(WindowTrailTest, DisplayCallsDrawRectSynchronously) {
    s_drawRectCalled = NO;
    s_drawRectCallCount = 0;

    NSRect frame = NSMakeRect(100, 100, 100, 100);
    TrailTestWindow* win = [[TrailTestWindow alloc] initWithColor:[NSColor redColor] frame:frame];

    // Before orderFront, drawRect should not have been called
    EXPECT_FALSE(s_drawRectCalled) << "drawRect called before orderFront";

    // Call display on content view - this should force synchronous draw
    [[win contentView] display];

    // After display, drawRect MUST have been called
    EXPECT_TRUE(s_drawRectCalled) << "drawRect NOT called after display — trail risk!";
    EXPECT_EQ(s_drawRectCallCount, 1) << "drawRect called " << s_drawRectCallCount << " times";

    [win close];
}

// Test that orderFront after display doesn't cause double-draw
TEST(WindowTrailTest, OrderFrontAfterDisplayNoDoubleDraw) {
    s_drawRectCalled = NO;
    s_drawRectCallCount = 0;

    NSRect frame = NSMakeRect(200, 200, 100, 100);
    TrailTestWindow* win = [[TrailTestWindow alloc] initWithColor:[NSColor greenColor] frame:frame];

    // Display first (clears backing store)
    [[win contentView] display];
    int countAfterDisplay = s_drawRectCallCount;

    // Then orderFront
    [win orderFront:nil];

    // Draw whatever the orderFront left pending
    FlushPendingDraws(win);

    // Should not have drawn again (backing store already clean)
    EXPECT_EQ(s_drawRectCallCount, countAfterDisplay) << "Double draw detected — potential trail source";

    [win close];
}

// Test multiple windows in sequence
TEST(WindowTrailTest, MultipleWindowsSequential) {
    NSColor* colors[] = {
        [NSColor redColor],
        [NSColor greenColor],
        [NSColor blueColor],
        [NSColor magentaColor],
        [NSColor cyanColor],
    };

    for (int i = 0; i < 5; i++) {
        s_drawRectCalled = NO;
        s_drawRectCallCount = 0;

        NSRect frame = NSMakeRect(100 + i * 50, 100 + i * 50, 80 + i * 20, 80 + i * 20);
        TrailTestWindow* win = [[TrailTestWindow alloc] initWithColor:colors[i] frame:frame];

        [[win contentView] display];
        EXPECT_TRUE(s_drawRectCalled) << "Window " << i << ": drawRect NOT called after display";

        [win orderFront:nil];
        [win close];
    }
}

// Test that the fix (display before orderFront) works with rapid window creation
TEST(WindowTrailTest, RapidWindowCreation) {
    const int kRapidCount = 50;
    int failures = 0;

    for (int i = 0; i < kRapidCount; i++) {
        s_drawRectCalled = NO;
        s_drawRectCallCount = 0;

        NSRect frame = NSMakeRect(50 + (i % 10) * 30, 50 + (i % 10) * 30, 60, 60);
        TrailTestWindow* win = [[TrailTestWindow alloc] initWithColor:[NSColor redColor] frame:frame];

        [[win contentView] display];
        if (!s_drawRectCalled) {
            failures++;
        }

        [win orderFront:nil];
        [win close];
    }

    EXPECT_EQ(failures, 0) << failures << " windows failed to draw synchronously out of " << kRapidCount;
}

// Test window movement doesn't cause stale backing store
TEST(WindowTrailTest, WindowMovementClearsBacking) {
    s_drawRectCalled = NO;
    s_drawRectCallCount = 0;

    NSRect frame = NSMakeRect(100, 100, 100, 100);
    TrailTestWindow* win = [[TrailTestWindow alloc] initWithColor:[NSColor blueColor] frame:frame];

    // Initial display
    [[win contentView] display];
    EXPECT_TRUE(s_drawRectCalled) << "Initial drawRect not called";
    [win orderFront:nil];

    // Move window; count only the draws after it (the initial draw above
    // already made the count 1, so counting from there proved nothing).
    s_drawRectCalled = NO;
    s_drawRectCallCount = 0;
    [win setFrameOrigin:NSMakePoint(500, 500)];

    // After move, display should trigger drawRect again
    [[win contentView] setNeedsDisplay:YES];
    FlushPendingDraws(win);

    // The window should redraw at new position
    // (We can't verify the old position is clean without screen capture,
    // but we verify the new position draws correctly)
    EXPECT_TRUE(s_drawRectCallCount >= 1) << "No redraw after window move";

    [win close];
}
