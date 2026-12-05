// ThreadSanitizer proof for ROADMAP M1.2: Config_SaveAll (main thread) racing
// the MCP server thread's writers must be data-race free. This binary is built
// with -fsanitize=thread (target CadGooseTsanTests); TSan reports any
// unsynchronized access as an error and halt_on_error makes it a red exit.
#include <gtest/gtest.h>
#include "../test_scratch.h"
#include <atomic>
#include <chrono>
#include <cstdlib>
#include <filesystem>
#include <string>
#include <thread>
#include <vector>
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

// Run `writer` on a second thread (the MCP server's role) while this thread
// saves, then return; TSan judges the interleaving. TSan reports a pair of
// accesses that no happens-before edge orders, however far apart they ran, so
// the count is not stress: it needs saves and writes both to happen between
// the thread's start and its join, with nothing but the code under test to
// order them. A fixed count of saves did not ensure that: a writer thread the
// scheduler starts late finds `stop` already set and never writes. So the
// saves run until the writer has written kWrites times (a relaxed counter,
// which TSan sees as no edge), bounded by 20 s; the 200 disk-writing saves
// this used to make cost 5-6 s a test and 600 config writes a run
// (CG.TAUDTSANLOOP).
constexpr int kSaves = 2;
constexpr int kWrites = 2;

template <typename Writer>
void RaceSaveAgainst(Writer writer) {
    std::atomic<bool> stop{false};
    std::atomic<int> written{0};
    std::thread mcp([&] {
        for (int i = 0; !stop.load(std::memory_order_relaxed); ++i) {
            writer(i);
            written.fetch_add(1, std::memory_order_relaxed);
        }
    });
    const auto deadline = std::chrono::steady_clock::now() + std::chrono::seconds(20);
    int saves = 0;
    while ((saves < kSaves || written.load(std::memory_order_relaxed) < kWrites) &&
           std::chrono::steady_clock::now() < deadline) {
        Config_SaveAll();
        ++saves;
    }
    stop.store(true);
    mcp.join();
    // A run without both halves proved nothing; say so rather than pass.
    EXPECT_GE(saves, kSaves);
    EXPECT_GE(written.load(), kWrites);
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
// This thread plays the main thread: it toggles the settings, for as long as
// it takes the MCP thread to issue 200 `request`s (and no longer than 20 s), so
// the two are certain to overlap however the scheduler starts them.
template <typename Request>
void RaceMainWritesAgainst(Request request) {
    std::atomic<bool> stop{false};
    std::atomic<int> issued{0};
    std::thread mcp([&] {
        for (int i = 0; !stop.load(std::memory_order_relaxed); ++i) {
            request(i);
            issued.fetch_add(1, std::memory_order_relaxed);
        }
    });
    const auto deadline = std::chrono::steady_clock::now() + std::chrono::seconds(20);
    for (int i = 0; issued.load(std::memory_order_relaxed) < 200 &&
                    std::chrono::steady_clock::now() < deadline; ++i) {
        g_config.behaviors.fun.ball = (i & 1) != 0;
        g_config.behaviors.info.nametag = (i & 1) == 0;
    }
    stop.store(true);
    mcp.join();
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
    std::atomic<bool> stop{false};
    std::thread mcp([&] {
        for (int i = 0; !stop.load(std::memory_order_relaxed); ++i)
            Hotkey_SetName(HotkeyId::HonckerHonk, (i & 1) ? kLongA : kLongB);
    });
    std::string value;
    for (int i = 0; i < 2000; ++i) Config_GetValueByKey("honcker_hotkey", &value, nullptr);
    stop.store(true);
    mcp.join();
    EXPECT_TRUE(value == kLongA || value == kLongB);
}
