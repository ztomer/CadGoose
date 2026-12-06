// ai_http_client.mm
#include "config.h"
#include "mcp_server.h"

#ifdef __APPLE__
#import <Cocoa/Cocoa.h>
#import "ai_model_profiles.h"
#import "ai_prompt_builder.h"
#import "ai_think_block_stripper.h"
#import "ai_local_llm_adapter.h"
#include "ai_provider_route.h"

static constexpr int kAIChatHttpTimeout = 30;

static std::string Localhost(int port, const char* path) {
    return "http://localhost:" + std::to_string(port) + path;
}

AIProviderRoute ResolveAIProviderRoute(const Config::AIConfig& ai) {
    switch (ai.providerType) {
        case Config::kProviderFoundation:
            return {"local://coreml/foundation", Config::kDefaultModelsEndpoint, "foundation", 0};
        case Config::kProviderOsaurus:
            return {Localhost(ai.osaurusPort, "/v1/chat/completions"),
                    Localhost(ai.osaurusPort, "/v1/models"), ai.osaurusModel, ai.osaurusPort};
        case Config::kProviderOllama:
            return {Localhost(ai.ollamaPort, "/v1/chat/completions"),
                    Localhost(ai.ollamaPort, "/api/tags"), ai.ollamaModel, ai.ollamaPort};
        case Config::kProviderCustom:
            return {ai.customEndpoint, ai.customEndpoint, ai.customModel, 0};
        default:
            return {Config::kDefaultChatEndpoint, Config::kDefaultModelsEndpoint, "foundation", 0};
    }
}

static NSString* ToNS(const std::string& s) {
    return [NSString stringWithUTF8String:s.c_str()];
}

static NSString* GetModelsEndpoint() {
    return ToNS(ResolveAIProviderRoute(g_config.ai).modelsEndpoint);
}

@interface AIHTTPClient : NSObject
@property (nonatomic, strong) NSMutableArray* history;
@property (nonatomic) BOOL connected;
- (instancetype)init;
- (NSString*)currentEndpoint;
- (NSString*)currentModel;
- (const struct BuiltinProfile*)currentProfile;
- (void)sendMessage:(NSString*)message completion:(void(^)(NSString* response, NSError* error))completion;
- (void)completeChatLoopWithCompletion:(void(^)(NSString* response, NSError* error))completion;
- (void)completeChatWithTurn:(int)turn completion:(void(^)(NSString* response, NSError* error))completion onDone:(void(^)(BOOL needsAnotherTurn))onDone;
- (void)checkConnectionWithCompletion:(void(^)(BOOL connected, NSString* message))completion;
- (void)refreshConnection;
@end

@implementation AIHTTPClient

- (instancetype)init {
    self = [super init];
    if (self) {
        _history = [NSMutableArray array];
    }
    return self;
}

- (NSString*)currentEndpoint {
    return ToNS(ResolveAIProviderRoute(g_config.ai).chatEndpoint);
}

- (NSString*)currentModel {
    return ToNS(ResolveAIProviderRoute(g_config.ai).model);
}

- (const BuiltinProfile*)currentProfile {
    return MatchProfile([self currentModel].UTF8String);
}

- (void)addToHistory:(NSDictionary*)entry {
    [self.history addObject:entry];
    int maxHistory = g_config.ai.chatMaxHistory;
    if (maxHistory < 1) maxHistory = 1;
    while ((int)self.history.count > maxHistory) {
        [self.history removeObjectAtIndex:0];
    }
}

- (void)sendMessage:(NSString*)message completion:(void(^)(NSString*, NSError*))completion {
    [self addToHistory:@{@"role": @"user", @"content": message}];
    [self completeChatLoopWithCompletion:completion];
}

