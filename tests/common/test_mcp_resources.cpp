#include <gtest/gtest.h>
#include <string>
#include <vector>
#include "mcp_server.h"
#include "config.h"
#include "app_actions.h"
#include "command_socket.h"

extern void CommandSocketStub_SetResult(bool success);
extern void CommandSocketStub_SetResponse(const std::string& response);
extern void CommandSocketStub_SetError(const std::string& error);
void CommandSocketStub_SetHandler(CommandHandler handler);
void CommandSocketStub_Reset();

// get_config and resources/read are answered by the app on its main thread
// (ROADMAP M1.7): the MCP thread only sends the command. These tests read the
// settings through the same handler the real socket hands the command to.
class MCPConfigReads : public ::testing::Test {
protected:
    void SetUp() override { CommandSocketStub_SetHandler(AppActions_HandleCommand); }
    void TearDown() override { CommandSocketStub_Reset(); }
};

TEST(MCPResources, ListReturnsAllUris) {
    std::string resp = MCP_HandleRequest(
        "{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"resources/list\"}");
    EXPECT_NE(resp.find("config://behaviors"), std::string::npos);
    EXPECT_NE(resp.find("config://behaviors/fun"), std::string::npos);
    EXPECT_NE(resp.find("config://behaviors/control"), std::string::npos);
    EXPECT_NE(resp.find("config://behaviors/info"), std::string::npos);
    EXPECT_NE(resp.find("config://behaviors/systems"), std::string::npos);
}

TEST(MCPResources, ListHasMimeType) {
    std::string resp = MCP_HandleRequest(
        "{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"resources/list\"}");
    EXPECT_NE(resp.find("mimeType"), std::string::npos);
    EXPECT_NE(resp.find("application/json"), std::string::npos);
}

TEST_F(MCPConfigReads, MCPResources_ReadBehaviors) {
    std::string resp = MCP_HandleRequest(
        "{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"resources/read\","
        "\"params\":{\"uri\":\"config://behaviors\"}}");
    EXPECT_NE(resp.find("\"id\":1"), std::string::npos);
    EXPECT_NE(resp.find("ball"), std::string::npos);
    EXPECT_NE(resp.find("honcker"), std::string::npos);
    EXPECT_NE(resp.find("nametag"), std::string::npos);
    EXPECT_NE(resp.find("health"), std::string::npos);
    EXPECT_NE(resp.find("honcker_hotkey"), std::string::npos);
}

TEST_F(MCPConfigReads, MCPResources_ReadFun) {
    std::string resp = MCP_HandleRequest(
        "{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"resources/read\","
        "\"params\":{\"uri\":\"config://behaviors/fun\"}}");
    EXPECT_NE(resp.find("ball"), std::string::npos);
    EXPECT_NE(resp.find("breadCrumbs"), std::string::npos);
    EXPECT_NE(resp.find("hats"), std::string::npos);
    EXPECT_NE(resp.find("rainbow"), std::string::npos);
    EXPECT_NE(resp.find("acid"), std::string::npos);
    EXPECT_NE(resp.find("anger"), std::string::npos);
    EXPECT_EQ(resp.find("honcker"), std::string::npos);
}

TEST_F(MCPConfigReads, MCPResources_ReadControl) {
    std::string resp = MCP_HandleRequest(
        "{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"resources/read\","
        "\"params\":{\"uri\":\"config://behaviors/control\"}}");
    EXPECT_NE(resp.find("honcker"), std::string::npos);
    EXPECT_NE(resp.find("jail"), std::string::npos);
    EXPECT_NE(resp.find("portals"), std::string::npos);
    EXPECT_NE(resp.find("drag"), std::string::npos);
    EXPECT_EQ(resp.find("ball"), std::string::npos);
}

TEST_F(MCPConfigReads, MCPResources_ReadInfo) {
    std::string resp = MCP_HandleRequest(
        "{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"resources/read\","
        "\"params\":{\"uri\":\"config://behaviors/info\"}}");
    EXPECT_NE(resp.find("nametag"), std::string::npos);
    EXPECT_NE(resp.find("presence"), std::string::npos);
    EXPECT_NE(resp.find("configGUI"), std::string::npos);
    EXPECT_EQ(resp.find("health"), std::string::npos);
}

