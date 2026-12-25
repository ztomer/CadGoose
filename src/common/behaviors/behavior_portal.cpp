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
#include <cmath>

#ifdef __APPLE__
#include "renderer_interface.h"
#include "cg_renderer.h"

// A portal exists while its actor does.
static PortalActor* FindPortal(PortalActor::Type type) {
    return static_cast<PortalActor*>(
        ActorManager::Instance().findByType(ActorType::Portal, type == PortalActor::PortalA ? 1 : 2));
}

static bool IsInside(const Goose& goose, const PortalActor* portal, float w, float h) {
    if (!portal) return false;
    return std::abs(goose.pos.x - portal->position().x) < w / 2 &&
           std::abs(goose.pos.y - portal->position().y) < h / 2;
}

static void Place(PortalActor::Type type, const Goose& goose) {
    double mouseX = 0, mouseY = 0;
    Vector2 pos = goose.pos;
    if (Platform_GetMousePosition(&mouseX, &mouseY)) pos = {(float)mouseX, (float)mouseY};

    if (PortalActor* portal = FindPortal(type)) {
        portal->setPosition({pos.x, pos.y});
    } else {
        ActorManager::Instance().add(new PortalActor(type, pos));
    }
    fprintf(stderr, "[Portal] Portal %d placed at (%.0f, %.0f)\n", type == PortalActor::PortalA ? 1 : 2, pos.x, pos.y);
}

static void Teleport(Goose* goose, PortalState& state, const PortalActor& to) {
    const int fromPortal = to.portalType() == PortalActor::PortalB ? 0 : 1;
    const Vector2 from = goose->pos;
    goose->pos = to.position().toVector2();
    goose->vel = {0, 0};
    goose->onHonk();
    state.justTeleported = true;
    EventBus::Instance().Publish(GooseTeleportedEvent{goose->id, fromPortal, from.x, from.y, goose->pos.x, goose->pos.y});
    fprintf(stderr, "[Portal] g%d teleported %s at (%.0f,%.0f)\n", goose->id, fromPortal == 0 ? "A->B" : "B->A",
            goose->pos.x, goose->pos.y);
}

// True in the frame the key goes down. One key for all geese: the first of them
// to tick sees it.
static bool Pressed(HotkeyId key, bool& wasDown) {
    const bool down = Platform_IsKeyPressed(Hotkey_KeyCode(key));
    const bool pressed = down && !wasDown;
    wasDown = down;
    return pressed;
}

static void init(BehaviorContext& ctx) {
    (void)ctx;
}

static void tick(Goose* goose, BehaviorContext& ctx, double dt, double time) {
    (void)ctx; (void)dt; (void)time;
    if (!g_config.behaviors.control.portals) return;  // the tick after the cleanup

    auto& states = BehaviorStateManager::Instance();
    auto* state = states.GetOrCreate<PortalState>(goose->id, "portal");
    auto* world = states.GetOrCreateWorld<PortalWorldState>("portal");

    const auto& size = g_config.portal;
    const PortalActor* a = FindPortal(PortalActor::PortalA);
    const PortalActor* b = FindPortal(PortalActor::PortalB);
    const bool inA = IsInside(*goose, a, size.p1Width, size.p1Height);
    const bool inB = IsInside(*goose, b, size.p2Width, size.p2Height);

    if (state->justTeleported) {
        state->justTeleported = inA || inB;
    } else if (world->on && a && b) {
        if (inA) Teleport(goose, *state, *b);
        else if (inB) Teleport(goose, *state, *a);
    }

    if (Pressed(HotkeyId::Portal1, world->keyADown)) Place(PortalActor::PortalA, *goose);
    if (Pressed(HotkeyId::Portal2, world->keyBDown)) Place(PortalActor::PortalB, *goose);
    if (Pressed(HotkeyId::Portal0, world->toggleKeyDown)) {
        world->on = !world->on;
        fprintf(stderr, "[Portal] Portals %s\n", world->on ? "ON" : "OFF");
    }
}

static void render(Goose* goose, BehaviorContext& ctx, IRenderer* irenderer) {
    (void)goose; (void)ctx; (void)irenderer;
}

static void cleanup(BehaviorContext& ctx) {
    (void)ctx;
    ActorManager::Instance().destroyAllOfType(ActorType::Portal);
}

static Behavior g_portalBehavior = BEHAVIOR_DEF_WORLD(
    "portal", "Portal", "Press 1/2 to place portals at cursor, 0 to toggle. Based on PortalGoos by Moonaliss1",
    g_config.behaviors.control.portals, init, tick, render, cleanup, true
);

REGISTER_BEHAVIOR(g_portalBehavior);
#else
// Linux stub
#endif
