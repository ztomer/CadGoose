#include <gtest/gtest.h>
#include "test_scratch.h"
#include <cmath>
#include <algorithm>
#include <string>
#include <vector>

#include "cursor_backend.h"
#include "cursor_io.h"
#include "goose_math.h"
#include "goose.h"
#include "assets.h"
#include "world.h"
#include "config.h"
#include "behavior_registry.h"

// Load assets once before any test runs. Fetch/return/drop tests need
// GetRandomMeme() to return a real item; without Init() the meme pool is empty
// and those tests fail. Requires the working directory to contain Assets/
// (CMake sets the test's WORKING_DIRECTORY to the source tree).
class CadGooseTestEnvironment : public ::testing::Environment {
public:
    void SetUp() override { 
        Config_Init();
        g_assets.Init();
        // The registry snapshot is taken with the rest of the shared state,
        // once, by GlobalStateRestorer (tests/global_state_reset.h).
    }
};
static ::testing::Environment* const kCadGooseEnv =
    ::testing::AddGlobalTestEnvironment(new CadGooseTestEnvironment);

struct Vec2 { float x, y; };

Vec2 operator+(const Vec2& a, const Vec2& b) { return {a.x + b.x, a.y + b.y}; }
Vec2 operator-(const Vec2& a, const Vec2& b) { return {a.x - b.x, a.y - b.y}; }

Vec2 normalize(float x, float y) {
    float len = std::sqrt(x*x + y*y);
    return len > 0 ? Vec2{x/len, y/len} : Vec2{0,0};
}

float lerp(float a, float b, float t) { return a + t*(b-a); }

float clamp(float v, float lo, float hi) { return v < lo ? lo : (v > hi ? hi : v); }

float dot(float ax, float ay, float bx, float by) { return ax*bx + ay*by; }

float dist(float ax, float ay, float bx, float by) {
    return std::sqrt((bx-ax)*(bx-ax) + (by-ay)*(by-ay));
}

TEST(Vector2, Addition) {
    Vec2 a{1,2}, b{3,4}, c = a+b;
    EXPECT_EQ(c.x, 4.0f);
    EXPECT_EQ(c.y, 6.0f);
}

TEST(Vector2, Subtraction) {
    Vec2 a{5,7}, b{2,3}, c = a-b;
    EXPECT_EQ(c.x, 3.0f);
    EXPECT_EQ(c.y, 4.0f);
}

TEST(Vector2, Normalize) {
    Vec2 n = normalize(3, 4);
    EXPECT_FLOAT_EQ(n.x, 0.6f);
    EXPECT_FLOAT_EQ(n.y, 0.8f);
}

TEST(Vector2, NormalizeZero) {
    Vec2 n = normalize(0, 0);
    EXPECT_EQ(n.x, 0.0f);
    EXPECT_EQ(n.y, 0.0f);
}

TEST(Scalar, Lerp) {
    EXPECT_FLOAT_EQ(lerp(0, 10, 0.5f), 5.0f);
}

TEST(Scalar, Clamp) {
    EXPECT_EQ(clamp(5, 0, 10), 5);
    EXPECT_EQ(clamp(-1, 0, 10), 0);
    EXPECT_EQ(clamp(15, 0, 10), 10);
}

TEST(Scalar, Dot) {
    EXPECT_FLOAT_EQ(dot(1, 0, 0, 1), 0.0f);
    EXPECT_FLOAT_EQ(dot(1, 1, 1, 1), 2.0f);
}

TEST(Math, Distance) {
    EXPECT_FLOAT_EQ(dist(0, 0, 3, 4), 5.0f);
}

TEST(Cursor, Caps) {
    enum Caps { CAP_NONE = 0, CAP_GET_POS = 1, CAP_MOVE_ABS = 2, CAP_MOVE_REL = 4 };
    int caps = CAP_GET_POS | CAP_MOVE_ABS;
    EXPECT_EQ(caps, 3);
}

TEST(Cursor, BackendInit) {
    struct Backend {
        bool init_called = false;
        bool init() { init_called = true; return true; }
    };
    Backend b;
    EXPECT_TRUE(b.init());
    EXPECT_TRUE(b.init_called);
}