TEST_F(MCPConfigReads, MCPResources_ReadSystems) {
    std::string resp = MCP_HandleRequest(
        "{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"resources/read\","
        "\"params\":{\"uri\":\"config://behaviors/systems\"}}");
    EXPECT_NE(resp.find("health"), std::string::npos);
    EXPECT_NE(resp.find("ai"), std::string::npos);
    EXPECT_NE(resp.find("pomodoro"), std::string::npos);
    EXPECT_EQ(resp.find("ball"), std::string::npos);
}

TEST(MCPResources, ReadUnknown) {
    std::string resp = MCP_HandleRequest(
        "{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"resources/read\","
        "\"params\":{\"uri\":\"config://nonexistent\"}}");
    EXPECT_NE(resp.find("\"code\":-32602"), std::string::npos);
}

TEST(MCPResources, ReadMissingUri) {
    std::string resp = MCP_HandleRequest(
        "{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"resources/read\","
        "\"params\":{}}");
    EXPECT_NE(resp.find("\"code\":-32602"), std::string::npos);
}

TEST_F(MCPConfigReads, MCPDirect_CallToolWrapsResponse) {
    std::string resp = MCP_CallTool("get_config", "{}");
    EXPECT_NE(resp.find("\"type\":\"text\""), std::string::npos);
    EXPECT_NE(resp.find("fun"), std::string::npos);
}

TEST(MCPDirect, UnknownTool) {
    std::string resp = MCP_CallTool("nonexistent_tool", "{}");
    EXPECT_NE(resp.find("error"), std::string::npos);
    EXPECT_NE(resp.find("unknown"), std::string::npos);
}

TEST(MCPDirect, ToolNameInResponse) {
    std::string resp = MCP_CallTool("spawn_goose", "{}");
    EXPECT_TRUE(resp.find("error") != std::string::npos ||
                resp.find("ok") != std::string::npos);
}

TEST(MCPDirect, EnableDisableBehavior) {
    std::string resp = MCP_CallTool("enable_behavior", "{\"id\":\"ball\"}");
    EXPECT_TRUE(resp.find("error") != std::string::npos ||
                resp.find("ok") != std::string::npos);
    resp = MCP_CallTool("disable_behavior", "{\"id\":\"ball\"}");
    EXPECT_TRUE(resp.find("error") != std::string::npos ||
                resp.find("ok") != std::string::npos);
}

TEST(MCPEdgeCase, JsonWithExtraFields) {
    std::string resp = MCP_HandleRequest(
        "{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"initialize\","
        "\"extra\":\"ignored\"}");
    EXPECT_NE(resp.find("\"protocolVersion\":\"2026-07-28\""), std::string::npos);
}

TEST(MCPEdgeCase, StringIdWithSpecialChars) {
    std::string resp = MCP_HandleRequest(
        "{\"jsonrpc\":\"2.0\",\"id\":\"test-id-123\",\"method\":\"initialize\"}");
    EXPECT_NE(resp.find("\"protocolVersion\":\"2026-07-28\""), std::string::npos);
    EXPECT_NE(resp.find("\"id\":\"test-id-123\""), std::string::npos);
}

TEST(MCPEdgeCase, BooleanId) {
    std::string resp = MCP_HandleRequest(
        "{\"jsonrpc\":\"2.0\",\"id\":true,\"method\":\"initialize\"}");
    EXPECT_NE(resp.find("\"protocolVersion\":\"2026-07-28\""), std::string::npos);
}

TEST(MCPEdgeCase, NumericIdZero) {
    std::string resp = MCP_HandleRequest(
        "{\"jsonrpc\":\"2.0\",\"id\":0,\"method\":\"initialize\"}");
    EXPECT_NE(resp.find("\"protocolVersion\":\"2026-07-28\""), std::string::npos);
    EXPECT_NE(resp.find("\"id\":0"), std::string::npos);
}

TEST_F(MCPConfigReads, MCPEdgeCase_SetAllTogglesThenVerifyGetConfig) {
    std::vector<bool*> toggles = {
        &g_config.behaviors.fun.ball,
        &g_config.behaviors.fun.hats,
        &g_config.behaviors.control.honcker,
        &g_config.behaviors.info.nametag,
        &g_config.behaviors.systems.health
    };
    for (auto* ptr : toggles) {
        bool orig = *ptr;
        *ptr = true;
        std::string resp = MCP_CallTool("get_config", "{}");
        EXPECT_NE(resp.find("true"), std::string::npos)
            << "get_config should contain 'true' for enabled toggle";
        *ptr = orig;
    }
}

