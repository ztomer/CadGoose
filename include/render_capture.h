// render_capture.h - the app's OFFSCREEN capture (CGS.CAPTUREDECL, goh GOH_CAPTURE).
//
// `CadGoose --render OUT.png --view VIEW [--scheme light|dark]` draws one view
// of the real UI into a bitmap and writes it as a PNG, without ordering any
// window onto the display: no Screen Recording grant, no focus grab, and a
// frame that says something (a screen grab without the grant is black).
//
//   goose        the production Goose::draw through the production CGRenderer,
//                with the live per-goose window's flipped CTM, over an opaque
//                desktop backdrop (the live window is transparent, so a frame
//                without one would judge the goose against nothing).
//   preferences  the real ConfigGUIWindowController's content view, laid out
//                and drawn with cacheDisplayInRect: (window never ordered front).
//
// tools/capture_ui.sh runs every view in both schemes into $GOH_CAPTURE_OUT.
#pragma once

#include <cstdint>
#include <string>
#include <vector>

enum class CaptureScheme { Light, Dark };

// An RGBA (8 bits per channel, premultiplied, row 0 at the top) frame.
struct CaptureFrame {
    int width = 0;
    int height = 0;
    std::vector<uint8_t> rgba;
};

// The opaque backdrop the goose view is drawn over, per scheme (RGB).
struct CaptureRGB { uint8_t r, g, b; };
CaptureRGB RenderCapture_Backdrop(CaptureScheme scheme);

// The goose view is the middle of the live per-goose window (600 points square,
// mostly empty room for a held item) at a Retina display's backing scale: what
// the screen shows of one default goose, cropped so it is not a speck.
constexpr float kCaptureGoosePoints = 200.0f;
constexpr int kCaptureScale = 2;

// The goose view: one default goose, posed and rig-solved, at the centre of a
// kCaptureGoosePoints * kCaptureScale pixel frame. Empty frame (width 0) on
// failure.
CaptureFrame RenderCapture_Goose(CaptureScheme scheme);

// Writes FRAME to PATH as a PNG, atomically (a sibling temp file renamed over
// PATH). Returns "" on success, otherwise the reason; on failure PATH is left
// as it was.
std::string RenderCapture_WritePNG(const CaptureFrame& frame, const std::string& path);

// The views `--render` knows, in the order tools/capture_ui.sh renders them.
const std::vector<std::string>& RenderCapture_Views();

struct CaptureRequest {
    std::string out;
    std::string view;
    CaptureScheme scheme = CaptureScheme::Light;
};

// True when argv asks for a render (`--render` anywhere in it).
bool RenderCapture_IsRequest(int argc, char** argv);

// Parses `--render OUT.png --view VIEW [--scheme light|dark]`. Returns "" and
// fills REQ, or the usage error (an unknown view or scheme, a missing value).
std::string RenderCapture_Parse(int argc, char** argv, CaptureRequest* req);

// App only (render_capture_main.mm, which links the preferences window): the
// `--render` command. Exit status: 0 written, 2 usage error, 1 render or write
// failure; each failure names its reason on stderr.
int RenderCapture_Main(int argc, char** argv);
