// Things of the whole desktop -- the ball, crumbs, portals, jails, the work
// phase -- exist once, however many geese there are (CG.WORLDTHINGS). Every
// test runs whole frames: ActorManager ticks the actors, each goose ticks the
// behaviors, and what died is swept, as TickManager does it.
#import "test_behavior_pomodoro_fixture.h"

#include "actor.h"
#include "actor_ball.h"
#include "app_actions.h"
#include "cursor_io.h"
#include "hotkey.h"
#include "platform_input_mock.h"

namespace {

constexpr double kFrame = 1.0 / 60.0;

struct StillCursor : ICursorProvider {
    CursorState cursor{.position = {1900, 1060}, .caps = CAP_GET_POS};
    CursorState Read() override { return cursor; }
    void Execute(const CursorAction&) override {}
};

}  // namespace

// GlobalStateRestorer puts the config, the world, the actors and the cursor back.
class WorldThingsTest : public ::testing::Test {
protected:
    void SetUp() override {
        g_cursorProvider = &cursor;
        g_world.screenWidth = 1920;
        g_world.screenHeight = 1080;
    }

    Goose* AddGoose(Vector2 pos) {
        Goose* goose = AppActions_SpawnGoose("test");
        goose->pos = pos;
        goose->target = pos;
        return goose;
    }
    void Frame(double dt = kFrame) {
        time += dt;
        g_time = time;
        ActorManager::Instance().tickAll(g_world, kFrame, time);
        ActorManager::Instance().cleanup();
    }
    // One frame with the key down, one with it up again.
    void Press(int keyCode) {
        PlatformInputMock_SetKeyState(keyCode, true);
        Frame();
        PlatformInputMock_SetKeyState(keyCode, false);
        Frame();
    }
    static int Count(ActorType type) { return ActorManager::Instance().countByType(type); }
    static int Key(const ConfigString& name) { return KeyNameToKeyCode(ConfigString_Get(name)); }

    StillCursor cursor;
    double time = 100.0;
};

// ---- The switch of a world behavior ----

TEST_F(WorldThingsTest, SwitchingOffCleansUpOnceForAllGeese) {
    static bool enabled;
    enabled = true;
    int cleanups = 0;
    Behavior thing = BEHAVIOR_DEF_WORLD("world_thing", "Thing", "", enabled,
        nullptr, [](Goose*, BehaviorContext&, double, double) {}, nullptr,
        [&](BehaviorContext&) { ++cleanups; }, false);
    BehaviorRegistry::Instance().Clear();
    BehaviorRegistry::Instance().Register(thing);
    auto& states = BehaviorStateManager::Instance();

    Goose* first = AddGoose({200, 900});
    AddGoose({900, 900});
    Frame();
    EXPECT_NE(states.GetWorld<BehaviorState>("world_thing"), nullptr);

    BehaviorRegistry::Instance().CleanupAll(first);  // one goose goes
    states.RemoveForGoose(first->id);
    EXPECT_EQ(cleanups, 0);
    EXPECT_NE(states.GetWorld<BehaviorState>("world_thing"), nullptr);

    enabled = false;
    Frame();
    Frame();
    EXPECT_EQ(cleanups, 1);
    EXPECT_EQ(states.GetWorld<BehaviorState>("world_thing"), nullptr);
}

// ---- Ball ----

class WorldBallTest : public WorldThingsTest {
protected:
    // Early on, before friction has taken the speed: over its whole way a ball
    // ticked twice a frame rolls as far as one ticked once, only sooner.
    static constexpr int kFrames = 6;

    // How far a kicked ball rolls in that time, with this many geese about.
    float Roll(int geese) {
        g_config.behaviors.fun.ball = true;
        for (int i = 0; i < geese; ++i) AddGoose({200.0f + 300.0f * i, 950});
        Frame();
        auto* ball = static_cast<BallActor*>(ActorManager::Instance().findByType(ActorType::Ball));
        if (!ball) return -1;
        const Vector2 from = ball->position().toVector2();
        ball->onCursorKick(from - Vector2{10, 0}, time);
        for (int i = 0; i < kFrames; ++i) Frame();
        const float rolled = Vector2::Distance(from, ball->position().toVector2());
        g_config.behaviors.fun.ball = false;
        Frame();
        EXPECT_EQ(Count(ActorType::Ball), 0);
        AppActions_ClearGeese();
        return rolled;
    }
};

