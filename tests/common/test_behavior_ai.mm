// ===========================
// test_behavior_ai.mm
// Unit tests for AI behavior Foundation fallback
// ===========================
#include <sstream>
#include "gtest/gtest.h"
#include <string>
#include <vector>
#include <set>
#include <algorithm>
#include <cstring>

#import <Cocoa/Cocoa.h>

#include "ai_mcp_bridge.h"
#include "config.h"

#pragma mark - Keyword Extraction (C++ replica of Foundation fallback logic)

struct KeywordMatcher {
    std::set<std::string> keywords;

    void extract(const std::string& message) {
        keywords.clear();
        if (message.empty()) return;

        @autoreleasepool {
            NSString* msg = [NSString stringWithUTF8String:message.c_str()];
            NSLinguisticTagger* tagger = [[NSLinguisticTagger alloc] initWithTagSchemes:@[NSLinguisticTagSchemeLexicalClass] options:0];
            [tagger setString:msg];

            [tagger enumerateTagsInRange:NSMakeRange(0, msg.length)
                                  scheme:NSLinguisticTagSchemeLexicalClass
                                 options:NSLinguisticTaggerOmitWhitespace | NSLinguisticTaggerOmitPunctuation | NSLinguisticTaggerOmitOther
                              usingBlock:^(NSString* _Nullable tag, NSRange tokenRange, NSRange sentenceRange, BOOL* _Nonnull stop) {
                NSString* word = [[msg substringWithRange:tokenRange] lowercaseString];
                if ([tag isEqualToString:NSLinguisticTagNoun] || [tag isEqualToString:NSLinguisticTagVerb] || [tag isEqualToString:NSLinguisticTagAdjective] || [tag isEqualToString:NSLinguisticTagAdverb] || [tag isEqualToString:NSLinguisticTagPronoun] || [tag isEqualToString:NSLinguisticTagInterjection] || [tag isEqualToString:@"OtherWord"]) {
                    keywords.insert(std::string([word UTF8String]));
                }
            }];
        }
    }

    bool contains(const std::string& word) const {
        return keywords.find(word) != keywords.end();
    }

    bool intersects(const std::vector<std::string>& words) const {
        for (const auto& w : words) {
            if (keywords.find(w) != keywords.end()) return true;
        }
        return false;
    }
};

static std::string select_response(const KeywordMatcher& km) {
    if (km.contains("honk")) return "honk_response";
    if (km.contains("sad") || km.contains("mad") || km.contains("angry")) return "sad_response";
    if (km.contains("happy") || km.contains("love") || km.contains("great")) return "happy_response";
    if (km.intersects({"food", "bread", "seed", "feed", "eat"})) return "food_response";
    if (km.contains("name")) return "name_response";
    if (km.contains("goose")) return "goose_response";
    if (km.contains("bye") || km.contains("goodbye")) return "bye_response";
    if (km.contains("hello") || km.contains("hi") || km.contains("hey")) return "hello_response";
    if (km.contains("help") || km.contains("what")) return "help_response";
    if (km.contains("dance") || km.contains("spin")) return "dance_response";
    if (km.contains("sing") || km.contains("song")) return "song_response";
    return "default_response";
}

#pragma mark - Tests

TEST(AIChatFallback, HonkKeyword) {
    KeywordMatcher km;
    km.extract("honk honk goose");
    EXPECT_TRUE(km.contains("honk"));
    EXPECT_EQ(select_response(km), "honk_response");
}

TEST(AIChatFallback, SadKeyword) {
    KeywordMatcher km;
    km.extract("I am so sad today");
    EXPECT_TRUE(km.contains("sad"));
    EXPECT_EQ(select_response(km), "sad_response");
}

TEST(AIChatFallback, MadKeyword) {
    KeywordMatcher km;
    km.extract("this makes me mad");
    EXPECT_TRUE(km.contains("mad"));
    EXPECT_EQ(select_response(km), "sad_response");
}

TEST(AIChatFallback, AngryKeyword) {
    KeywordMatcher km;
    km.extract("I am very angry");
    EXPECT_TRUE(km.contains("angry"));
    EXPECT_EQ(select_response(km), "sad_response");
}

TEST(AIChatFallback, HappyKeyword) {
    KeywordMatcher km;
    km.extract("I feel happy today");
    EXPECT_TRUE(km.contains("happy"));
    EXPECT_EQ(select_response(km), "happy_response");
}

TEST(AIChatFallback, LoveKeyword) {
    KeywordMatcher km;
    km.extract("I love this goose");
    EXPECT_TRUE(km.contains("love"));
    EXPECT_EQ(select_response(km), "happy_response");
}

