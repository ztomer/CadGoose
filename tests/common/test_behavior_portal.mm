#include <gtest/gtest.h>
#include "behavior.h"
#include "goose.h"
#include "config.h"
#include "world.h"
#include "event_bus.h"
#include "hotkey.h"
#include "platform_input_mock.h"
#include "actor.h"
#include "behaviors/states/portal_state.h"

class BehaviorPortalTest : public ::testing::Test {
protected:
    void SetUp() override {
        EventBus::Instance().Clear();
        BehaviorStateManager::Instance().ClearAll();
        if (!BehaviorRegistry::Instance().Get("portal")) {
            BehaviorRegistry::Instance().RestoreOriginal();
        }
        savedControlPortals = g_config.behaviors.control.portals;
        g_config.behaviors.control.portals = true;

        goose = new Goose(1, "goose", 1920, 1080);
        goose->behaviorsEnabled = true;
        goose->pos = {500, 500};
        goose->vel = {100, 100};
        ctx.goose = goose;
        ctx.time = 0;
        ctx.world = &g_world;
        PlatformInputMock_Reset();
    }

    void TearDown() override {
        g_config.behaviors.control.portals = savedControlPortals;
        ActorManager::Instance().destroyAllOfType(ActorType::Portal);
        delete goose;
        PlatformInputMock_Reset();
    }

    int keyOne() const { return KeyNameToKeyCode(ConfigString_Get(g_config.portal.hotkey1)); }
    int keyTwo() const { return KeyNameToKeyCode(ConfigString_Get(g_config.portal.hotkey2)); }
    int keyZero() const { return KeyNameToKeyCode(ConfigString_Get(g_config.portal.hotkey0)); }

    Goose* goose;
    BehaviorContext ctx{};

    static const Actor* Portal(int id) { return ActorManager::Instance().findByType(ActorType::Portal, id); }
    static void ExpectPortalAt(int id, float x, float y) {
        const Actor* portal = Portal(id);
        ASSERT_NE(portal, nullptr);
        EXPECT_FLOAT_EQ(portal->position().x, x);
        EXPECT_FLOAT_EQ(portal->position().y, y);
    }

private:
    bool savedControlPortals;
};

TEST_F(BehaviorPortalTest, InitPlacesNoPortal) {
    auto* b = BehaviorRegistry::Instance().Get("portal");
    ASSERT_NE(b, nullptr);
    b->init(ctx);

    EXPECT_EQ(Portal(1), nullptr);
    EXPECT_EQ(Portal(2), nullptr);
}

TEST_F(BehaviorPortalTest, KeyOnePlacesPortalA) {
    auto* b = BehaviorRegistry::Instance().Get("portal");
    ASSERT_NE(b, nullptr);
    b->init(ctx);

    PlatformInputMock_SetMousePosition(300, 400);
    PlatformInputMock_SetKeyState(keyOne(), true);
    ctx.time = 1.0;
    b->tick(goose, ctx, 0.016, 1.0);

    ExpectPortalAt(1, 300, 400);
}

TEST_F(BehaviorPortalTest, KeyTwoPlacesPortalB) {
    auto* b = BehaviorRegistry::Instance().Get("portal");
    ASSERT_NE(b, nullptr);
    b->init(ctx);

    PlatformInputMock_SetMousePosition(700, 800);
    PlatformInputMock_SetKeyState(keyTwo(), true);
    ctx.time = 1.0;
    b->tick(goose, ctx, 0.016, 1.0);

    ExpectPortalAt(2, 700, 800);
}

TEST_F(BehaviorPortalTest, GooseInPortalATeleportsToB) {
    auto* b = BehaviorRegistry::Instance().Get("portal");
    ASSERT_NE(b, nullptr);
    b->init(ctx);

    PlatformInputMock_SetMousePosition(100, 100);
    PlatformInputMock_SetKeyState(keyOne(), true);
    ctx.time = 1.0;
    b->tick(goose, ctx, 0.016, 1.0);
    PlatformInputMock_SetKeyState(keyOne(), false);

    PlatformInputMock_SetMousePosition(300, 300);
    PlatformInputMock_SetKeyState(keyTwo(), true);
    ctx.time = 2.0;
    b->tick(goose, ctx, 0.016, 2.0);
    PlatformInputMock_SetKeyState(keyTwo(), false);

    goose->pos = {100, 100};
    goose->vel = {50, 50};

    int teleportCount = 0;
    auto sub = EventBus::Instance().Subscribe<GooseTeleportedEvent>(
        [&](const GooseTeleportedEvent&) { ++teleportCount; });

    ctx.time = 3.0;
    b->tick(goose, ctx, 0.016, 3.0);

    EXPECT_FLOAT_EQ(goose->pos.x, 300);
    EXPECT_FLOAT_EQ(goose->pos.y, 300);
    EXPECT_FLOAT_EQ(goose->vel.x, 0);
    EXPECT_FLOAT_EQ(goose->vel.y, 0);
    EXPECT_EQ(teleportCount, 1);

    EventBus::Instance().Unsubscribe(sub);
}