TEST_F(WorldBallTest, RollsAtItsOwnSpeedWhateverTheNumberOfGeese) {
    BallActor alone;
    const Vector2 from = alone.position().toVector2();
    alone.onCursorKick(from - Vector2{10, 0}, time);
    for (int i = 0; i < kFrames; ++i) alone.tick(g_world, kFrame, time + (i + 1) * kFrame);
    const float expected = Vector2::Distance(from, alone.position().toVector2());
    ASSERT_GT(expected, 30.0f);

    EXPECT_NEAR(Roll(1), expected, 0.5f);
    EXPECT_NEAR(Roll(3), expected, 0.5f);
}

TEST_F(WorldBallTest, SwitchedOffWithNoGooseItIsGoneWithTheNext) {
    g_config.behaviors.fun.ball = true;
    AddGoose({200, 950});
    Frame();
    ASSERT_EQ(Count(ActorType::Ball), 1);

    AppActions_ClearGeese();
    g_config.behaviors.fun.ball = false;
    AddGoose({200, 950});
    Frame();
    EXPECT_EQ(Count(ActorType::Ball), 0);
}

// ---- Crumbs ----

class WorldCrumbsTest : public WorldThingsTest {
protected:
    void SetUp() override {
        WorldThingsTest::SetUp();
        g_config.behaviors.fun.breadCrumbs = true;
        AddGoose({200, 950});
        Frame();
    }
    void DropAt(Vector2 pos) {
        cursor.cursor.position = pos;
        Press(Key(g_config.behaviors.breadCrumbs.hotkey));
    }
    static bool IsCrumbAt(Vector2 pos) {
        auto& mgr = ActorManager::Instance();
        for (int i = 0; i < mgr.totalCount(); ++i) {
            Actor* a = mgr.getByIndex(i);
            if (a->actorType() == ActorType::Breadcrumb && a->isActive() &&
                Vector2::Distance(a->position().toVector2(), pos) < 1.0f) return true;
        }
        return false;
    }
};

TEST_F(WorldCrumbsTest, CrumbsFromBeforeASecondGooseAreEatenByEitherOfThem) {
    for (float x : {600.0f, 900.0f, 1200.0f}) DropAt({x, 300});
    ASSERT_EQ(Count(ActorType::Breadcrumb), 3);

    AddGoose({1700, 950});
    Frame();
    ASSERT_EQ(Count(ActorType::Breadcrumb), 3);

    const std::vector<Goose*> geese = ActorManager::Instance().getGeese();
    ASSERT_EQ(geese.size(), 2u);
    geese[1]->pos = {900, 300};  // the second goose
    Frame();
    EXPECT_TRUE(geese[1]->isChewing);
    EXPECT_FALSE(IsCrumbAt({900, 300}));

    geese[0]->pos = {600, 300};
    geese[1]->pos = {1700, 950};
    Frame();
    EXPECT_TRUE(geese[0]->isChewing);
    EXPECT_FALSE(IsCrumbAt({600, 300}));
    EXPECT_EQ(Count(ActorType::Breadcrumb), 1);
}

TEST_F(WorldCrumbsTest, CrumbsThatLieThroughASwitchOffAndOnAreEaten) {
    DropAt({900, 300});
    g_config.behaviors.fun.breadCrumbs = false;
    Frame();
    g_config.behaviors.fun.breadCrumbs = true;
    Frame();
    ASSERT_EQ(Count(ActorType::Breadcrumb), 1);

    ActorManager::Instance().getGeese()[0]->pos = {900, 300};
    Frame();
    EXPECT_EQ(Count(ActorType::Breadcrumb), 0);
}

TEST_F(WorldCrumbsTest, AnExpiredCrumbIsNotEaten) {
    g_config.behaviors.breadCrumbs.lifetime = 5.0f;
    DropAt({900, 300});
    ActorManager::Instance().getGeese()[0]->pos = {900, 300};
    Frame(6.0);
    EXPECT_FALSE(ActorManager::Instance().getGeese()[0]->isChewing);
    EXPECT_EQ(Count(ActorType::Breadcrumb), 0);
}
