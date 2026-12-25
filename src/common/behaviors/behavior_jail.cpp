// ===========================
// behavior_jail.cpp
// Jail Behavior - Trap the goose in a cage
// Based on GooseJail by WackyModer
// ===========================
#include "behavior.h"
#include "behaviors/states/jail_state.h"
#include "event_bus.h"
#include "goose.h"
#include "config.h"
#include "world.h"
#include "hotkey.h"
#include "hotkey_cache.h"
#include "actor.h"
#include "actor_jail.h"
#include "platform_input.h"

// The jail closest to this place, or none.
static JailActor* NearestJail(Vector2 pos) {
    JailActor* nearest = nullptr;
    float minDist = 0;
    auto& mgr = ActorManager::Instance();
    for (int i = 0; i < mgr.totalCount(); ++i) {
        Actor* a = mgr.getByIndex(i);
        if (!a || !a->isActive() || a->actorType() != ActorType::Jail) continue;
        const float dist = Vector2::Distance(pos, a->position().toVector2());
        if (!nearest || dist < minDist) {
            nearest = static_cast<JailActor*>(a);
            minDist = dist;
        }
    }
    return nearest;
}

static void PlaceJail(Vector2 pos) {
    auto& mgr = ActorManager::Instance();
    if (mgr.countByType(ActorType::Jail) >= (int)kMaxJails) {
        mgr.findByType(ActorType::Jail)->setActive(false);  // the oldest
    }
    mgr.add(new JailActor(pos));
}

static void init(BehaviorContext& ctx) {
    auto* state = BehaviorStateManager::Instance().GetOrCreate<JailState>(ctx.goose->id, "jail");
    state->Reset();
}

static void tick(Goose* goose, BehaviorContext& ctx, double dt, double time) {
    (void)dt; (void)time;
    auto* state = BehaviorStateManager::Instance().GetOrCreate<JailState>(goose->id, "jail");

    if (!g_config.behaviors.control.jail) {  // the tick after the cleanup
        state->isJailed = false;
        return;
    }
    // One set of keys for all geese: the first of them to tick sees one pressed.
    auto* world = BehaviorStateManager::Instance().GetOrCreateWorld<JailWorldState>("jail");

    Vector2 cursorPos{-1, -1};
    if (g_cursorProvider) {
        CursorState cs = g_cursorProvider->Read();
        if (cs.hasPos()) {
            cursorPos = cs.position;
        }
    }

    bool oDown = Platform_IsKeyPressed(Hotkey_KeyCode(HotkeyId::JailSet));
    if (oDown && !world->setKeyDown) {
        if (world->locked) {
            world->locked = false;
            ActorManager::Instance().destroyAllOfType(ActorType::Jail);
        }
        PlaceJail(cursorPos);
    }
    world->setKeyDown = oDown;

    const JailActor* nearest = NearestJail(goose->pos);
    bool pDown = Platform_IsKeyPressed(Hotkey_KeyCode(HotkeyId::JailToggle));
    if (pDown && !world->lockKeyDown && nearest) {
        world->locked = !world->locked;
        goose->onHonk();
    }
    world->lockKeyDown = pDown;

    bool wasJailed = state->isJailed;
    state->isJailed = world->locked && nearest;
    ctx.isJailed = state->isJailed;

    if (!wasJailed && state->isJailed) {
        EventBus::Instance().Publish(GooseJailedEvent{goose->id, goose->pos.x, goose->pos.y});
    } else if (wasJailed && !state->isJailed) {
        EventBus::Instance().Publish(GooseFreedEvent{goose->id});
    }

    if (state->isJailed) {
        goose->pos = nearest->position().toVector2();
        goose->target = goose->pos;
        goose->vel = {0, 0};
        goose->state = GooseState::WANDER;
    }
}

static void render(Goose* goose, BehaviorContext& ctx, IRenderer* irenderer) {
    (void)goose; (void)ctx; (void)irenderer;
}

static void cleanup(BehaviorContext&) {
    ActorManager::Instance().destroyAllOfType(ActorType::Jail);
}

static Behavior g_jailBehavior = BEHAVIOR_DEF_WORLD(
    "jail", "Jail", "Press O to set jail position, P to trap goose. Based on GooseJail by WackyModer",
    g_config.behaviors.control.jail, init, tick, render,
    cleanup, true
);

REGISTER_BEHAVIOR(g_jailBehavior);
