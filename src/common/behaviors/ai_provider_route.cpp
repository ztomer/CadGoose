// ai_provider_route.cpp -- the AI provider routing table (ai_provider_route.h).
// Plain C++, not in ai_http_client.mm, so the ThreadSanitizer suite can run the
// AI clients' config read against a concurrent registry write (CG.STRBARE).
#include "ai_provider_route.h"


static std::string Localhost(int port, const char* path) {
    return "http://localhost:" + std::to_string(port) + path;
}

// The callers run on background threads while a `set` or the config window
// rewrites the model and endpoint strings, so they are copied under the
// registry string lock, all in one hold (a route never pairs one write's
// endpoint with another's model).
AIProviderRoute ResolveAIProviderRoute(const Config::AIConfig& ai) {
    const ConfigStringLock held;
    switch (ai.providerType) {
        case Config::kProviderFoundation:
            return {"local://coreml/foundation", Config::kDefaultModelsEndpoint, "foundation", 0};
        case Config::kProviderOsaurus:
            return {Localhost(ai.osaurusPort, "/v1/chat/completions"),
                    Localhost(ai.osaurusPort, "/v1/models"), ConfigString_Load(held, ai.osaurusModel), ai.osaurusPort};
        case Config::kProviderOllama:
            return {Localhost(ai.ollamaPort, "/v1/chat/completions"),
                    Localhost(ai.ollamaPort, "/api/tags"), ConfigString_Load(held, ai.ollamaModel), ai.ollamaPort};
        case Config::kProviderCustom: {
            const std::string endpoint = ConfigString_Load(held, ai.customEndpoint);
            return {endpoint, endpoint, ConfigString_Load(held, ai.customModel), 0};
        }
        default:
            return {Config::kDefaultChatEndpoint, Config::kDefaultModelsEndpoint, "foundation", 0};
    }
}
