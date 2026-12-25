#ifndef BEHAVIOR_REGISTRY_H
#define BEHAVIOR_REGISTRY_H

#include <vector>
#include <functional>
#include "behavior_state.h"
#include "renderer_interface.h"

struct Behavior {
    const char* id;
    const char* name;
    const char* description;

    bool* enabledPtr;
    bool* configPtr = nullptr; // optional config bool to sync with enabledPtr (socket toggle)

    using InitFunc = std::function<void(BehaviorContext&)>;
    using TickFunc = std::function<void(Goose*, BehaviorContext&, double dt, double time)>;
    using RenderFunc = std::function<void(Goose*, BehaviorContext&, IRenderer* renderer)>;
    using CleanupFunc = std::function<void(BehaviorContext&)>;

    InitFunc init;
    TickFunc tick;
    RenderFunc render;
    CleanupFunc cleanup;

    // Its things belong to the desktop, not to a goose: cleanup runs once when
    // the behavior is switched off, and never because one goose goes.
    bool world = false;

    bool renderOnGround = false;
    const char** conflicts = nullptr;
    int priority = 0;

    struct Config {
        bool requiresAccessibility = false;
        bool requiresNetwork = false;
        bool isStarter = false;
    } config;
};

class BehaviorRegistry {
public:
    static BehaviorRegistry& Instance() {
        static BehaviorRegistry inst;
        return inst;
    }

    void Register(Behavior& behavior);

    void InitAll(Goose* goose);
    void TickAll(Goose* goose, double dt, double time);
    void RenderAll(Goose* goose, IRenderer* renderer);
    void RenderPass(Goose* goose, IRenderer* renderer, bool groundPass);
    void CleanupAll(Goose* goose);

    Behavior* Get(const char* id);
    const std::vector<Behavior*>& GetAll() const { return behaviors; }
    size_t GetBehaviorCount() const { return behaviors.size(); }

#ifdef CG_TEST_SEAMS
    // Test seams (include/test_seams.h): compiled into CadGooseTests only.
    void Clear();
    // Snapshot the app's own behaviors, once, before any test registers one.
    void SaveOriginal();
    // Back to that snapshot. There is deliberately no "restore everything
    // ever registered": a test behavior's callbacks capture the test's stack,
    // and putting one back made the next RenderAll call into a dead frame
    // (the GooseRender SIGSEGV/SIGBUS shuffle seeds, ROADMAP G0.13).
    void RestoreOriginal();
#endif

private:
    std::vector<Behavior*> behaviors;
#ifdef CG_TEST_SEAMS
    std::vector<Behavior*> _originalBehaviors; // snapshot of app behaviors at startup
#endif
};

#define REGISTER_BEHAVIOR(b) \
    static void _register_##b##_helper() { \
        BehaviorRegistry::Instance().Register(b); \
    } \
    static struct _register_##b##_ctor { \
        _register_##b##_ctor() { _register_##b##_helper(); } \
    } _register_##b##_instance;

// Centralized behavior constructor — enabledPtr and configPtr always
// point to the same config bool, preventing the toggle-desync bug.
#define BEHAVIOR_DEF_FULL(bid, bname, bdesc, configBool, initFn, tickFn, renderFn, cleanupFn, starterFlag, groundFlag, worldFlag) \
    Behavior { \
        .id = bid, \
        .name = bname, \
        .description = bdesc, \
        .enabledPtr = &configBool, \
        .configPtr = &configBool, \
        .init = initFn, \
        .tick = tickFn, \
        .render = renderFn, \
        .cleanup = cleanupFn, \
        .world = worldFlag, \
        .renderOnGround = groundFlag, \
        .conflicts = nullptr, \
        .priority = 0, \
        .config = { .requiresAccessibility = false, .isStarter = starterFlag } \
    }

#define BEHAVIOR_DEF(bid, bname, bdesc, configBool, initFn, tickFn, renderFn) \
    BEHAVIOR_DEF_FULL(bid, bname, bdesc, configBool, initFn, tickFn, renderFn, nullptr, false, false, false)

#define BEHAVIOR_DEF_STARTER(bid, bname, bdesc, configBool, initFn, tickFn, renderFn) \
    BEHAVIOR_DEF_FULL(bid, bname, bdesc, configBool, initFn, tickFn, renderFn, nullptr, true, false, false)

#define BEHAVIOR_DEF_GROUND(bid, bname, bdesc, configBool, initFn, tickFn, renderFn) \
    BEHAVIOR_DEF_FULL(bid, bname, bdesc, configBool, initFn, tickFn, renderFn, nullptr, false, true, false)

#define BEHAVIOR_DEF_CUSTOM(bid, bname, bdesc, configBool, initFn, tickFn, renderFn, cleanupFn, starterFlag, groundFlag) \
    BEHAVIOR_DEF_FULL(bid, bname, bdesc, configBool, initFn, tickFn, renderFn, cleanupFn, starterFlag, groundFlag, false)

#define BEHAVIOR_DEF_WORLD(bid, bname, bdesc, configBool, initFn, tickFn, renderFn, cleanupFn, starterFlag) \
    BEHAVIOR_DEF_FULL(bid, bname, bdesc, configBool, initFn, tickFn, renderFn, cleanupFn, starterFlag, false, true)

#define BEHAVIOR_ENABLED(goose, name) \
    ([]() { \
        auto* _b = BehaviorRegistry::Instance().Get(name); \
        return _b && *_b->enabledPtr && (goose) && (goose)->behaviorsEnabled; \
    }())

#endif
