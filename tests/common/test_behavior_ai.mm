// ===========================
// test_behavior_ai.mm
// Unit tests for the AI chat: canned fallback, client route, reply routing
// ===========================
#include "gtest/gtest.h"
#include <ostream>
#include <string>

#import <Cocoa/Cocoa.h>

#include "ai_mcp_bridge.h"
#include "behaviors/ai_fallback_reply.h"
#include "config.h"

#pragma mark - Canned fallback reply (the production chooser in ai_fallback_reply.mm)

static NSString* const kGooseName = @"Gerald";

// The keyword reply as text; "(none)" when no keyword chose one.
static std::string KeywordReply(const char* message) {
    @autoreleasepool {
        NSString* reply = AIFallbackKeywordReply(@(message), kGooseName);
        return reply ? std::string(reply.UTF8String) : "(none)";
    }
}

static constexpr const char* kNoKeyword = "(none)";
static constexpr const char* kSilence = "HONK! Silence speaks volumes... HONK!";
static constexpr const char* kHonk = "HONK! HONK HONK!";
static constexpr const char* kMad = "HONK! Why so mad? Have some bread crumbs.";
static constexpr const char* kHappy = "HONK! You seem happy! Me too! HONK!";
static constexpr const char* kFood = "HONK! FOOD?! Where?! HONK HONK!";
static constexpr const char* kName = "HONK! I'm Gerald, a goose! HONK!";
static constexpr const char* kGoose = "HONK! Yes, I'm a goose! The best goose! HONK!";
static constexpr const char* kBye = "HONK! Bye bye! Don't forget to feed the geese!";
static constexpr const char* kHello = "HONK! Hello to you too!";
static constexpr const char* kHelp =
    "HONK! I'm a goose. I walk, I honk, I steal things. What else do you need to know?";
static constexpr const char* kDance = "HONK! *goose does a little dance* HONK HONK!";
static constexpr const char* kSong = "HONK HONK HOOOOONK! *a beautiful goose song*";

struct FallbackCase {
    const char* message;
    const char* reply;
};

void PrintTo(const FallbackCase& c, std::ostream* os) { *os << '"' << c.message << '"'; }

class AIChatFallbackTest : public ::testing::TestWithParam<FallbackCase> {};

TEST_P(AIChatFallbackTest, KeywordChoosesTheReply) {
    EXPECT_EQ(KeywordReply(GetParam().message), GetParam().reply);
}

INSTANTIATE_TEST_SUITE_P(
    Keywords, AIChatFallbackTest,
    ::testing::Values(
        FallbackCase{"honk honk goose", kHonk},
        FallbackCase{"HONK HONK HONK", kHonk},
        FallbackCase{"I am so sad today", kMad},
        FallbackCase{"this makes me mad", kMad},
        FallbackCase{"I am very angry", kMad},
        FallbackCase{"I feel happy today", kHappy},
        FallbackCase{"I love this goose", kHappy},
        FallbackCase{"that is a great idea", kHappy},
        FallbackCase{"give me food please", kFood},
        FallbackCase{"want some bread", kFood},
        FallbackCase{"plant a seed", kFood},
        FallbackCase{"feed me", kFood},
        FallbackCase{"I want to eat", kFood},
        FallbackCase{"what is your name", kName},
        FallbackCase{"you are a goose", kGoose},
        FallbackCase{"bye now", kBye},
        FallbackCase{"goodbye see you later", kBye},
        FallbackCase{"hello there", kHello},
        FallbackCase{"hi there", kHello},
        FallbackCase{"hey what's up", kHello},
        FallbackCase{"help me understand", kHelp},
        FallbackCase{"what is this", kHelp},
        FallbackCase{"do a dance", kDance},
        FallbackCase{"spin around", kDance},
        FallbackCase{"sing for me", kSong},
        FallbackCase{"play that song", kSong}));

// The first match wins: honk, mood, food, name, goose, then the greetings.
INSTANTIATE_TEST_SUITE_P(
    Priority, AIChatFallbackTest,
    ::testing::Values(
        FallbackCase{"honk I am sad", kHonk},
        FallbackCase{"food name", kFood},
        FallbackCase{"hello happy goose dance", kHappy},
        FallbackCase{"what is a good name for a cat", kName},
        FallbackCase{"I have been thinking about this for a long time and I really want to know "
                     "what the goose thinks about bread and food in general", kFood}));

INSTANTIATE_TEST_SUITE_P(
    NoKeyword, AIChatFallbackTest,
    ::testing::Values(
        FallbackCase{"", kSilence},
        FallbackCase{"the sky is blue", kNoKeyword},
        FallbackCase{"12345", kNoKeyword},
        FallbackCase{"!!! ??? ...", kNoKeyword}));

TEST(AIChatFallback, AKeywordReplyIsNeverReplacedByAGeneralLine) {
    @autoreleasepool {
        EXPECT_STREQ(AIFallbackReply(@"you are a goose", kGooseName).UTF8String, kGoose);
    }
}