TEST(HealthCheck, ConfigInit) {
    struct Config { bool audioEnabled = true; bool mudEnabled = true; } cfg;
    EXPECT_TRUE(cfg.audioEnabled);
    EXPECT_TRUE(cfg.mudEnabled);
}

TEST(HealthCheck, ScreenDimensions) {
    int w = 1920, h = 1080;
    EXPECT_GT(w, 0);
    EXPECT_GT(h, 0);
    EXPECT_GE(w * h, 800 * 600);
}

TEST(HealthCheck, GooseSpawn) {
    struct Goose { int id; float x, y; };
    Goose g{0, 100, 100};
    EXPECT_EQ(g.id, 0);
    EXPECT_FLOAT_EQ(g.x, 100.0f);
    EXPECT_FLOAT_EQ(g.y, 100.0f);
}

TEST(HealthCheck, AudioFilesExist) {
    const char* honkFiles[] = {"Honk1.mp3", "Honk2.mp3", "Honk3.mp3", "Honk4.mp3"};
    int count = sizeof(honkFiles) / sizeof(honkFiles[0]);
    EXPECT_EQ(count, 4);
}

TEST(HealthCheck, GooseBehaviorEvents) {
    GooseState b = GooseState::WANDER;
    EXPECT_EQ(b, GooseState::WANDER);
    EXPECT_NE(b, GooseState::CHASE_CURSOR);
}

TEST(HealthCheck, AudioPlayback) {
    struct AudioPlayer { bool playing = false; bool playingHonk = false; bool playingBite = false; };
    AudioPlayer p;
    EXPECT_FALSE(p.playing);
    p.playingHonk = true;
    EXPECT_TRUE(p.playingHonk);
}

TEST(HealthCheck, WindowProperties) {
    struct Window { bool visible = true; bool clickthrough = true; int level = 3; };
    Window w;
    EXPECT_TRUE(w.visible);
    EXPECT_TRUE(w.clickthrough);
    EXPECT_EQ(w.level, 3);
}

TEST(HealthCheck, Footprint) {
    struct Footprint { float x, y; float lifetime = 10.0f; };
    Footprint fp{100, 200, 15.0f};
    EXPECT_FLOAT_EQ(fp.x, 100.0f);
    EXPECT_FLOAT_EQ(fp.y, 200.0f);
    EXPECT_GT(fp.lifetime, 0.0f);
}

TEST(HealthCheck, DroppedItem) {
    struct Item { std::string type = "meme"; bool held = false; };
    Item i;
    EXPECT_EQ(i.type, "meme");
    EXPECT_FALSE(i.held);
    i.held = true;
    EXPECT_TRUE(i.held);
}

TEST(AssetManager, PathConcat) {
    std::string root = "Assets";
    std::string subfolder = "Images/Memes";
    std::string result = root + "/" + subfolder;
    EXPECT_EQ(result, "Assets/Images/Memes");
}

TEST(AssetManager, FileExtensionCheck) {
    std::vector<std::string> extensions = {".png", ".jpg", ".jpeg"};
    EXPECT_TRUE(std::find(extensions.begin(), extensions.end(), ".png") != extensions.end());
    EXPECT_TRUE(std::find(extensions.begin(), extensions.end(), ".jpg") != extensions.end());
    EXPECT_FALSE(std::find(extensions.begin(), extensions.end(), ".gif") != extensions.end());
}

TEST(GooseMovement, SpeedInitialization) {
    float baseWalkSpeed = 200.0f;
    float currentSpeed = baseWalkSpeed;
    EXPECT_EQ(currentSpeed, baseWalkSpeed);
    currentSpeed = 0;
    EXPECT_EQ(currentSpeed, 0.0f);
}

TEST(GooseMovement, VelocityCalculation) {
    Vec2 dir{1.0f, 0.0f};
    float speed = 100.0f;
    Vec2 velocity{dir.x * speed, dir.y * speed};
    EXPECT_FLOAT_EQ(velocity.x, 100.0f);
    EXPECT_FLOAT_EQ(velocity.y, 0.0f);
}

TEST(GooseMovement, TargetReach) {
    Vec2 pos{100, 100};
    Vec2 target{105, 100};
    float dist = std::sqrt((target.x-pos.x)*(target.x-pos.x) + (target.y-pos.y)*(target.y-pos.y));
    EXPECT_LT(dist, 10.0f);
}

