// ThreadSanitizer proof for ROADMAP M1.2: Config_SaveAll (main thread) racing
// the MCP server thread's writers must be data-race free. This binary is built
// with -fsanitize=thread (target CadGooseTsanTests); TSan reports any
// unsynchronized access as an error and halt_on_error makes it a red exit.
#include <gtest/gtest.h>
#include "../test_scratch.h"
#include <algorithm>
#include <atomic>
#include <chrono>
#include <cstdlib>
#include <filesystem>
#include <string>
#include <thread>
#include <vector>
#include "ai_provider_route.h"
#include "command_socket.h"
#include "config.h"
#include "config_string.h"
#include "hotkey_cache.h"
#include "mcp_server.h"

namespace fs = std::filesystem;

std::vector<std::vector<std::string>> CommandSocketStub_GetCommands();
void CommandSocketStub_Reset();

namespace {

// Long enough that every assignment reallocates (no small-string buffer), so
// an unsynchronized read sees a freed buffer, not just a torn short string.
const std::string kLongA(64, 'a');
const std::string kLongB(96, 'b');

class ConfigSaveRace : public ::testing::Test {
protected:
    void SetUp() override {
        Config_Init();
        const std::string dirTemplate = TestScratchMkdtemp("tsan");
        const char* dirResult = dirTemplate.empty() ? nullptr : dirTemplate.c_str();
        ASSERT_NE(dirResult, nullptr);
        m_dir = dirResult;
        m_override.emplace(m_dir);
    }
    void TearDown() override {
        m_override.reset();
        std::error_code ec;
        fs::remove_all(m_dir, ec);
    }
    fs::path m_dir;
    std::optional<ScopedConfigDirOverride> m_override;
};

// Run `writer` on a second thread (the MCP server's role) and `onMain` on this
// one, and let TSan judge the pair. TSan reports two accesses that no
// happens-before edge orders, however far apart in time they ran, so neither
// a count nor an overlap is stress: the proof needs both halves to run between
// the thread's start and its join with nothing but the code under test to
// order them. So the writer writes kWrites times and then idles, and this
// thread waits for those writes (a relaxed load, which TSan sees as no edge)
// before it runs `onMain` kMains times; the run fails if either half is
// missing, bounded by 20 s.
//
// Two properties of TSan shape this (probed on this toolchain, CG.TAUDTSANLOOP):
// it names the earlier access of a race only while it can restore that
// access's stack from its thread's event trace (a probe lost it between 40K
// and 200K later events), and when it cannot, it drops the report AND disarms
// the address, so no later race on it is reported either. Hence the order.
// The writer's accesses come first and its trace then stays short: it idles
// asleep, polling with a backoff, instead of writing on (a writer spinning
// through writes while a save ran lost its first write, and an unlocked
// ConfigOption_SetString passed 1 run of 20). And this thread touches nothing
// of the writer's before the writes: with one save before them, the same
// fault passed 20 runs of 20 (a larger history_size did not change that, so
// the save's read is lost some other way). The 200 disk-writing saves this
// used to make cost 5-6 s a test; a test now saves kMains times.
constexpr int kWrites = 2;
constexpr int kMains = 2;

template <typename Writer, typename OnMain>
void RaceOnMainAgainst(Writer writer, OnMain onMain) {
    std::atomic<bool> stop{false};
    std::atomic<int> written{0};
    std::thread mcp([&] {
        for (int i = 0; i < kWrites; ++i) {
            writer(i);
            written.fetch_add(1, std::memory_order_relaxed);
        }
        for (auto nap = std::chrono::milliseconds(1); !stop.load(std::memory_order_relaxed);
             nap = std::min(nap * 2, std::chrono::milliseconds(8))) {
            std::this_thread::sleep_for(nap);
        }
    });
    const auto deadline = std::chrono::steady_clock::now() + std::chrono::seconds(20);
    while (written.load(std::memory_order_relaxed) < kWrites &&
           std::chrono::steady_clock::now() < deadline) {
        std::this_thread::yield();
    }
    int mains = 0;
    if (written.load(std::memory_order_relaxed) == kWrites) {
        for (; mains < kMains; ++mains) onMain(mains);
    }
    stop.store(true);
    mcp.join();
    // A run without both halves proved nothing; say so rather than pass.
    EXPECT_EQ(mains, kMains);
    EXPECT_EQ(written.load(), kWrites);
}

template <typename Writer>
void RaceSaveAgainst(Writer writer) {
    RaceOnMainAgainst(writer, [](int) { Config_SaveAll(); });
}

}  // namespace

TEST_F(ConfigSaveRace, SaveAgainstSetHotkey) {
    RaceSaveAgainst([](int i) {
        Hotkey_SetName(HotkeyId::Portal1, (i & 1) ? kLongA : kLongB);
    });
    std::string name = Hotkey_Name(HotkeyId::Portal1);
    EXPECT_TRUE(name == kLongA || name == kLongB);
}

