// test_render_capture_prefs.mm - the preferences view of `CadGoose --render`
// (CGS.PREFSSCHEME). The window is linked into the app only, so the test runs
// the built app's own command, exactly as scripts/capture_ui.sh does, against a
// fresh settings directory, and judges the PNG it writes:
//   - the scheme reaches the window: light draws a light window with dark text,
//     dark a dark window with light text (the window used to be forced dark);
//   - the detail pane on open shows the first row's controls (it used to be
//     empty until a row was clicked, while row 0 already looked selected).
// Each scheme is launched once per process and its PNG shared by every test
// that judges it (CG.TAUDPREFSONCE).
#import <CoreGraphics/CoreGraphics.h>
#import <Foundation/Foundation.h>
#import <ImageIO/ImageIO.h>
#include <gtest/gtest.h>

#include <algorithm>
#include <cstdlib>
#include <fcntl.h>
#include <map>
#include <spawn.h>
#include <string>
#include <sys/wait.h>
#include <vector>

#include "../../test_scratch.h"

extern char** environ;

namespace {

struct Png {
    int width = 0, height = 0;
    std::vector<uint8_t> rgba;
    int Lum(int x, int y) const {
        const size_t i = (static_cast<size_t>(y) * width + x) * 4;
        return (299 * rgba[i] + 587 * rgba[i + 1] + 114 * rgba[i + 2]) / 1000;
    }
};

Png ReadPng(const std::string& path) {
    Png p;
    NSURL* url = [NSURL fileURLWithPath:[NSString stringWithUTF8String:path.c_str()]];
    CGImageSourceRef src = CGImageSourceCreateWithURL((__bridge CFURLRef)url, nullptr);
    if (!src) return p;
    CGImageRef img = CGImageSourceCreateImageAtIndex(src, 0, nullptr);
    CFRelease(src);
    if (!img) return p;
    p.width = static_cast<int>(CGImageGetWidth(img));
    p.height = static_cast<int>(CGImageGetHeight(img));
    p.rgba.assign(static_cast<size_t>(p.width) * p.height * 4, 0);
    CGColorSpaceRef cs = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
    CGContextRef ctx = CGBitmapContextCreate(p.rgba.data(), p.width, p.height, 8,
                                             static_cast<size_t>(p.width) * 4, cs,
                                             kCGImageAlphaPremultipliedLast);
    CGColorSpaceRelease(cs);
    if (ctx) {
        CGContextDrawImage(ctx, CGRectMake(0, 0, p.width, p.height), img);
        CGContextRelease(ctx);
    }
    CGImageRelease(img);
    return p;
}

// How many times this process has spawned the app, per scheme
// (CG.TAUDPREFSONCE).
std::map<std::string, int>& Spawns() {
    static std::map<std::string, int> spawns;
    return spawns;
}

// Runs the built app's `--render OUT --view preferences --scheme SCHEME` with
// its own fresh settings directory, given in the child's environment only.
Png SpawnRender(const std::string& scheme) {
    ++Spawns()[scheme];
    const std::string dir = TestScratchMkdtemp("prefs_render");
    if (dir.empty()) return {};
    const std::string out = dir + "/preferences-" + scheme + ".png";
    const std::string cfg = "CADGOOSE_CONFIG_DIR=" + dir;
    std::vector<char*> env;
    for (char** e = environ; *e; ++e)
        if (std::string(*e).rfind("CADGOOSE_CONFIG_DIR=", 0) != 0) env.push_back(*e);
    env.push_back(const_cast<char*>(cfg.c_str()));
    env.push_back(nullptr);
    const char* argv[] = {CG_APP_BINARY, "--render", out.c_str(), "--view", "preferences",
                          "--scheme", scheme.c_str(), nullptr};
    posix_spawn_file_actions_t fa;
    posix_spawn_file_actions_init(&fa);
    posix_spawn_file_actions_addopen(&fa, 0, "/dev/null", O_RDONLY, 0);
    posix_spawn_file_actions_addopen(&fa, 1, "/dev/null", O_WRONLY, 0);
    posix_spawn_file_actions_addopen(&fa, 2, "/dev/null", O_WRONLY, 0);
    pid_t pid = 0;
    const int rc = posix_spawn(&pid, CG_APP_BINARY, &fa, nullptr, const_cast<char**>(argv),
                               env.data());
    posix_spawn_file_actions_destroy(&fa);
    if (rc != 0) return {};
    int status = 0;
    if (waitpid(pid, &status, 0) != pid || !WIFEXITED(status) || WEXITSTATUS(status) != 0)
        return {};
    return ReadPng(out);
}

// The scheme's render, made once per process and shared by every test that
// judges it. A failed render (no PNG) is not kept, so a later test launches
// again rather than inherit the failure.
const Png& RenderPreferences(const std::string& scheme) {
    static std::map<std::string, Png> renders;
    auto it = renders.find(scheme);
    if (it == renders.end() || it->second.width == 0)
        it = renders.insert_or_assign(scheme, SpawnRender(scheme)).first;
    return it->second;
}

int Median(std::vector<int> v) {
    if (v.empty()) return -1;
    std::nth_element(v.begin(), v.begin() + v.size() / 2, v.end());
    return v[v.size() / 2];
}

// The rendered window: an app bar on top (44 of 520 pt), the list on the left
// (444 of 627 pt), the detail pane on the right.
constexpr double kListRight = 444.0 / 627.0;
constexpr double kPaneLeft = 446.0 / 627.0;
constexpr double kBodyTop = 46.0 / 520.0;

struct Ink {
    int background = -1;  // median luminance of the region
    int dark = 0;         // pixels well below it
    int light = 0;        // pixels well above it
};

Ink RegionInk(const Png& p, double x0, double x1, double y0, double y1) {
    const int ax = static_cast<int>(p.width * x0), bx = static_cast<int>(p.width * x1);
    const int ay = static_cast<int>(p.height * y0), by = static_cast<int>(p.height * y1);
    std::vector<int> lums;
    for (int y = ay; y < by; ++y)
        for (int x = ax; x < bx; ++x) lums.push_back(p.Lum(x, y));
    Ink ink;
    ink.background = Median(lums);
    for (int l : lums) {
        if (l < ink.background - 80) ++ink.dark;
        if (l > ink.background + 80) ++ink.light;
    }
    return ink;
}

// Text ink a readable label row leaves at 2x: one short label is ~1,000 pixels.
constexpr int kTextInk = 1500;
// The detail pane's title and one labelled slider leave well over this.
constexpr int kPaneInk = 800;

TEST(PreferencesRender, LightSchemeDrawsALightWindowWithDarkText) {
    const Png& p = RenderPreferences("light");
    ASSERT_GT(p.width, 0) << "the app's --render preferences --scheme light wrote no PNG";
    const Ink list = RegionInk(p, 0.0, kListRight, kBodyTop, 1.0);
    EXPECT_GT(list.background, 170) << "the light window's background is dark";
    EXPECT_GT(list.dark, kTextInk) << "the light window carries no dark text";
}

TEST(PreferencesRender, DarkSchemeDrawsADarkWindowWithLightText) {
    const Png& p = RenderPreferences("dark");
    ASSERT_GT(p.width, 0) << "the app's --render preferences --scheme dark wrote no PNG";
    const Ink list = RegionInk(p, 0.0, kListRight, kBodyTop, 1.0);
    EXPECT_LT(list.background, 110) << "the dark window's background is light";
    EXPECT_GT(list.light, kTextInk) << "the dark window carries no light text";
}

// Each scheme is rendered once per test process, whatever the test order,
// filter or --gtest_repeat: one launch costs ~0.8 s instrumented, and a second
// launch of the same scheme into a fresh settings directory covered no app
// line the first did not (CG.TAUDPREFSONCE). The app is a separate process,
// so a repeat of this binary re-judging the same PNG loses no state the
// shuffled run looks for.
TEST(PreferencesRender, RendersEachSchemeOncePerProcess) {
    for (int pass = 0; pass < 2; ++pass)
        for (const char* scheme : {"light", "dark"}) RenderPreferences(scheme);
    EXPECT_EQ(Spawns()["light"], 1) << "the light scheme was rendered more than once";
    EXPECT_EQ(Spawns()["dark"], 1) << "the dark scheme was rendered more than once";
}

TEST(PreferencesRender, DetailPaneShowsTheFirstRowOnOpen) {
    for (const char* scheme : {"light", "dark"}) {
        const Png& p = RenderPreferences(scheme);
        if (p.width == 0) {
            ADD_FAILURE() << "the app's --render preferences --scheme " << scheme
                          << " wrote no PNG";
            continue;
        }
        const Ink pane = RegionInk(p, kPaneLeft, 1.0, kBodyTop, 1.0);
        EXPECT_GT(pane.dark + pane.light, kPaneInk)
            << scheme << ": the detail pane is empty on open";
    }
}

}  // namespace