TEST(AIChatFallback, FoodKeyword) {
    KeywordMatcher km;
    km.extract("give me food please");
    EXPECT_TRUE(km.contains("food"));
    EXPECT_TRUE(km.intersects({"food", "bread", "seed", "feed", "eat"}));
    EXPECT_EQ(select_response(km), "food_response");
}

TEST(AIChatFallback, BreadKeyword) {
    KeywordMatcher km;
    km.extract("want some bread");
    EXPECT_TRUE(km.intersects({"food", "bread"}));
    EXPECT_EQ(select_response(km), "food_response");
}

TEST(AIChatFallback, EatKeyword) {
    KeywordMatcher km;
    km.extract("I want to eat");
    EXPECT_TRUE(km.contains("eat"));
    EXPECT_EQ(select_response(km), "food_response");
}

TEST(AIChatFallback, NameKeyword) {
    KeywordMatcher km;
    km.extract("what is your name");
    EXPECT_TRUE(km.contains("name"));
    EXPECT_EQ(select_response(km), "name_response");
}

TEST(AIChatFallback, GooseKeyword) {
    KeywordMatcher km;
    km.extract("you are a goose");
    EXPECT_TRUE(km.contains("goose"));
    EXPECT_EQ(select_response(km), "goose_response");
}

TEST(AIChatFallback, ByeKeyword) {
    KeywordMatcher km;
    km.extract("bye now");
    EXPECT_TRUE(km.contains("bye"));
    EXPECT_EQ(select_response(km), "bye_response");
}

TEST(AIChatFallback, GoodbyeKeyword) {
    KeywordMatcher km;
    km.extract("goodbye see you later");
    EXPECT_TRUE(km.contains("goodbye"));
    EXPECT_EQ(select_response(km), "bye_response");
}

TEST(AIChatFallback, HelloKeyword) {
    KeywordMatcher km;
    km.extract("hello there");
    EXPECT_TRUE(km.contains("hello"));
    EXPECT_EQ(select_response(km), "hello_response");
}

TEST(AIChatFallback, HiKeyword) {
    KeywordMatcher km;
    km.extract("hi there");
    EXPECT_TRUE(km.contains("hi"));
    EXPECT_EQ(select_response(km), "hello_response");
}

TEST(AIChatFallback, HeyKeyword) {
    KeywordMatcher km;
    km.extract("hey what's up");
    EXPECT_TRUE(km.contains("hey"));
    EXPECT_EQ(select_response(km), "hello_response");
}

TEST(AIChatFallback, HelpKeyword) {
    KeywordMatcher km;
    km.extract("help me understand");
    EXPECT_TRUE(km.contains("help"));
    EXPECT_EQ(select_response(km), "help_response");
}

TEST(AIChatFallback, WhatKeyword) {
    KeywordMatcher km;
    km.extract("what is this");
    EXPECT_TRUE(km.contains("what"));
    EXPECT_EQ(select_response(km), "help_response");
}

TEST(AIChatFallback, DanceKeyword) {
    KeywordMatcher km;
    km.extract("do a dance");
    EXPECT_TRUE(km.contains("dance"));
    EXPECT_EQ(select_response(km), "dance_response");
}

TEST(AIChatFallback, SpinKeyword) {
    KeywordMatcher km;
    km.extract("spin around");
    EXPECT_TRUE(km.contains("spin"));
    EXPECT_EQ(select_response(km), "dance_response");
}

TEST(AIChatFallback, SingKeyword) {
    KeywordMatcher km;
    km.extract("sing me a song");
    EXPECT_TRUE(km.contains("sing"));
    EXPECT_EQ(select_response(km), "song_response");
}

TEST(AIChatFallback, SongKeyword) {
    KeywordMatcher km;
    km.extract("sing a song for me");
    EXPECT_TRUE(km.contains("song"));
    EXPECT_EQ(select_response(km), "song_response");
}

TEST(AIChatFallback, DefaultResponse) {
    KeywordMatcher km;
    km.extract("the sky is blue");
    EXPECT_FALSE(km.contains("honk"));
    EXPECT_FALSE(km.contains("sad"));
    EXPECT_EQ(select_response(km), "default_response");
}

TEST(AIChatFallback, HonkTakesPriority) {
    KeywordMatcher km;
    km.extract("honk I am sad");
    EXPECT_TRUE(km.contains("honk"));
    EXPECT_TRUE(km.contains("sad"));
    EXPECT_EQ(select_response(km), "honk_response") << "honk should match before sad";
}

TEST(AIChatFallback, FoodTakesPriorityOverName) {
    KeywordMatcher km;
    km.extract("food name");
    EXPECT_TRUE(km.contains("food"));
    EXPECT_EQ(select_response(km), "food_response") << "food should match before name";
}

