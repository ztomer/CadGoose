#pragma once

// Where a chat request goes for the configured AI provider: the one mapping
// from Config::AIConfig::providerType (Config::ProviderType) to the chat and
// model-list endpoints, the model name and the port. Defined in
// src/common/behaviors/ai_provider_route.cpp; the chat client and the text meme
// generator both read it, and the tests call it rather than a copy of it.

#include <string>

#include "config.h"

struct AIProviderRoute {
    std::string chatEndpoint;
    std::string modelsEndpoint;
    std::string model;
    int port = 0;
};

AIProviderRoute ResolveAIProviderRoute(const Config::AIConfig& ai);