// Any registry string writer (socket `set`, a reload), not only hotkeys.
TEST_F(ConfigSaveRace, SaveAgainstRegistryStringWrite) {
    const ConfigOption* opt = Config_FindOptionByKey("custom_model");
    ASSERT_NE(opt, nullptr);
    RaceSaveAgainst([opt](int i) { ConfigOption_SetString(*opt, (i & 1) ? kLongA : kLongB); });
}

// ROADMAP M1.6: MCP `set_config` runs on the MCP server thread. It used to
// flip the plain bool fields of g_config right there, racing every
// main-thread reader (Config_SaveAll here, the tick loop in the app). The
// write must reach g_config only on the thread that owns it.
TEST_F(ConfigSaveRace, SaveAgainstMcpSetConfig) {
    CommandSocketStub_Reset();
    RaceSaveAgainst([](int i) {
        MCP_CallTool("set_config", (i & 1) ? R"({"key":"behaviors.fun.ball","value":true})"
                                           : R"({"key":"behaviors.fun.ball","value":false})");
    });
    // Clean under TSan is only half the proof: the write must also have been
    // sent to the owning thread, not dropped.
    const auto sent = CommandSocketStub_GetCommands();
    ASSERT_FALSE(sent.empty());
    ASSERT_EQ(sent.front().size(), 3U);
    EXPECT_EQ(sent.front()[0], "set_config");
    EXPECT_EQ(sent.front()[1], "behaviors.fun.ball");
    CommandSocketStub_Reset();
}

// ROADMAP M1.7: the read half. MCP `get_config` and `resources/read` run on the
// MCP server thread; the bool settings belong to the main thread (the config
// window, a socket `enable`, `set_config` all write them there). Reading them
// on the MCP thread raced those writes. The read must go through the command
// socket and be answered on the owning thread -- here the stub answers with a
// canned reply, so a clean run also proves the MCP thread never touched g_config.
namespace {
// This thread plays the main thread and toggles the settings, the MCP thread
// issues `request`s; RaceOnMainAgainst makes both happen.
template <typename Request>
void RaceMainWritesAgainst(Request request) {
    RaceOnMainAgainst(request, [](int i) {
        g_config.behaviors.fun.ball = (i & 1) != 0;
        g_config.behaviors.info.nametag = (i & 1) == 0;
    });
}
}  // namespace

TEST_F(ConfigSaveRace, McpGetConfigAgainstMainThreadWrites) {
    CommandSocketStub_Reset();
    RaceMainWritesAgainst([](int) { MCP_CallTool("get_config", "{}"); });
    const auto sent = CommandSocketStub_GetCommands();
    ASSERT_FALSE(sent.empty());
    EXPECT_EQ(sent.front()[0], "get_config");
    CommandSocketStub_Reset();
}

TEST_F(ConfigSaveRace, McpResourceReadAgainstMainThreadWrites) {
    CommandSocketStub_Reset();
    RaceMainWritesAgainst([](int i) {
        MCP_HandleRequest(i & 1 ? R"({"jsonrpc":"2.0","id":1,"method":"resources/read","params":{"uri":"config://behaviors/fun"}})"
                                : R"({"jsonrpc":"2.0","id":1,"method":"resources/read","params":{"uri":"config://behaviors"}})");
    });
    const auto sent = CommandSocketStub_GetCommands();
    ASSERT_FALSE(sent.empty());
    EXPECT_EQ(sent.front()[0], "get_config");
    CommandSocketStub_Reset();
}

TEST_F(ConfigSaveRace, GetAgainstSetHotkeyThroughRegistry) {
    std::string value;
    RaceOnMainAgainst(
        [](int i) { Hotkey_SetName(HotkeyId::HonckerHonk, (i & 1) ? kLongA : kLongB); },
        [&value](int) { Config_GetValueByKey("honcker_hotkey", &value, nullptr); });
    EXPECT_TRUE(value == kLongA || value == kLongB);
}

// CG.STRBARE: the AI clients resolve their route (endpoint and model, registry
// strings) on a background thread -- the chat client's completion path, the
// text meme generator's queue -- while the thread that applies a `set` command
// rewrites the same strings through the registry. The route must copy them
// under the registry string lock, or this is a data race.
TEST_F(ConfigSaveRace, AiClientRouteReadAgainstRegistryWrite) {
    const int savedProvider = g_config.ai.providerType;
    g_config.ai.providerType = Config::kProviderCustom;
    std::string model;
    RaceOnMainAgainst(
        [&model](int) { model = ResolveAIProviderRoute(g_config.ai).model; },
        [](int i) { Config_SetValueByKey("custom_model", (i & 1) ? kLongA : kLongB, nullptr); });
    g_config.ai.providerType = savedProvider;
    std::string value;
    ASSERT_TRUE(Config_GetValueByKey("custom_model", &value, nullptr));
    EXPECT_TRUE(value == kLongA || value == kLongB);
    EXPECT_FALSE(model.empty());
}