TEST(MCPEdgeCase, ToolsCallViaHandleRequestMissingName) {
    std::string resp = MCP_HandleRequest(
        "{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"tools/call\","
        "\"params\":{}}");
    EXPECT_NE(resp.find("-32602"), std::string::npos);
}

TEST(MCPEdgeCase, ToolsCallViaHandleRequestUnknownTool) {
    std::string resp = MCP_HandleRequest(
        "{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"tools/call\","
        "\"params\":{\"name\":\"bogus_tool\"}}");
    EXPECT_NE(resp.find("unknown"), std::string::npos);
}

TEST(MCPEdgeCase, CanCallMCPHandleRequestReentrant) {
    std::string resp1 = MCP_HandleRequest(
        "{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"tools/list\"}");
    std::string resp2 = MCP_HandleRequest(
        "{\"jsonrpc\":\"2.0\",\"id\":2,\"method\":\"resources/list\"}");
    EXPECT_NE(resp1.find("spawn_goose"), std::string::npos);
    EXPECT_NE(resp2.find("config://behaviors"), std::string::npos);
}

TEST_F(MCPConfigReads, MCPEdgeCase_AllDefaultHotkeysAppearInGetConfig) {
    std::string resp = MCP_CallTool("get_config", "{}");
    for (const auto& val : {"f", "o", "p", "1", "2", "0"}) {
        EXPECT_NE(resp.find(R"(\")" + std::string(val) + R"(\")"),
                  std::string::npos)
            << "default hotkey value \"" << val << "\" should appear in config";
    }
    EXPECT_NE(resp.find("right shift"), std::string::npos);
}

TEST_F(MCPConfigReads, MCPEdgeCase_SetAndGetHotkeyRoundTrip) {
    std::string orig = ConfigString_Get(g_config.behaviors.jail.hotkeyO);
    std::string resp = MCP_CallTool("set_hotkey",
        "{\"hotkey\":\"jail_hotkey_o\",\"value\":\"cmd+shift+j\"}");
    EXPECT_NE(resp.find("ok"), std::string::npos);
    EXPECT_EQ(ConfigString_Get(g_config.behaviors.jail.hotkeyO), "cmd+shift+j");
    resp = MCP_CallTool("get_config", "{}");
    EXPECT_NE(resp.find("cmd+shift+j"), std::string::npos);
    ConfigString_Set(g_config.behaviors.jail.hotkeyO, orig);
}

TEST(MCPEdgeCase, MismatchedToolName) {
    std::string resp = MCP_CallTool("tools/list", "");
    EXPECT_NE(resp.find("error"), std::string::npos);
    EXPECT_NE(resp.find("unknown"), std::string::npos);
}

TEST(MCPEdgeCase, LargeHotkeyValue) {
    std::string orig = ConfigString_Get(g_config.behaviors.honcker.hotkey);
    std::string longKey = "ctrl+alt+cmd+shift+fn+space";
    MCP_CallTool("set_hotkey",
        "{\"hotkey\":\"honcker_hotkey\",\"value\":\"" + longKey + "\"}");
    EXPECT_EQ(ConfigString_Get(g_config.behaviors.honcker.hotkey), longKey);
    ConfigString_Set(g_config.behaviors.honcker.hotkey, orig);
}

TEST_F(MCPConfigReads, MCPEdgeCase_GetConfigResponseStartsWithContentWrapper) {
    std::string resp = MCP_CallTool("get_config", "{}");
    EXPECT_NE(resp.find(R"("content")"), std::string::npos);
    EXPECT_NE(resp.find(R"("type":"text")"), std::string::npos);
}

TEST(MCPTools, GetOpenAIToolsReturnsArray) {
    std::string resp = MCP_GetOpenAITools();
    EXPECT_EQ(resp.front(), '[');
    EXPECT_EQ(resp.back(), ']');
    EXPECT_NE(resp.find("spawn_goose"), std::string::npos);
    EXPECT_NE(resp.find("send_chat"), std::string::npos);
    EXPECT_NE(resp.find("\"type\":\"function\""), std::string::npos);
}

TEST(MCPTools, GetOpenAIToolsHasRequiredParams) {
    std::string resp = MCP_GetOpenAITools();
    EXPECT_NE(resp.find("\"message\""), std::string::npos);
}

