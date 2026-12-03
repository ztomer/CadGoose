// render_capture_main.mm - `CadGoose --render` (CGS.CAPTUREDECL): the
// preferences view and the command. App only: it links the preferences window
// (config_gui*.mm), which CadGooseTests does not.
#import <Cocoa/Cocoa.h>

#include "render_capture.h"

#include <cstdio>
#include <string>

#include "config.h"
#include "config_gui_helpers.h"

namespace {

// The real ConfigGUIWindowController's content view, drawn offscreen: the
// window is built but never ordered front, so nothing reaches the display.
// The live window is translucent (clear background, NSVisualEffectView), so it
// is composited over the scheme's desktop backdrop as it would be on screen;
// the scheme is the app appearance the window follows, as it follows the system.
CaptureFrame RenderPreferences(CaptureScheme scheme, std::string* err) {
    [NSApplication sharedApplication];
    // No Dock icon, no activation, no focus grab for a render.
    [NSApp setActivationPolicy:NSApplicationActivationPolicyProhibited];
    // The scheme stands in for the system appearance the live window follows.
    NSApp.appearance = [NSAppearance appearanceNamed:scheme == CaptureScheme::Light
                                                         ? NSAppearanceNameAqua
                                                         : NSAppearanceNameDarkAqua];

    ConfigGUIWindowController* wc = [[ConfigGUIWindowController alloc] init];
    [wc prepareForDisplay];
    NSWindow* window = wc.window;
    NSView* content = window.contentView;
    if (!content) {
        *err = "the preferences window has no content view";
        return {};
    }
    [content layoutSubtreeIfNeeded];
    [window displayIfNeeded];

    NSBitmapImageRep* rep = [content bitmapImageRepForCachingDisplayInRect:content.bounds];
    if (!rep) {
        *err = "no bitmap for the preferences content view";
        return {};
    }
    [content cacheDisplayInRect:content.bounds toBitmapImageRep:rep];
    CGImageRef drawn = rep.CGImage;
    if (!drawn) {
        *err = "the preferences content view drew no image";
        return {};
    }

    CaptureFrame frame;
    frame.width = static_cast<int>(CGImageGetWidth(drawn));
    frame.height = static_cast<int>(CGImageGetHeight(drawn));
    frame.rgba.assign(static_cast<size_t>(frame.width) * frame.height * 4, 0);
    CGColorSpaceRef cs = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
    CGContextRef ctx = CGBitmapContextCreate(frame.rgba.data(), frame.width, frame.height, 8,
                                             static_cast<size_t>(frame.width) * 4, cs,
                                             kCGImageAlphaPremultipliedLast);
    CGColorSpaceRelease(cs);
    if (!ctx) {
        *err = "no bitmap context for the preferences frame";
        return {};
    }
    const CaptureRGB bg = RenderCapture_Backdrop(scheme);
    CGContextSetRGBFillColor(ctx, bg.r / 255.0, bg.g / 255.0, bg.b / 255.0, 1.0);
    CGContextFillRect(ctx, CGRectMake(0, 0, frame.width, frame.height));
    CGContextDrawImage(ctx, CGRectMake(0, 0, frame.width, frame.height), drawn);
    CGContextRelease(ctx);
    [window close];
    return frame;
}

}  // namespace

int RenderCapture_Main(int argc, char** argv) {
    @autoreleasepool {
        CaptureRequest req;
        const std::string usage = RenderCapture_Parse(argc, argv, &req);
        if (!usage.empty()) {
            fprintf(stderr,
                    "CadGoose --render: %s\n"
                    "usage: CadGoose --render OUT.png --view goose|preferences [--scheme light|dark]\n",
                    usage.c_str());
            return 2;
        }
        // The settings the render shows: CADGOOSE_CONFIG_DIR names a fixture
        // directory (tools/capture_ui.sh), never the owner's.
        Config_Init();

        std::string err;
        CaptureFrame frame;
        if (req.view == "goose") {
            frame = RenderCapture_Goose(req.scheme);
            if (frame.width == 0) err = "the goose frame could not be drawn";
        } else {
            frame = RenderPreferences(req.scheme, &err);
        }
        if (err.empty()) err = RenderCapture_WritePNG(frame, req.out);
        if (!err.empty()) {
            fprintf(stderr, "CadGoose --render %s: %s\n", req.view.c_str(), err.c_str());
            return 1;
        }
        return 0;
    }
}
