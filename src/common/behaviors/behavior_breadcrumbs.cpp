#include "behavior.h"
#include "behaviors/states/breadcrumb_state.h"
#include "event_bus.h"
#include "goose.h"
#include "config.h"
#include "world.h"
#include "assets.h"
#include "cursor_io.h"
#include "hotkey.h"
#include "hotkey_cache.h"
#include "actor.h"
#include "actor_breadcrumb.h"
#include "platform_input.h"
#include <vector>

static constexpr double kKeyCheckSeconds = 0.016;

static void LogCrumb(const char* msg) {
    fprintf(stderr, "[Breadcrumbs] %s\n", msg);
}

// The crumbs that lie about, the oldest first.
static std::vector<BreadcrumbActor*> LyingCrumbs() {
    std::vector<BreadcrumbActor*> crumbs;
    auto& mgr = ActorManager::Instance();
    for (int i = 0; i < mgr.totalCount(); ++i) {
        Actor* a = mgr.getByIndex(i);
        if (a && a->isActive() && a->actorType() == ActorType::Breadcrumb) {
            crumbs.push_back(static_cast<BreadcrumbActor*>(a));
        }
    }
    return crumbs;
}

static void DropCrumb(Vector2 pos, double time) {
    ActorManager::Instance().add(new BreadcrumbActor(pos, time, g_config.behaviors.breadCrumbs.lifetime));
    EventBus::Instance().Publish(BreadcrumbDroppedEvent{pos.x, pos.y});
}

static void DropByKey(Goose* goose, BreadCrumbState& state, double time) {
    if (!g_cursorProvider) return;
    CursorState cs = g_cursorProvider->Read();
    if (!cs.hasPos()) return;
    Vector2 cursorPos = cs.position;
    bool keyDown = Platform_IsKeyPressed(Hotkey_KeyCode(HotkeyId::Breadcrumbs));

    if (keyDown && !state.wasKeyDown) {
        DropCrumb(cursorPos, time);
        LogCrumb("first crumb dropped");
        goose->onHonk();
    } else if (!keyDown && state.wasKeyDown) {
        LogCrumb("key released");
    }
    state.wasKeyDown = keyDown;

    if (keyDown) {
        const auto crumbs = LyingCrumbs();
        if (!crumbs.empty() && Vector2::Distance(cursorPos, crumbs.back()->position().toVector2()) >=
                                   g_config.behaviors.breadCrumbs.spawnDist) {
            DropCrumb(cursorPos, time);
        }
    }

    const auto crumbs = LyingCrumbs();
    const size_t maxCrumbs = (size_t)g_config.behaviors.breadCrumbs.maxCrumbs;
    for (size_t i = 0; i + maxCrumbs < crumbs.size(); ++i) crumbs[i]->setActive(false);
}

static void EatCrumb(Goose* goose, double time) {
    float eatRadius = g_config.render.footSize * 2.0f;
    for (BreadcrumbActor* crumb : LyingCrumbs()) {
        // Its own tick retires it too, but on Linux nothing ticks the actors.
        if (crumb->isExpired(time)) {
            crumb->setActive(false);
            continue;
        }
        Vector2 pos = crumb->position().toVector2();
        if (Vector2::Distance(goose->pos, pos) < eatRadius) {
            crumb->setActive(false);
            EventBus::Instance().Publish(ItemEatenEvent{goose->id, pos.x, pos.y, "breadcrumb"});
            g_assets.Bite();
            goose->isChewing = true;
            goose->chewingStartTime = time;
            break;
        }
    }
}

static void init(BehaviorContext& ctx) {
    (void)ctx;
}

static void tick(Goose* goose, BehaviorContext& ctx, double dt, double time) {
    (void)ctx; (void)dt;
    // One key for all geese, read by the first of them in a frame.
    auto* state = BehaviorStateManager::Instance().GetOrCreateWorld<BreadCrumbState>("breadcrumbs");
    if (time - state->lastKeyCheck >= kKeyCheckSeconds) {
        state->lastKeyCheck = time;
        DropByKey(goose, *state, time);
    }
    EatCrumb(goose, time);
}

static void render(Goose* goose, BehaviorContext& ctx, IRenderer* irenderer) {
    (void)goose; (void)ctx; (void)irenderer;
}

static Behavior g_breadcrumbBehavior = BEHAVIOR_DEF_WORLD(
    "breadcrumbs", "Bread Crumbs", "Hold hotkey to drop breadcrumbs at cursor. Based on BreadCrumbs by Straaft",
    g_config.behaviors.fun.breadCrumbs, init, tick, render, nullptr, false
);

REGISTER_BEHAVIOR(g_breadcrumbBehavior);
