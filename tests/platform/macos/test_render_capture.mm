// test_render_capture.mm - the offscreen capture behind GOH_CAPTURE (CGS.CAPTUREDECL).
//
// The house push gate judges tools/capture_ui.sh's PNGs by edge ink spread over
// the frame's content box (goh checks/_capture_ink.py). These tests hold the
// same property one level down, so a goose view that stops drawing goes red
// here first: the frame must carry GOOSE ink over the backdrop, spread across
// the box, not merely differ between schemes (a backdrop alone would).
#import <CoreGraphics/CoreGraphics.h>
#import <Foundation/Foundation.h>
#import <ImageIO/ImageIO.h>
#include <gtest/gtest.h>

#include <cstdlib>
#include <set>
#include <string>
#include <sys/stat.h>

#include "goose.h"
#include "render_capture.h"
#include "../../test_scratch.h"
#include "window.h"

namespace {

constexpr int kStep = 24;  // goh _capture_ink.EDGE_STEP: a channel step that counts as ink
constexpr int kGrid = 16;  // goh _capture_ink.GRID

bool DiffersFromBackdrop(const CaptureFrame& f, int x, int y, CaptureRGB bg) {
    const size_t i = (static_cast<size_t>(y) * f.width + x) * 4;
    return std::abs(f.rgba[i] - bg.r) > kStep || std::abs(f.rgba[i + 1] - bg.g) > kStep ||
           std::abs(f.rgba[i + 2] - bg.b) > kStep;
}

struct Spread {
    int pixels = 0;
    std::set<int> rows, cols;  // grid cells of the content box holding goose ink
};

// Goose ink inside goh's default content box (x 0..1, y 0.05..0.90, row 0 at the top).
Spread GooseInk(const CaptureFrame& f, CaptureRGB bg) {
    Spread s;
    const int y0 = static_cast<int>(f.height * 0.05), y1 = static_cast<int>(f.height * 0.90);
    for (int y = y0; y < y1; ++y) {
        for (int x = 0; x < f.width; ++x) {
            if (!DiffersFromBackdrop(f, x, y, bg)) continue;
            ++s.pixels;
            s.cols.insert(x * kGrid / f.width);
            s.rows.insert((y - y0) * kGrid / (y1 - y0));
        }
    }
    return s;
}

std::string FreshPath(const std::string& name) {
    const std::string dir = TestScratchMkdtemp("render_capture");
    return dir.empty() ? std::string() : dir + "/" + name;
}

}  // namespace

TEST(RenderCapture, GooseFrameIsARetinaCropOfTheLiveGooseWindow) {
    Goose probe(1, "Gander", 1920, 1080);
    EXPECT_LE(kCaptureGoosePoints, CalculateGooseWindowSize(&probe))
        << "the crop must lie inside the live per-goose window";
    const CaptureFrame f = RenderCapture_Goose(CaptureScheme::Light);
    const int side = static_cast<int>(kCaptureGoosePoints) * kCaptureScale;
    EXPECT_EQ(f.width, side);
    EXPECT_EQ(f.height, side);
    EXPECT_EQ(f.rgba.size(), static_cast<size_t>(f.width) * f.height * 4);
}

TEST(RenderCapture, GooseFrameCarriesGooseInkSpreadOverTheContentBox) {
    for (CaptureScheme scheme : {CaptureScheme::Light, CaptureScheme::Dark}) {
        const CaptureFrame f = RenderCapture_Goose(scheme);
        ASSERT_GT(f.width, 0);
        const Spread s = GooseInk(f, RenderCapture_Backdrop(scheme));
        // A goose, not a speck: the default goose covers ~2% of its window.
        EXPECT_GT(s.pixels, f.width * f.height / 100)
            << "scheme " << static_cast<int>(scheme) << ": the goose drew almost nothing";
        // goh's judge needs two rows and two columns; a centred goose spans more.
        EXPECT_GE(s.rows.size(), 3u);
        EXPECT_GE(s.cols.size(), 3u);
    }
}

TEST(RenderCapture, GooseFrameCornersAreTheOpaqueBackdrop) {
    for (CaptureScheme scheme : {CaptureScheme::Light, CaptureScheme::Dark}) {
        const CaptureFrame f = RenderCapture_Goose(scheme);
        ASSERT_GT(f.width, 0);
        const CaptureRGB bg = RenderCapture_Backdrop(scheme);
        EXPECT_FALSE(DiffersFromBackdrop(f, 0, 0, bg));
        EXPECT_FALSE(DiffersFromBackdrop(f, f.width - 1, f.height - 1, bg));
        EXPECT_EQ(f.rgba[3], 255) << "the backdrop must be opaque: goh composites alpha onto black";
    }
}

TEST(RenderCapture, LightAndDarkBackdropsAreApart) {
    const CaptureRGB l = RenderCapture_Backdrop(CaptureScheme::Light);
    const CaptureRGB d = RenderCapture_Backdrop(CaptureScheme::Dark);
    EXPECT_GT((l.r + l.g + l.b) - (d.r + d.g + d.b), 3 * 96);
}