// Iterative chat loop — replaces recursive completeChatWithTurn to eliminate
// stack overflow risk from tool call chains. Uses dispatch_async to yield
// between turns, keeping the call stack flat.
- (void)completeChatLoopWithCompletion:(void(^)(NSString*, NSError*))completion {
    __weak AIHTTPClient* weakSelf = self;
    void (^nextTurn)(int) = ^(int turn) {
        AIHTTPClient* strongSelf = weakSelf;
        if (!strongSelf) return;
        [strongSelf completeChatWithTurn:turn completion:completion onDone:^(BOOL needsAnotherTurn) {
            if (needsAnotherTurn) {
                dispatch_async(dispatch_get_main_queue(), ^{
                    nextTurn(turn + 1);
                });
            }
        }];
    };
    nextTurn(0);
}

- (void)completeChatWithTurn:(int)turn completion:(void(^)(NSString*, NSError*))completion onDone:(void(^)(BOOL needsAnotherTurn))onDone {
    if (g_config.ai.providerType == Config::kProviderFoundation) {
        completeWithLocalLLM(self.history, g_config.ai.evilLevel, ^(NSString* resp, NSError* err) {
            if (resp && !err) [self addToHistory:@{@"role": @"assistant", @"content": resp}];
            if (completion) completion(resp, err);
            if (onDone) onDone(NO);
        }, ^(BOOL conn) {
            self.connected = conn;
        });
        return;
    }

    if (turn > 5) {
        self.connected = NO;
        if (completion) completion(@"HONK! The goose got tangled in too many tools.", nil);
        if (onDone) onDone(NO);
        return;
    }

    const AIProviderRoute route = ResolveAIProviderRoute(g_config.ai);
    NSString* endpoint = ToNS(route.chatEndpoint);
    NSString* model = ToNS(route.model);
    const BuiltinProfile* profile = [self currentProfile];
    NSURL* url = [NSURL URLWithString:endpoint];
    if (!url) {
        if (completion) completion(@"HONK! Can't reach the brain.", nil);
        if (onDone) onDone(NO);
        return;
    }

    NSMutableURLRequest* request = [NSMutableURLRequest requestWithURL:url];
    [request setHTTPMethod:@"POST"];
    [request setValue:@"application/json" forHTTPHeaderField:@"Content-Type"];
    request.timeoutInterval = profile->timeoutSecs;

    NSString* sysPrompt = systemPromptForEvilLevel(g_config.ai.evilLevel);
    if (profile->prependJsonTrigger) {
        sysPrompt = [NSString stringWithFormat:@"Output JSON now.\n\n%@", sysPrompt];
    }
    NSArray* messagesWithSystem = [@[@{@"role": @"system", @"content": sysPrompt}] arrayByAddingObjectsFromArray:self.history];

    NSMutableDictionary* body = [NSMutableDictionary dictionaryWithDictionary:@{
        @"model": model,
        @"messages": messagesWithSystem,
        @"max_tokens": @(profile->maxTokens),
        @"temperature": @(profile->temperature)
    }];

    if (turn == 0 && g_config.ai.enableMCP) {
        std::string toolsJson = MCP_GetOpenAITools();
        NSString* toolsStr = [NSString stringWithUTF8String:toolsJson.c_str()];
        NSData* toolsData = [toolsStr dataUsingEncoding:NSUTF8StringEncoding];
        NSError* toolsParseErr;
        NSArray* tools = [NSJSONSerialization JSONObjectWithData:toolsData options:0 error:&toolsParseErr];
        if (tools) {
            body[@"tools"] = tools;
            body[@"tool_choice"] = @"auto";
        }
    }

    NSError* jsonError;
    NSData* jsonData = [NSJSONSerialization dataWithJSONObject:body options:0 error:&jsonError];
    if (jsonError) {
        if (completion) completion(@"HONK! Brain scrambled.", jsonError);
        if (onDone) onDone(NO);
        return;
    }
    [request setHTTPBody:jsonData];

    fprintf(stderr, "[AI] POST %s model=%s temp=%.1f max_tokens=%d turn=%d%s\n",
            route.chatEndpoint.c_str(), route.model.c_str(), profile->temperature, profile->maxTokens, turn,
            (turn == 0 && g_config.ai.enableMCP) ? " tools=on" : "");

    NSURLSession* session = [NSURLSession sharedSession];

    // Retry transient failures: a timeout, or a 5xx from a reachable server
    // (e.g. a local model server like Osaurus returning 500 while it's busy or
    // still loading the model). Without this, a single busy-server blip is
    // reported as a hard failure. Uses the safe self-referential block pattern
    // (__block var nil'd out once we stop retrying) to avoid a retain cycle.
    __block int retriesLeft = 2;            // up to 3 attempts total
    const double kRetryDelaySecs = 1.5;
    __block void (^attempt)(void) = nil;
    attempt = ^{
    NSURLSessionDataTask* task = [session dataTaskWithRequest:request completionHandler:^(NSData* data, NSURLResponse* response, NSError* error) {
        NSHTTPURLResponse* httpResp = (NSHTTPURLResponse*)response;
        BOOL timedOut = (error && error.code == NSURLErrorTimedOut);
        BOOL serverBusy = (!error && httpResp && httpResp.statusCode >= 500);
        if ((timedOut || serverBusy) && retriesLeft > 0) {
            retriesLeft--;
            fprintf(stderr, "[AI] transient failure (%s, status=%ld), retrying in %.1fs (%d left)\n",
                    timedOut ? "timeout" : "5xx", (long)(httpResp ? httpResp.statusCode : 0), kRetryDelaySecs, retriesLeft);
            // `attempt` must stay strongly held here so the block survives until
            // this dispatch_after fires (a __weak ref would be freed when the
            // current dataTask completes). The cycle is broken by `attempt = nil`
            // on the terminal path below, so the retain-cycle warning is a false
            // positive for this intentional retained-then-released pattern.
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Warc-retain-cycles"
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(kRetryDelaySecs * NSEC_PER_SEC)),
                           dispatch_get_main_queue(), ^{ if (attempt) attempt(); });
#pragma clang diagnostic pop
            return;
        }
        attempt = nil;  // no more retries — break the retain cycle

        if (error) {
            // A timeout means the server was reachable but slow (likely busy);
            // any other transport error means it's genuinely unreachable.
            if (!timedOut) self.connected = NO;
            NSString* m = timedOut
                ? @"HONK! The brain is taking too long — server busy? Try again."
                : @"HONK! The brain is sleeping. Check if your AI server is running.";
            if (completion) completion(m, error);
            if (onDone) onDone(NO);
            return;
        }

        if (httpResp.statusCode != 200) {
            NSError* httpError = [NSError errorWithDomain:@"HTTP" code:httpResp.statusCode userInfo:@{NSLocalizedDescriptionKey: @"Non-200 response from AI server"}];
            // We reached the server (it answered with an HTTP status), so it's
            // connected. A 5xx is a busy/loading/server error; a 4xx is a
            // request problem (bad model name, etc.).
            self.connected = YES;
            NSString* m = (httpResp.statusCode >= 500)
                ? @"HONK! The server is busy or still loading the model. Try again in a moment."
                : @"HONK! The goose can't reach its brain. Check the model name / provider in settings.";
            if (completion) completion(m, httpError);
            if (onDone) onDone(NO);
            return;
        }

        NSError* parseError;
        NSDictionary* json = [NSJSONSerialization JSONObjectWithData:data options:0 error:&parseError];
        if (parseError) {
            self.connected = NO;
            if (completion) completion(@"HONK! The goose speaks nonsense. Try a different model.", parseError);
            if (onDone) onDone(NO);
            return;
        }

        NSArray* choices = json[@"choices"];
        if (!choices || choices.count == 0) {
            self.connected = NO;
            if (completion) completion(@"HONK! No answer from brain.", nil);
            if (onDone) onDone(NO);
            return;
        }

        NSDictionary* msg = choices[0][@"message"];
        NSArray* toolCalls = msg[@"tool_calls"];
        
        if (toolCalls && toolCalls.count > 0) {
            NSMutableDictionary* assistantMsg = [NSMutableDictionary dictionaryWithDictionary:msg];
            assistantMsg[@"role"] = @"assistant";
            [self addToHistory:assistantMsg];

            for (NSDictionary* tc in toolCalls) {
                NSString* toolId = tc[@"id"];
                NSString* funcName = tc[@"function"][@"name"];
                NSString* funcArgs = tc[@"function"][@"arguments"];

                if (!funcName || !funcArgs) continue;

                std::string result = MCP_CallTool(std::string([funcName UTF8String]),
                                                  std::string([funcArgs UTF8String]));

                NSString* resultStr = [NSString stringWithUTF8String:result.c_str()];
                NSString* toolResult = resultStr;
                NSData* resultData = [resultStr dataUsingEncoding:NSUTF8StringEncoding];
                NSError* resultParseErr;
                NSDictionary* resultJson = [NSJSONSerialization JSONObjectWithData:resultData options:0 error:&resultParseErr];
                if (resultJson && resultJson[@"content"]) {
                    NSArray* content = resultJson[@"content"];
                    if (content && content.count > 0 && content[0][@"text"]) {
                        toolResult = content[0][@"text"];
                    }
                }

                [self addToHistory:@{
                    @"role": @"tool",
                    @"tool_call_id": toolId ?: @"",
                    @"content": toolResult
                }];
            }

            self.connected = YES;
            if (onDone) onDone(YES);
            return;
        }

        NSString* content = msg[@"content"];
        if (content && content.length > 0) {
            content = stripThinkBlocks(content);
            self.connected = YES;
            [self addToHistory:@{@"role": @"assistant", @"content": content}];
            if (completion) completion(content, nil);
            if (onDone) onDone(NO);
            return;
        }

        if (profile->hasReasoningContent) {
            NSString* reasoning = msg[@"reasoning_content"];
            if (reasoning && reasoning.length > 0) {
                self.connected = YES;
                [self addToHistory:@{@"role": @"assistant", @"content": reasoning}];
                if (completion) completion(reasoning, nil);
                if (onDone) onDone(NO);
                return;
            }
        }

        self.connected = NO;
        if (completion) completion(@"HONK! No answer from brain.", nil);
        if (onDone) onDone(NO);
    }];
    [task resume];
    };  // end attempt block
    attempt();
}