TEST_F(BehaviorPortalTest, GooseInPortalBTeleportsToA) {
    auto* b = BehaviorRegistry::Instance().Get("portal");
    ASSERT_NE(b, nullptr);
    b->init(ctx);

    PlatformInputMock_SetMousePosition(150, 250);
    PlatformInputMock_SetKeyState(keyOne(), true);
    ctx.time = 1.0;
    b->tick(goose, ctx, 0.016, 1.0);
    PlatformInputMock_SetKeyState(keyOne(), false);

    PlatformInputMock_SetMousePosition(400, 500);
    PlatformInputMock_SetKeyState(keyTwo(), true);
    ctx.time = 2.0;
    b->tick(goose, ctx, 0.016, 2.0);
    PlatformInputMock_SetKeyState(keyTwo(), false);

    goose->pos = {400, 500};

    int teleportCount = 0;
    auto sub = EventBus::Instance().Subscribe<GooseTeleportedEvent>(
        [&](const GooseTeleportedEvent&) { ++teleportCount; });

    ctx.time = 3.0;
    b->tick(goose, ctx, 0.016, 3.0);

    EXPECT_FLOAT_EQ(goose->pos.x, 150);
    EXPECT_FLOAT_EQ(goose->pos.y, 250);

    EventBus::Instance().Unsubscribe(sub);
}

// A portal that is not there sits at (0, 0) in the state: with only one placed,
// a goose in the top left corner was sent to it (CG.GOOSEFAULTS1223).
TEST_F(BehaviorPortalTest, ALonePortalTakesNoGooseFromTheCorner) {
    auto* b = BehaviorRegistry::Instance().Get("portal");
    ASSERT_NE(b, nullptr);

    for (int key : {keyOne(), keyTwo()}) {
        SCOPED_TRACE(key == keyOne() ? "only A" : "only B");
        BehaviorStateManager::Instance().ClearAll();
        b->init(ctx);
        PlatformInputMock_SetMousePosition(700, 800);
        PlatformInputMock_SetKeyState(key, true);
        goose->pos = {500, 500};
        b->tick(goose, ctx, 0.016, 1.0);
        PlatformInputMock_SetKeyState(key, false);

        goose->pos = {10, 10};
        b->tick(goose, ctx, 0.016, 2.0);
        EXPECT_FLOAT_EQ(goose->pos.x, 10);
        EXPECT_FLOAT_EQ(goose->pos.y, 10);
    }
}

TEST_F(BehaviorPortalTest, JustTeleportedGuard) {
    auto* b = BehaviorRegistry::Instance().Get("portal");
    ASSERT_NE(b, nullptr);
    b->init(ctx);

    PlatformInputMock_SetMousePosition(100, 100);
    PlatformInputMock_SetKeyState(keyOne(), true);
    ctx.time = 1.0;
    b->tick(goose, ctx, 0.016, 1.0);
    PlatformInputMock_SetKeyState(keyOne(), false);

    PlatformInputMock_SetMousePosition(300, 300);
    PlatformInputMock_SetKeyState(keyTwo(), true);
    ctx.time = 2.0;
    b->tick(goose, ctx, 0.016, 2.0);
    PlatformInputMock_SetKeyState(keyTwo(), false);

    goose->pos = {100, 100};

    ctx.time = 3.0;
    b->tick(goose, ctx, 0.016, 3.0);

    EXPECT_FLOAT_EQ(goose->pos.x, 300);

    ctx.time = 3.016;
    b->tick(goose, ctx, 0.016, 3.016);

    EXPECT_FLOAT_EQ(goose->pos.x, 300);
}