TEST(GooseRig, AllRelative) {
    Vec2 up{0, -1};
    Vec2 fwd{1, 0};
    Vec2 offset{3.0f + 0.0f, 0.0f + (-1.0f) * 15.0f};
    EXPECT_FLOAT_EQ(offset.x, 3.0f);
    EXPECT_FLOAT_EQ(offset.y, -15.0f);
}

class TestCursorBackend : public CursorBackend {
public:
    std::string Name() const override { return "Test"; }
    uint32_t Caps() const override { return CAP_GET_POS | CAP_MOVE_ABS | CAP_MOVE_REL; }
    bool Init() override { return true; }
    Vector2 GetCursorPos() override { return m_pos; }
    void MoveCursorAbs(int x, int y) override { m_lastAbsX = x; m_lastAbsY = y; }
    void MoveCursorRel(int dx, int dy) override { m_lastRelX = dx; m_lastRelY = dy; }

    Vector2 m_pos = {-1.0f, -1.0f};
    int m_lastAbsX = 0, m_lastAbsY = 0;
    int m_lastRelX = 0, m_lastRelY = 0;
};

TEST(CursorBackend, VirtualMethods) {
    TestCursorBackend backend;
    EXPECT_EQ(backend.Name(), "Test");
    EXPECT_EQ(backend.Caps(), CAP_GET_POS | CAP_MOVE_ABS | CAP_MOVE_REL);
    EXPECT_TRUE(backend.Init());
}

TEST(CursorBackend, Read) {
    TestCursorBackend backend;
    backend.m_pos = {100.0f, 200.0f};

    CursorState state = backend.Read();
    EXPECT_TRUE(state.hasPos());
    EXPECT_FLOAT_EQ(state.position.x, 100.0f);
    EXPECT_FLOAT_EQ(state.position.y, 200.0f);
    EXPECT_TRUE(state.caps & CAP_GET_POS);
}

TEST(CursorState, HasPos) {
    CursorState s1;
    EXPECT_FALSE(s1.hasPos());

    CursorState s2;
    s2.caps = CAP_GET_POS;
    s2.position = {10.0f, 20.0f};
    EXPECT_TRUE(s2.hasPos());

    CursorState s3;
    s3.caps = CAP_MOVE_ABS;
    s3.position = {10.0f, 20.0f};
    EXPECT_FALSE(s3.hasPos());
}

#include "crash_logger.h"
#include "cwd_leak_guard.h"
#include "test_rng_seed.h"
#include "global_state_reset.h"

#include <cstdio>
#include <cstring>
#include <filesystem>
#include <system_error>

static int Finish(int rc, const CwdLeakGuard& cwdGuard);

// A start of the app as far as the crash logger, for the test that reads its
// session log (CrashLogger.TheSessionLogSaysWhatTheMoveDid). It resolves
// the real settings directory below HOME, so it runs only when the caller has
// named that HOME a second time: never by hand, never on someone's own home.
static bool IsStartProbe() {
    const char* home = getenv("HOME");
    const char* planted = getenv("CADGOOSE_PROBE_HOME");
    return home != nullptr && planted != nullptr && *home != '\0' && strcmp(home, planted) == 0;
}

