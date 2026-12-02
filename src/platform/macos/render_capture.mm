// render_capture.mm - the goose view, the PNG writer and the `--render` argv
// (CGS.CAPTUREDECL). Linked into the app and into CadGooseTests; the
// preferences view and the command itself live in render_capture_main.mm,
// which links the preferences window and so is app only.
#import <CoreGraphics/CoreGraphics.h>
#import <Foundation/Foundation.h>
#import <ImageIO/ImageIO.h>

#include "render_capture.h"

#include <algorithm>
#include <cstdio>
#include <string>
#include <unistd.h>

#include "cg_renderer.h"
#include "config.h"
#include "goose.h"
#include "window.h"

namespace {
constexpr float kCaptureDirDegrees = 20.0f;
}  // namespace

CaptureRGB RenderCapture_Backdrop(CaptureScheme scheme) {
    // A mid-tone desktop either way, so the white goose and its dark outline
    // both step over goh's edge threshold against it.
    return scheme == CaptureScheme::Light ? CaptureRGB{0xB8, 0xC6, 0xD4}   // pale slate
                                          : CaptureRGB{0x1E, 0x24, 0x30};  // night desktop
}

CaptureFrame RenderCapture_Goose(CaptureScheme scheme) {
    // The live path (tick_manager.mm): a per-goose window the size
    // CalculateGooseWindowSize gives, centred on the goose, whose flipped view
    // translates by the window origin and hands the context to a CGRenderer.
    Goose goose(1, "Gander", 1920, 1080);
    const float size = CalculateGooseWindowSize(&goose);
    if (size < kCaptureGoosePoints) return {};
    const int side = static_cast<int>(kCaptureGoosePoints) * kCaptureScale;

    // The constructor places and turns the goose at random and seeds its rig
    // there; the capture poses it at the window centre, facing right and a
    // little toward the viewer, and solves the rig from that pose (a goose
    // drawn before its rig is solved is a shadow with its body at 0,0).
    goose.pos = {size / 2.0f, size / 2.0f};
    goose.target = goose.pos;
    goose.dir = kCaptureDirDegrees;
    goose.rig.lFoot.currentPos = goose.GetFootHome(g_config.step.leftFootAngle);
    goose.rig.rFoot.currentPos = goose.GetFootHome(g_config.step.rightFootAngle);
    goose.UpdateRig();

    CaptureFrame frame;
    frame.width = side;
    frame.height = side;
    frame.rgba.assign(static_cast<size_t>(side) * side * 4, 0);

    CGColorSpaceRef cs = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
    CGContextRef ctx = CGBitmapContextCreate(frame.rgba.data(), side, side, 8,
                                             static_cast<size_t>(side) * 4, cs,
                                             kCGImageAlphaPremultipliedLast);
    CGColorSpaceRelease(cs);
    if (!ctx) return {};

    const CaptureRGB bg = RenderCapture_Backdrop(scheme);
    CGContextSetRGBFillColor(ctx, bg.r / 255.0, bg.g / 255.0, bg.b / 255.0, 1.0);
    CGContextFillRect(ctx, CGRectMake(0, 0, side, side));

    // The flipped view's CTM (y grows downward from the top edge) at the
    // backing scale, then the live block's translation by the window origin,
    // here the origin of the crop around the goose.
    CGContextTranslateCTM(ctx, 0, side);
    CGContextScaleCTM(ctx, kCaptureScale, -kCaptureScale);
    const float ox = goose.pos.x - kCaptureGoosePoints / 2.0f;
    const float oy = goose.pos.y - kCaptureGoosePoints / 2.0f;
    CGContextTranslateCTM(ctx, -ox, -oy);
    CGRenderer renderer(ctx);
    goose.draw(&renderer);

    CGContextRelease(ctx);
    return frame;
}

std::string RenderCapture_WritePNG(const CaptureFrame& frame, const std::string& path) {
    if (frame.width <= 0 || frame.height <= 0 ||
        frame.rgba.size() != static_cast<size_t>(frame.width) * frame.height * 4) {
        return "the frame is empty";
    }
    CGColorSpaceRef cs = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
    CGDataProviderRef data = CGDataProviderCreateWithData(nullptr, frame.rgba.data(),
                                                          frame.rgba.size(), nullptr);
    CGImageRef img = CGImageCreate(frame.width, frame.height, 8, 32,
                                   static_cast<size_t>(frame.width) * 4, cs,
                                   kCGImageAlphaPremultipliedLast, data, nullptr, false,
                                   kCGRenderingIntentDefault);
    CGDataProviderRelease(data);
    CGColorSpaceRelease(cs);
    if (!img) return "CGImageCreate refused the frame";

    // Atomic: the gate judges every PNG in the directory, so a half-written
    // one must never sit under the final name.
    const std::string tmp = path + ".part";
    NSURL* url = [NSURL fileURLWithPath:[NSString stringWithUTF8String:tmp.c_str()]];
    CGImageDestinationRef dst =
        CGImageDestinationCreateWithURL((__bridge CFURLRef)url, CFSTR("public.png"), 1, nullptr);
    if (!dst) {
        CGImageRelease(img);
        return "cannot create " + tmp;
    }
    CGImageDestinationAddImage(dst, img, nullptr);
    const bool finalized = CGImageDestinationFinalize(dst);
    CFRelease(dst);
    CGImageRelease(img);
    if (!finalized) {
        unlink(tmp.c_str());
        return "cannot write " + tmp;
    }
    if (rename(tmp.c_str(), path.c_str()) != 0) {
        unlink(tmp.c_str());
        return "cannot rename " + tmp + " to " + path;
    }
    return "";
}

const std::vector<std::string>& RenderCapture_Views() {
    static const std::vector<std::string> views = {"goose", "preferences"};
    return views;
}

bool RenderCapture_IsRequest(int argc, char** argv) {
    for (int i = 1; i < argc; ++i) {
        if (std::string(argv[i]) == "--render") return true;
    }
    return false;
}

std::string RenderCapture_Parse(int argc, char** argv, CaptureRequest* req) {
    CaptureRequest r;
    bool haveView = false;
    for (int i = 1; i < argc; ++i) {
        const std::string flag = argv[i];
        if (flag != "--render" && flag != "--view" && flag != "--scheme") {
            return "unknown argument " + flag;
        }
        if (i + 1 >= argc) return flag + " needs a value";
        const std::string value = argv[++i];
        if (flag == "--render") {
            r.out = value;
        } else if (flag == "--view") {
            const auto& views = RenderCapture_Views();
            if (std::find(views.begin(), views.end(), value) == views.end()) {
                return "unknown view " + value + " (goose, preferences)";
            }
            r.view = value;
            haveView = true;
        } else if (value == "light" || value == "dark") {
            r.scheme = value == "light" ? CaptureScheme::Light : CaptureScheme::Dark;
        } else {
            return "unknown scheme " + value + " (light, dark)";
        }
    }
    if (r.out.empty()) return "--render needs the PNG path";
    if (!haveView) return "--view is required (goose, preferences)";
    *req = r;
    return "";
}