- (void)checkConnectionWithCompletion:(void(^)(BOOL connected, NSString* message))completion {
    if (g_config.ai.providerType == Config::kProviderFoundation) {
        // checkLocalLLMConnection only invokes the completion; it doesn't touch
        // self.connected. Set it here so the chat status dot reflects the local
        // (Foundation/CoreML) backend state instead of staying stuck red.
        __weak AIHTTPClient* weakSelf = self;
        checkLocalLLMConnection(^(BOOL connected, NSString* message) {
            AIHTTPClient* strongSelf = weakSelf;
            if (strongSelf) strongSelf.connected = connected;
            if (completion) completion(connected, message);
        });
        return;
    }

    NSString* endpoint = GetModelsEndpoint();
    NSURL* url = [NSURL URLWithString:endpoint];
    if (!url) {
        if (completion) completion(NO, @"Invalid endpoint URL");
        return;
    }

    NSMutableURLRequest* request = [NSMutableURLRequest requestWithURL:url];
    request.timeoutInterval = kAIChatHttpTimeout;

    NSURLSession* session = [NSURLSession sharedSession];
    NSURLSessionDataTask* task = [session dataTaskWithRequest:request completionHandler:^(NSData* data, NSURLResponse* response, NSError* error) {
        if (error) {
            self.connected = NO;
            if (completion) completion(NO, [NSString stringWithFormat:@"Can't connect: %s", error.localizedDescription.UTF8String]);
            return;
        }
        NSHTTPURLResponse* httpResp = (NSHTTPURLResponse*)response;
        if (httpResp.statusCode == 200 || httpResp.statusCode == 405) {
            self.connected = YES;
            if (completion) completion(YES, @"Connected");
        } else {
            self.connected = NO;
            if (completion) completion(NO, [NSString stringWithFormat:@"HTTP %ld", (long)httpResp.statusCode]);
        }
    }];
    [task resume];
}

- (void)refreshConnection {
    self.connected = NO;
    [self checkConnectionWithCompletion:^(BOOL connected, NSString* message) {}];
}

@end
#endif