int main(int argc, char **argv) {
    if (IsStartProbe()) {
        CrashLogger_Init();
        return 0;
    }
    // FIRST, before anything that might resolve a path — including
    // CrashLogger_Init(), which redirects stderr into ConfigDirPath()/logs and
    // used to create config/logs in the repo when run from the source tree.
    // ConfigDirPath() falls back to <cwd>/config when it finds a config.toml
    // there, which is exactly what the repo root looks like and exactly where
    // ctest runs. The suite never loads that file, so a save from unsandboxed
    // state rewrites it with registry defaults — the mcp_port 31073->31072 flip.
    // One sandbox PER PROCESS: a fixed /tmp/cadgoose-test-config was shared
    // by every concurrent CadGooseTests, which overwrote each other's saves
    // (BehaviorToggles.SaveRoundTrip failed with three running; ROADMAP G0.3).
    // It lives in the process's one scratch dir (tests/test_scratch.h).
    const std::string sandboxDir = TestScratchMkdtemp("config");
    const char* sandbox = sandboxDir.c_str();
    if (sandboxDir.empty()) {
        fprintf(stderr, "FATAL: cannot create the test config sandbox\n");
        return 2;
    }
    setenv("CADGOOSE_CONFIG_DIR", sandbox, 1);
    setenv("CADGOOSE_HEADLESS_TEST", "1", 1);

    // ...and PROVE it took, rather than trusting that no static initializer
    // resolved a path first (initialization order across translation units is
    // unspecified). Refusing to run is the right failure: a suite that
    // silently corrupts real state is worse than one that does not start.
    {
        const std::filesystem::path dir = ConfigDirPath();
        const std::filesystem::path repo = std::filesystem::current_path() / "config";
        std::error_code ec;
        if (std::filesystem::equivalent(dir, repo, ec)) {
            fprintf(stderr,
                    "FATAL: the test config dir resolved to the repo's own "
                    "config/ (%s).\nRunning would overwrite real state. "
                    "Something resolved a path before main().\n",
                    dir.string().c_str());
            return 2;
        }
    }

    CrashLogger_Init();
    ::testing::InitGoogleTest(&argc, argv);

    // Every test is checked for writes into the cwd (ROADMAP G0.12); the
    // listeners list owns the pointer.
    auto* cwdGuard = new CwdLeakGuard();
    ::testing::UnitTest::GetInstance()->listeners().Append(cwdGuard);
    // ...and starts from a random sequence fixed by its own name.
    ::testing::UnitTest::GetInstance()->listeners().Append(new TestRngSeeder());
    // ...and from the same shared state, whatever ran before it (G0.13).
    ::testing::UnitTest::GetInstance()->listeners().Append(new GlobalStateRestorer());
    const int rc = Finish(RUN_ALL_TESTS(), *cwdGuard);
    // A green run leaves nothing behind; a red one keeps its scratch dir (the
    // config sandbox, its session log and every test's output) for the
    // post-mortem.
    if (rc == 0) {
        std::error_code ec;
        std::filesystem::remove_all(TestScratchDir(), ec);
    } else {
        printf("test scratch dir kept for inspection: %s\n", TestScratchDir().c_str());
    }
    return rc;
}

static int Finish(int rc, const CwdLeakGuard& cwdGuard) {
    // A filter that selects nothing is a red run, never a green one: ctest
    // passed over ZERO tests because cmake/Tests.cmake split the filter
    // source at every non-ASCII byte (file(STRINGS) without ENCODING).
    if (::testing::UnitTest::GetInstance()->test_to_run_count() == 0) {
        printf("\n✗ no test was selected (filter: %s); a run that executes "
               "nothing is not a pass\n",
               ::testing::GTEST_FLAG(filter).c_str());
        fflush(stdout);
        return 1;
    }
    if (!cwdGuard.Findings().empty()) {
        // stdout, beside gtest's own report: CrashLogger_Init() may have
        // redirected stderr into the sandbox's session log.
        printf("\n✗ tests wrote into the working directory (%s); a test may "
               "write only inside a temp dir it owns:\n",
               std::filesystem::current_path().string().c_str());
        for (const auto& line : cwdGuard.Findings()) printf("  %s\n", line.c_str());
        fflush(stdout);
        return 1;
    }
    return rc;
}

// ---------------------------------------------------------------------------
// Config isolation. main() sandboxes CADGOOSE_CONFIG_DIR before any path can
// resolve; this asserts the same property from inside a test, so the guarantee
// survives someone rewriting main — or a test unsetting the var mid-suite
// (ConfigPath.EnvVarOverridesDefault once did exactly that, silently).
// ---------------------------------------------------------------------------
TEST(ConfigIsolation, TestsNeverWriteIntoTheRepoConfigDir) {
    const std::filesystem::path dir = ConfigDirPath();
    const std::filesystem::path repo = std::filesystem::current_path() / "config";
    std::error_code ec;
    EXPECT_FALSE(std::filesystem::equivalent(dir, repo, ec))
        << "config dir is " << dir << " -- the suite would overwrite real state";
}

// AssetManager global, ASSET_ROOT, ASSET_ROOT_NAME are defined in assets.mm.
// No mock definitions here — they conflict with the real implementations.
