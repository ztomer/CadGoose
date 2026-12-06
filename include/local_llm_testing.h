#pragma once

// Test seam for the LocalLLM state machine (CG.TAUDLOCALLLM).
//
// LocalLLM reaches four things outside itself: the FoundationModels probe and
// generator (macOS system LLM), a background executor (GCD), and the model
// locator that scans the disk. Tests replace them so the state machine runs the
// same on every machine (system LLM present or not, a CoreML model on disk or
// not) and every transition is driven by the test, never by the wall clock.
//
// Production never calls these; the defaults are the real backends.

#include <functional>
#include <memory>
#include <string>
#include <vector>

#include "foundation_llm.h"

struct LocalLLMSeams {
    // FoundationLLM_IsAvailable() != 0 by default.
    std::function<bool()> foundationAvailable;
    // FoundationLLM_Generate by default.
    std::function<void(const char* prompt, float temperature,
                       FoundationLLM_Callback callback, void* context)> foundationGenerate;
    // dispatch_async on the global queue of `priority` by default. A test
    // executor may run the job inline or hold it until the test runs it.
    std::function<void(long priority, std::function<void()> job)> runInBackground;
    // The disk scan for a CoreML model (config path, search paths); "" = none.
    std::function<std::string(const std::string& modelPath,
                              const std::vector<std::string>& searchPaths)> findModel;
    // Called under the state lock when a caller starts waiting for a Loading
    // state to resolve. It may only signal another thread (never run a job,
    // never call into LocalLLM): the lock is held.
    std::function<void()> onLoadWait;
};

// Replaces the seams; an empty member keeps its default.
void LocalLLM_SetSeamsForTest(const LocalLLMSeams& seams);
// Restores every default.
void LocalLLM_ResetSeamsForTest();

// Internal (local_llm_*.mm): the seams in force, defaults filled in. A
// snapshot: callers hold it across a call so a reset never pulls a function
// out from under them.
std::shared_ptr<const LocalLLMSeams> LocalLLM_Seams();
