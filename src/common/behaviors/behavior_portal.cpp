// ===========================
// behavior_portal.cpp
// Portal Behavior - User-controlled portal placement
// Based on PortalGoos by Moonaliss1
// ===========================
#include "behavior.h"
#include "behaviors/states/portal_state.h"
#include "event_bus.h"
#include "goose.h"
#include "config.h"
#include "world.h"
#include "assets.h"
#include "hotkey.h"
#include "hotkey_cache.h"
#include "actor.h"
#include "actor_portal.h"
#include "platform_input.h"

#ifdef __APPLE__
#include "renderer_interface.h"
#include "cg_renderer.h"

static bool s_portalsOn = true;
static bool s_p0Pressed = false;
static bool s_p1Pressed = false;
static bool s_p2Pressed = false;

static void ResetState() {
    s_portalsOn = true;
    s_p0Pressed = false;
    s_p1Pressed = false;
    s_p2Pressed = false;
}

static void init(BehaviorContext& ctx) {
    auto* state = BehaviorStateManager::Instance().GetOrCreate<PortalState>(ctx.goose->id, "portal");
    s_portalsOn = true;
}

static void tick(Goose* goose, BehaviorContext& ctx, double dt, double time) {
    (void)ctx; (void)dt; (void)time;
    auto* state = BehaviorStateManager::Instance().GetOrCreate<PortalState>(goose->id, "portal");
    auto& mgr = ActorManager::Instance();

    float p1w = g_config.portal.p1Width;
    float p1h = g_config.portal.p1Height;
    float p2w = g_config.portal.p2Width;
    float p2h = g_config.portal.p2Height;

    float distToP1 = std::hypot(goose->pos.x - state->portalA.x, goose->pos.y - state->portalA.y);
    float distToP2 = std::hypot(goose->pos.x - state->portalB.x, goose->pos.y - state->portalB.y);

    // A portal that is not placed has no inside; its (0, 0) is not a place.
    bool inP1 = state->portalA.active && goose->pos.x > state->portalA.x - p1w/2 && goose->pos.x < state->portalA.x + p1w/2 &&
                goose->pos.y > state->portalA.y - p1h/2 && goose->pos.y < state->portalA.y + p1h/2;
    bool inP2 = state->portalB.active && goose->pos.x > state->portalB.x - p2w/2 && goose->pos.x < state->portalB.x + p2w/2 &&
                goose->pos.y > state->portalB.y - p2h/2 && goose->pos.y < state->portalB.y + p2h/2;

    bool anyInPortal = inP1 || inP2;

    if (state->justTeleported) {
        if (!anyInPortal) {
            state->justTeleported = false;
        }
    } else if (s_portalsOn) {
        if (inP1 && state->portalB.active) {
            float fromX = goose->pos.x, fromY = goose->pos.y;
            goose->pos.x = state->portalB.x;
            goose->pos.y = state->portalB.y;
            goose->vel = {0, 0};
            goose->onHonk();
            state->justTeleported = true;
            EventBus::Instance().Publish(GooseTeleportedEvent{goose->id, 0, fromX, fromY, state->portalB.x, state->portalB.y});
            fprintf(stderr, "[Portal] g%d teleported A->B at (%.0f,%.0f)\n", goose->id, state->portalB.x, state->portalB.y);
        } else if (inP2 && state->portalA.active) {
            float fromX = goose->pos.x, fromY = goose->pos.y;
            goose->pos.x = state->portalA.x;
            goose->pos.y = state->portalA.y;
            goose->vel = {0, 0};
            goose->onHonk();
            state->justTeleported = true;
            EventBus::Instance().Publish(GooseTeleportedEvent{goose->id, 1, fromX, fromY, state->portalA.x, state->portalA.y});
            fprintf(stderr, "[Portal] g%d teleported B->A at (%.0f,%.0f)\n", goose->id, state->portalA.x, state->portalA.y);
        }
    }

    double mouseX = 0, mouseY = 0;
    bool haveMouse = Platform_GetMousePosition(&mouseX, &mouseY);

    bool d1Pressed = Platform_IsKeyPressed(Hotkey_KeyCode(HotkeyId::Portal1));
    bool d2Pressed = Platform_IsKeyPressed(Hotkey_KeyCode(HotkeyId::Portal2));
    bool d0Pressed = Platform_IsKeyPressed(Hotkey_KeyCode(HotkeyId::Portal0));

    if (d1Pressed && !s_p1Pressed) {
        s_p1Pressed = true;
        state->portalA.x = haveMouse ? (float)mouseX : goose->pos.x;
        state->portalA.y = haveMouse ? (float)mouseY : goose->pos.y;
        state->portalA.active = true;
        state->portalA.portalId = 1;
        fprintf(stderr, "[Portal] Portal 1 placed at (%.0f, %.0f)\n", state->portalA.x, state->portalA.y);

        // Update or create PortalActor A
        PortalActor* portalA = static_cast<PortalActor*>(mgr.findByType(ActorType::Portal, 1));
        if (portalA) {
            portalA->setPosition({state->portalA.x, state->portalA.y});
            portalA->setActive(true);
        } else {
            portalA = new PortalActor(PortalActor::PortalA, {state->portalA.x, state->portalA.y});
            mgr.add(portalA);
        }
    } else if (!d1Pressed) {
        s_p1Pressed = false;
    }
    if (d2Pressed && !s_p2Pressed) {
        s_p2Pressed = true;
        state->portalB.x = haveMouse ? (float)mouseX : goose->pos.x;
        state->portalB.y = haveMouse ? (float)mouseY : goose->pos.y;
        state->portalB.active = true;
        state->portalB.portalId = 2;
        fprintf(stderr, "[Portal] Portal 2 placed at (%.0f, %.0f)\n", state->portalB.x, state->portalB.y);

        // Update or create PortalActor B
        PortalActor* portalB = static_cast<PortalActor*>(mgr.findByType(ActorType::Portal, 2));
        if (portalB) {
            portalB->setPosition({state->portalB.x, state->portalB.y});
            portalB->setActive(true);
        } else {
            portalB = new PortalActor(PortalActor::PortalB, {state->portalB.x, state->portalB.y});
            mgr.add(portalB);
        }
    } else if (!d2Pressed) {
        s_p2Pressed = false;
    }
    if (d0Pressed && !s_p0Pressed) {
        s_portalsOn = !s_portalsOn;
        s_p0Pressed = true;
        fprintf(stderr, "[Portal] Portals %s\n", s_portalsOn ? "ON" : "OFF");
    } else if (!d0Pressed) {
        s_p0Pressed = false;
    }
}

static void render(Goose* goose, BehaviorContext& ctx, IRenderer* irenderer) {
    (void)goose; (void)ctx; (void)irenderer;
}

#ifdef CG_TEST_SEAMS
void Portal_ResetForTest() { ResetState(); }
#endif

static void cleanup(BehaviorContext& ctx) {
    (void)ctx;
    ActorManager::Instance().destroyAllOfType(ActorType::Portal);
    ResetState();
}

static Behavior g_portalBehavior = BEHAVIOR_DEF_CUSTOM(
    "portal", "Portal", "Press 1/2 to place portals at cursor, 0 to toggle. Based on PortalGoos by Moonaliss1",
    g_config.behaviors.control.portals, init, tick, render, cleanup, true, false
);

REGISTER_BEHAVIOR(g_portalBehavior);
#else
// Linux stub
#endif