TEST(AIChatFallback, EmptyMessage) {
    KeywordMatcher km;
    km.extract("");
    EXPECT_TRUE(km.keywords.empty());
    EXPECT_EQ(select_response(km), "default_response");
}

TEST(AIChatFallback, CaseInsensitive) {
    KeywordMatcher km;
    km.extract("HONK HONK HONK");
    EXPECT_TRUE(km.contains("honk")) << "Should be case insensitive";
    EXPECT_EQ(select_response(km), "honk_response");
}

TEST(AIChatFallback, MultipleKeywords) {
    KeywordMatcher km;
    km.extract("hello happy goose dance");
    EXPECT_TRUE(km.contains("hello"));
    EXPECT_TRUE(km.contains("happy"));
    EXPECT_TRUE(km.contains("goose"));
    EXPECT_TRUE(km.contains("dance"));
    EXPECT_EQ(select_response(km), "happy_response") << "happy takes priority by position in if-chain";
}

TEST(AIChatFallback, NumericInput) {
    KeywordMatcher km;
    km.extract("12345");
    EXPECT_EQ(select_response(km), "default_response");
}

TEST(AIChatFallback, PunctuationInput) {
    KeywordMatcher km;
    km.extract("!!! ??? ...");
    EXPECT_TRUE(km.keywords.empty());
    EXPECT_EQ(select_response(km), "default_response");
}

TEST(AIChatFallback, LongInput) {
    KeywordMatcher km;
    km.extract("I have been thinking about this for a long time and I really want to know what the goose thinks about bread and food in general");
    EXPECT_TRUE(km.intersects({"food", "bread"}));
    EXPECT_EQ(select_response(km), "food_response");
}

TEST(AIChatFallback, IntersectsHelper) {
    KeywordMatcher km;
    km.extract("feed me");
    std::vector<std::string> foodWords = {"food", "bread", "seed", "feed", "eat"};
    EXPECT_TRUE(km.intersects(foodWords));
}

TEST(AIChatFallback, NoFalsePositive) {
    KeywordMatcher km;
    km.extract("what is a good name for a cat");
    EXPECT_TRUE(km.contains("name"));
    EXPECT_TRUE(km.contains("cat"));
    EXPECT_FALSE(km.contains("food"));
    EXPECT_FALSE(km.contains("goose"));
    EXPECT_EQ(select_response(km), "name_response");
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

#pragma mark - Think Block Stripping

static std::string stripThinkBlocks(const std::string& content) {
    std::string result = content;
    size_t start, end;
    while ((start = result.find("<think>")) != std::string::npos) {
        end = result.find("</think>", start);
        if (end == std::string::npos) break;
        result.erase(start, end + 8 - start);
    }
    size_t pos = result.find_first_not_of(" \t\n\r");
    if (pos != std::string::npos) {
        result = result.substr(pos);
        pos = result.find_last_not_of(" \t\n\r");
        if (pos != std::string::npos) result = result.substr(0, pos + 1);
    }
    if (result.empty()) return content;
    return result;
}

TEST(AIThinkBlock, StripsSimpleThinkBlock) {
    EXPECT_EQ(stripThinkBlocks("<think>reasoning</think>actual"), "actual");
}

TEST(AIThinkBlock, StripsThinkBlockWithNewlines) {
    EXPECT_EQ(stripThinkBlocks("<think>\nreasoning\n</think>\ncontent"), "content");
}

TEST(AIThinkBlock, NoThinkBlock) {
    EXPECT_EQ(stripThinkBlocks("hello world"), "hello world");
}

TEST(AIThinkBlock, ThinkBlockOnlyReturnsOriginal) {
    std::string input = "<think>reasoning</think>";
    EXPECT_EQ(stripThinkBlocks(input), input);
}

TEST(AIThinkBlock, MultipleThinkBlocks) {
    EXPECT_EQ(stripThinkBlocks("<think>first</think>middle<think>second</think>end"), "middleend");
}

TEST(AIThinkBlock, LeadingWhitespacePreserved) {
    EXPECT_EQ(stripThinkBlocks("  <think>reasoning</think>content"), "content");
}

TEST(AIThinkBlock, TrailingNewlinesBeforeContent) {
    EXPECT_EQ(stripThinkBlocks("<think>reasoning</think>\n\ncontent"), "content");
}

TEST(AIThinkBlock, UnclosedThinkBlock) {
    EXPECT_EQ(stripThinkBlocks("<think>unclosed"), "<think>unclosed");
}

TEST(AIThinkBlock, EmptyContent) {
    EXPECT_EQ(stripThinkBlocks(""), "");
}

TEST(AIThinkBlock, NoContentAfterStripping) {
    std::string input = "<think>only</think>";
    EXPECT_EQ(stripThinkBlocks(input), input);
}