TEST(RenderCapture, GooseIsUprightAsInTheLiveFlippedWindow) {
    // The live per-goose view is flipped (BehaviorElementContentView isFlipped)
    // and Goose::pos is the goose's ground point in y-down device space: body,
    // neck and head stand ABOVE it, so in the live window most of the goose sits
    // above the window's centre row. Without the flip the frame shows it upside
    // down, which the ink judge cannot see; this can.
    const CaptureFrame f = RenderCapture_Goose(CaptureScheme::Dark);
    ASSERT_GT(f.width, 0);
    const CaptureRGB bg = RenderCapture_Backdrop(CaptureScheme::Dark);
    const int centre = f.height / 2;
    int above = 0, below = 0;
    for (int y = 0; y < f.height; ++y)
        for (int x = 0; x < f.width; ++x)
            if (DiffersFromBackdrop(f, x, y, bg)) (y < centre ? above : below)++;
    EXPECT_GT(above, 2 * below) << "goose ink above the centre row " << above
                                << ", below it " << below;
}

TEST(RenderCapture, WritePNGRoundTripsTheFrame) {
    const CaptureFrame f = RenderCapture_Goose(CaptureScheme::Light);
    const std::string path = FreshPath("goose-light.png");
    ASSERT_FALSE(path.empty());
    ASSERT_EQ(RenderCapture_WritePNG(f, path), "");

    NSURL* url = [NSURL fileURLWithPath:[NSString stringWithUTF8String:path.c_str()]];
    CGImageSourceRef src = CGImageSourceCreateWithURL((__bridge CFURLRef)url, nullptr);
    ASSERT_NE(src, nullptr);
    CGImageRef img = CGImageSourceCreateImageAtIndex(src, 0, nullptr);
    CFRelease(src);
    ASSERT_NE(img, nullptr);
    EXPECT_EQ(static_cast<int>(CGImageGetWidth(img)), f.width);
    EXPECT_EQ(static_cast<int>(CGImageGetHeight(img)), f.height);
    CGImageRelease(img);
}

TEST(RenderCapture, WritePNGRefusesAnEmptyFrameAndLeavesNoFile) {
    const std::string path = FreshPath("empty.png");
    ASSERT_FALSE(path.empty());
    EXPECT_NE(RenderCapture_WritePNG(CaptureFrame{}, path), "");
    struct stat st{};
    EXPECT_NE(stat(path.c_str(), &st), 0) << "a refused frame must leave no file";
}

TEST(RenderCapture, WritePNGNamesAnUnwritableDirectory) {
    const CaptureFrame f = RenderCapture_Goose(CaptureScheme::Light);
    const std::string path = FreshPath("missing-dir/goose.png");
    ASSERT_FALSE(path.empty());
    EXPECT_NE(RenderCapture_WritePNG(f, path), "");
}

TEST(RenderCapture, ParseReadsTheRequest) {
    const char* argv[] = {"CadGoose", "--render", "out.png", "--view", "goose", "--scheme", "dark"};
    char** av = const_cast<char**>(argv);
    EXPECT_TRUE(RenderCapture_IsRequest(7, av));
    CaptureRequest req;
    ASSERT_EQ(RenderCapture_Parse(7, av, &req), "");
    EXPECT_EQ(req.out, "out.png");
    EXPECT_EQ(req.view, "goose");
    EXPECT_EQ(req.scheme, CaptureScheme::Dark);
}

TEST(RenderCapture, ParseRefusesUnknownViewsSchemesAndMissingValues) {
    CaptureRequest req;
    const char* badView[] = {"CadGoose", "--render", "o.png", "--view", "desktop"};
    EXPECT_NE(RenderCapture_Parse(5, const_cast<char**>(badView), &req), "");
    const char* badScheme[] = {"CadGoose", "--render", "o.png", "--view", "goose", "--scheme", "sepia"};
    EXPECT_NE(RenderCapture_Parse(7, const_cast<char**>(badScheme), &req), "");
    const char* noOut[] = {"CadGoose", "--view", "goose", "--render"};
    EXPECT_NE(RenderCapture_Parse(4, const_cast<char**>(noOut), &req), "");
    const char* noView[] = {"CadGoose", "--render", "o.png"};
    EXPECT_NE(RenderCapture_Parse(3, const_cast<char**>(noView), &req), "");
}

TEST(RenderCapture, IsRequestIgnoresOtherCommands) {
    const char* argv[] = {"CadGoose", "start", "--foreground"};
    EXPECT_FALSE(RenderCapture_IsRequest(3, const_cast<char**>(argv)));
}

TEST(RenderCapture, ViewsNameGooseAndPreferences) {
    const auto& views = RenderCapture_Views();
    ASSERT_EQ(views.size(), 2u);
    EXPECT_EQ(views[0], "goose");
    EXPECT_EQ(views[1], "preferences");
}
