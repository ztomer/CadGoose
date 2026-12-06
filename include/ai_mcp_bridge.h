#pragma once

#include <functional>
#include <string>
#include <vector>

// Try to handle a chat message as an MCP command (e.g. "enable ball",
// "honk", "spawn goose"). Returns true and fills response if handled,
// false if the message is not a recognized command pattern.
bool AI_TryMCPCommand(const std::string& message, std::string& response);

// Normalize and tokenize a message: lowercase, split on whitespace,
// strip leading/trailing punctuation from each token.
std::vector<std::string> AI_TokenizeMessage(const std::string& message);

// Check if a set of normalized tokens matches a specific command pattern.
bool AI_MatchTokens(const std::vector<std::string>& tokens,
                    const std::vector<std::string>& pattern);

// What the chat window shows for one LLM round trip. A usable reply (text and
// no error) is shown as is; otherwise the message is tried as an MCP command;
// failing that, the LLM's error text if there is any, else the canned fallback.
enum class AIChatReply { LLMResponse, MCPResponse, LLMError, Fallback };

struct AIChatOutcome {
    bool hasText = false;  // the LLM returned non-empty text
    bool failed = false;   // the request ended with an error
};

// tryMCP runs only when the LLM reply is unusable, and at most once.
AIChatReply AI_ChooseChatReply(AIChatOutcome outcome, const std::function<bool()>& tryMCP);