TEST(AIChatFallback, AMessageWithoutAKeywordStillGetsAGooseReply) {
    @autoreleasepool {
        NSString* reply = AIFallbackReply(@"the sky is blue", kGooseName);
        EXPECT_TRUE([reply containsString:@"HONK"]) << reply.UTF8String;
    }
}

#pragma mark - Chat client wiring (AIHTTPClient reads the production route)

// AIHTTPClient is declared inside ai_http_client.mm; ai_chat_window.mm reaches it
// through the same redeclaration of the methods it calls.
@interface AIHTTPClient : NSObject
- (NSString*)currentEndpoint;
- (NSString*)currentModel;
@end

class AIHTTPClientRouteTest : public ::testing::Test {
protected:
    void SetUp() override { saved_ = g_config.ai; }
    void TearDown() override { g_config.ai = saved_; }

    static std::string Endpoint() {
        @autoreleasepool { return std::string([[[AIHTTPClient alloc] init] currentEndpoint].UTF8String); }
    }
    static std::string Model() {
        @autoreleasepool { return std::string([[[AIHTTPClient alloc] init] currentModel].UTF8String); }
    }

private:
    Config::AIConfig saved_;
};

TEST_F(AIHTTPClientRouteTest, OsaurusProviderUsesOsaurusPortAndModel) {
    g_config.ai.providerType = Config::kProviderOsaurus;
    g_config.ai.osaurusPort = 8080;
    g_config.ai.ollamaPort = 12345;
    ConfigString_Set(g_config.ai.osaurusModel, "osaurus-model");
    ConfigString_Set(g_config.ai.ollamaModel, "ollama-model");
    EXPECT_EQ(Endpoint(), "http://localhost:8080/v1/chat/completions");
    EXPECT_EQ(Model(), "osaurus-model");
}

TEST_F(AIHTTPClientRouteTest, OllamaProviderUsesOllamaPortAndModel) {
    g_config.ai.providerType = Config::kProviderOllama;
    g_config.ai.osaurusPort = 8080;
    g_config.ai.ollamaPort = 12345;
    ConfigString_Set(g_config.ai.osaurusModel, "osaurus-model");
    ConfigString_Set(g_config.ai.ollamaModel, "ollama-model");
    EXPECT_EQ(Endpoint(), "http://localhost:12345/v1/chat/completions");
    EXPECT_EQ(Model(), "ollama-model");
}

TEST_F(AIHTTPClientRouteTest, CustomProviderUsesCustomEndpointAndModel) {
    g_config.ai.providerType = Config::kProviderCustom;
    ConfigString_Set(g_config.ai.customEndpoint, "https://api.example.com/v1/chat/completions");
    ConfigString_Set(g_config.ai.customModel, "custom-model");
    EXPECT_EQ(Endpoint(), "https://api.example.com/v1/chat/completions");
    EXPECT_EQ(Model(), "custom-model");
}

#pragma mark - Chat reply routing (the production chooser in ai_mcp_bridge.cpp)

struct ChatReplyCase {
    bool hasText;
    bool failed;
    bool mcpHandles;
    AIChatReply expected;
    bool expectMCPTried;
};

void PrintTo(const ChatReplyCase& c, std::ostream* os) {
    *os << "hasText=" << c.hasText << " failed=" << c.failed << " mcpHandles=" << c.mcpHandles;
}

class AIChatReplyTest : public ::testing::TestWithParam<ChatReplyCase> {};

TEST_P(AIChatReplyTest, RoutesReplyAndTriesMCPOnlyWhenTheLLMReplyIsUnusable) {
    const auto& p = GetParam();
    int mcpCalls = 0;
    const AIChatReply got = AI_ChooseChatReply({.hasText = p.hasText, .failed = p.failed}, [&] {
        ++mcpCalls;
        return p.mcpHandles;
    });
    EXPECT_EQ(got, p.expected);
    EXPECT_EQ(mcpCalls, p.expectMCPTried ? 1 : 0);
}

INSTANTIATE_TEST_SUITE_P(
    ChatReplies, AIChatReplyTest,
    ::testing::Values(
        // A usable LLM reply is shown and MCP is never consulted.
        ChatReplyCase{true, false, true, AIChatReply::LLMResponse, false},
        ChatReplyCase{true, false, false, AIChatReply::LLMResponse, false},
        // An MCP command answers when the LLM failed or said nothing.
        ChatReplyCase{true, true, true, AIChatReply::MCPResponse, true},
        ChatReplyCase{false, true, true, AIChatReply::MCPResponse, true},
        ChatReplyCase{false, false, true, AIChatReply::MCPResponse, true},
        // The LLM's error text is shown when MCP cannot handle the message.
        ChatReplyCase{true, true, false, AIChatReply::LLMError, true},
        // Nothing to show: the canned fallback.
        ChatReplyCase{false, true, false, AIChatReply::Fallback, true},
        ChatReplyCase{false, false, false, AIChatReply::Fallback, true}
    )
);