TEST(MCPTools, SpawnGooseWithName) {
    CommandSocketStub_SetResponse("ok");
    std::string resp = MCP_CallTool("spawn_goose", "{\"name\":\"TestGoose\"}");
    EXPECT_TRUE(resp.find("error") == std::string::npos);
}

TEST(MCPTools, ClearGeese) {
    CommandSocketStub_SetResponse("ok");
    std::string resp = MCP_CallTool("clear_geese", "{}");
    EXPECT_TRUE(resp.find("error") == std::string::npos ||
                resp.find("ok") != std::string::npos);
}

TEST(MCPTools, HonkCommand) {
    CommandSocketStub_SetResponse("ok");
    std::string resp = MCP_CallTool("honk", "{}");
    EXPECT_TRUE(resp.find("error") == std::string::npos ||
                resp.find("ok") != std::string::npos);
}

TEST(MCPTools, FetchWithType) {
    CommandSocketStub_SetResponse("ok");
    std::string resp = MCP_CallTool("fetch", "{\"type\":\"meme\"}");
    EXPECT_TRUE(resp.find("error") == std::string::npos ||
                resp.find("ok") != std::string::npos);
}

TEST(MCPTools, FetchWithoutType) {
    CommandSocketStub_SetResponse("ok");
    std::string resp = MCP_CallTool("fetch", "{}");
    EXPECT_TRUE(resp.find("error") == std::string::npos ||
                resp.find("ok") != std::string::npos);
}

TEST(MCPTools, GooseStatus) {
    CommandSocketStub_SetResponse("goose_count=3");
    std::string resp = MCP_CallTool("goose_status", "{}");
    EXPECT_TRUE(resp.find("error") == std::string::npos || resp.find("goose") != std::string::npos);
}

TEST(MCPTools, EnableBehaviorNoId) {
    std::string resp = MCP_CallTool("enable_behavior", "{}");
    EXPECT_NE(resp.find("error"), std::string::npos);
    EXPECT_NE(resp.find("id"), std::string::npos);
}

TEST(MCPTools, DisableBehaviorNoId) {
    std::string resp = MCP_CallTool("disable_behavior", "{}");
    EXPECT_NE(resp.find("error"), std::string::npos);
    EXPECT_NE(resp.find("id"), std::string::npos);
}

TEST(MCPTools, OpenPreferences) {
    CommandSocketStub_SetResponse("ok");
    std::string resp = MCP_CallTool("open_preferences", "{}");
    EXPECT_TRUE(resp.find("error") == std::string::npos ||
                resp.find("ok") != std::string::npos);
}

TEST(MCPTools, SendChat) {
    CommandSocketStub_SetResponse("chat sent");
    std::string resp = MCP_CallTool("send_chat", "{\"message\":\"hello\"}");
    EXPECT_TRUE(resp.find("error") == std::string::npos);
}

TEST(MCPTools, SendChatEmptyMessage) {
    std::string resp = MCP_CallTool("send_chat", "{}");
    EXPECT_NE(resp.find("error"), std::string::npos);
    EXPECT_NE(resp.find("message"), std::string::npos);
}

TEST(MCPTools, CommandSocketFailureWithError) {
    CommandSocketStub_SetResult(false);
    CommandSocketStub_SetError("Connection refused");
    std::string resp = MCP_CallTool("honk", "{}");
    EXPECT_NE(resp.find("error"), std::string::npos);
    EXPECT_NE(resp.find("Connection refused"), std::string::npos);
}

TEST(MCPTools, CommandSocketFailureNoError) {
    CommandSocketStub_SetResult(false);
    CommandSocketStub_SetError("");
    std::string resp = MCP_CallTool("honk", "{}");
    EXPECT_NE(resp.find("error"), std::string::npos);
    EXPECT_NE(resp.find("failed to send"), std::string::npos);
}

TEST(MCPTools, ResponseTrimmingRemovesNewlines) {
    CommandSocketStub_SetResult(true);
    CommandSocketStub_SetResponse("ok\nresult");
    std::string resp = MCP_CallTool("honk", "{}");
    EXPECT_NE(resp.find("okresult"), std::string::npos);
    EXPECT_EQ(resp.find("\n"), std::string::npos);
    EXPECT_EQ(resp.find("\r"), std::string::npos);
}