TEST_F(BehaviorPortalTest, KeyZeroTogglesPortals) {
    auto* b = BehaviorRegistry::Instance().Get("portal");
    ASSERT_NE(b, nullptr);
    b->init(ctx);

    PlatformInputMock_SetMousePosition(100, 100);
    PlatformInputMock_SetKeyState(keyOne(), true);
    ctx.time = 1.0;
    b->tick(goose, ctx, 0.016, 1.0);
    PlatformInputMock_SetKeyState(keyOne(), false);

    PlatformInputMock_SetMousePosition(300, 300);
    PlatformInputMock_SetKeyState(keyTwo(), true);
    ctx.time = 2.0;
    b->tick(goose, ctx, 0.016, 2.0);
    PlatformInputMock_SetKeyState(keyTwo(), false);

    PlatformInputMock_SetKeyState(keyZero(), true);
    ctx.time = 3.0;
    b->tick(goose, ctx, 0.016, 3.0);
    PlatformInputMock_SetKeyState(keyZero(), false);

    goose->pos = {100, 100};

    ctx.time = 4.0;
    b->tick(goose, ctx, 0.016, 4.0);

    EXPECT_NE(goose->pos.x, 300);
}

TEST_F(BehaviorPortalTest, GooseNotInPortalNoTeleport) {
    auto* b = BehaviorRegistry::Instance().Get("portal");
    ASSERT_NE(b, nullptr);
    b->init(ctx);

    PlatformInputMock_SetMousePosition(100, 100);
    PlatformInputMock_SetKeyState(keyOne(), true);
    ctx.time = 1.0;
    b->tick(goose, ctx, 0.016, 1.0);
    PlatformInputMock_SetKeyState(keyOne(), false);

    PlatformInputMock_SetMousePosition(300, 300);
    PlatformInputMock_SetKeyState(keyTwo(), true);
    ctx.time = 2.0;
    b->tick(goose, ctx, 0.016, 2.0);
    PlatformInputMock_SetKeyState(keyTwo(), false);

    goose->pos = {500, 500};

    ctx.time = 3.0;
    b->tick(goose, ctx, 0.016, 3.0);

    EXPECT_FLOAT_EQ(goose->pos.x, 500);
}

TEST_F(BehaviorPortalTest, KeyOneWithoutMouseFallsBackToGoosePos) {
    auto* b = BehaviorRegistry::Instance().Get("portal");
    ASSERT_NE(b, nullptr);
    b->init(ctx);

    PlatformInputMock_SetMousePosition(0, 0, false);
    PlatformInputMock_SetKeyState(keyOne(), true);
    ctx.time = 1.0;
    b->tick(goose, ctx, 0.016, 1.0);

    ExpectPortalAt(1, 500, 500);
}

TEST_F(BehaviorPortalTest, KeyOneEdgeDetected) {
    auto* b = BehaviorRegistry::Instance().Get("portal");
    ASSERT_NE(b, nullptr);
    b->init(ctx);

    PlatformInputMock_SetMousePosition(100, 100);
    PlatformInputMock_SetKeyState(keyOne(), true);
    ctx.time = 1.0;
    b->tick(goose, ctx, 0.016, 1.0);

    int actorCount = ActorManager::Instance().totalCount();

    PlatformInputMock_SetMousePosition(200, 200);
    ctx.time = 2.0;
    b->tick(goose, ctx, 0.016, 2.0);

    EXPECT_EQ(ActorManager::Instance().totalCount(), actorCount);
}

TEST_F(BehaviorPortalTest, CleanupRemovesPortalActors) {
    auto* b = BehaviorRegistry::Instance().Get("portal");
    ASSERT_NE(b, nullptr);
    b->init(ctx);

    PlatformInputMock_SetMousePosition(100, 100);
    PlatformInputMock_SetKeyState(keyOne(), true);
    ctx.time = 1.0;
    b->tick(goose, ctx, 0.016, 1.0);
    PlatformInputMock_SetKeyState(keyOne(), false);

    PlatformInputMock_SetMousePosition(300, 300);
    PlatformInputMock_SetKeyState(keyTwo(), true);
    ctx.time = 2.0;
    b->tick(goose, ctx, 0.016, 2.0);
    PlatformInputMock_SetKeyState(keyTwo(), false);

    int portalCount = 0;
    for (int i = 0; i < ActorManager::Instance().totalCount(); i++) {
        Actor* a = ActorManager::Instance().getByIndex(i);
        if (a && a->actorType() == ActorType::Portal) portalCount++;
    }
    EXPECT_GT(portalCount, 0);

    auto& cleanup = b->cleanup;
    if (cleanup) cleanup(ctx);

    portalCount = 0;
    for (int i = 0; i < ActorManager::Instance().totalCount(); i++) {
        Actor* a = ActorManager::Instance().getByIndex(i);
        if (a && a->actorType() == ActorType::Portal) portalCount++;
    }
    EXPECT_EQ(portalCount, 0);
}

TEST_F(BehaviorPortalTest, ReplacesPortalAOnSecondKeyPress) {
    auto* b = BehaviorRegistry::Instance().Get("portal");
    ASSERT_NE(b, nullptr);
    b->init(ctx);

    PlatformInputMock_SetMousePosition(100, 100);
    PlatformInputMock_SetKeyState(keyOne(), true);
    ctx.time = 1.0;
    b->tick(goose, ctx, 0.016, 1.0);
    PlatformInputMock_SetKeyState(keyOne(), false);
    ctx.time = 1.5;
    b->tick(goose, ctx, 0.016, 1.5);

    int actorCountAfterFirst = ActorManager::Instance().totalCount();

    PlatformInputMock_SetMousePosition(200, 200);
    PlatformInputMock_SetKeyState(keyOne(), true);
    ctx.time = 2.0;
    b->tick(goose, ctx, 0.016, 2.0);

    EXPECT_EQ(ActorManager::Instance().totalCount(), actorCountAfterFirst);

    ExpectPortalAt(1, 200, 200);
}

TEST_F(BehaviorPortalTest, ReplacesPortalBOnSecondKeyPress) {
    auto* b = BehaviorRegistry::Instance().Get("portal");
    ASSERT_NE(b, nullptr);
    b->init(ctx);

    PlatformInputMock_SetMousePosition(300, 400);
    PlatformInputMock_SetKeyState(keyTwo(), true);
    ctx.time = 1.0;
    b->tick(goose, ctx, 0.016, 1.0);
    PlatformInputMock_SetKeyState(keyTwo(), false);
    ctx.time = 1.5;
    b->tick(goose, ctx, 0.016, 1.5);

    int actorCountAfterFirst = ActorManager::Instance().totalCount();

    PlatformInputMock_SetMousePosition(500, 600);
    PlatformInputMock_SetKeyState(keyTwo(), true);
    ctx.time = 2.0;
    b->tick(goose, ctx, 0.016, 2.0);

    EXPECT_EQ(ActorManager::Instance().totalCount(), actorCountAfterFirst);

    ExpectPortalAt(2, 500, 600);
}

TEST_F(BehaviorPortalTest, JustTeleportedResetsWhenOutsidePortal) {
    auto* b = BehaviorRegistry::Instance().Get("portal");
    ASSERT_NE(b, nullptr);
    b->init(ctx);

    PlatformInputMock_SetMousePosition(100, 100);
    PlatformInputMock_SetKeyState(keyOne(), true);
    ctx.time = 1.0;
    b->tick(goose, ctx, 0.016, 1.0);
    PlatformInputMock_SetKeyState(keyOne(), false);

    PlatformInputMock_SetMousePosition(300, 300);
    PlatformInputMock_SetKeyState(keyTwo(), true);
    ctx.time = 2.0;
    b->tick(goose, ctx, 0.016, 2.0);
    PlatformInputMock_SetKeyState(keyTwo(), false);

    goose->pos = {100, 100};
    ctx.time = 3.0;
    b->tick(goose, ctx, 0.016, 3.0);
    EXPECT_FLOAT_EQ(goose->pos.x, 300);

    goose->pos = {900, 900};
    ctx.time = 4.0;
    b->tick(goose, ctx, 0.016, 4.0);
    EXPECT_FLOAT_EQ(goose->pos.x, 900);

    auto* state = BehaviorStateManager::Instance().Get<PortalState>(1, "portal");
    ASSERT_NE(state, nullptr);
    EXPECT_FALSE(state->justTeleported);
}

TEST_F(BehaviorPortalTest, RenderNoOp) {
    auto* b = BehaviorRegistry::Instance().Get("portal");
    ASSERT_NE(b, nullptr);
    b->render(goose, ctx, nullptr);
}
