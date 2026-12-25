// Things of the whole desktop -- the ball, crumbs, portals, jails, the work
// phase -- exist once, however many geese there are (CG.WORLDTHINGS). Every
// test runs whole frames: ActorManager ticks the actors, each goose ticks the
// behaviors, and what died is swept, as TickManager does it.
#import "test_behavior_pomodoro_fixture.h"

#include "actor.h"
#include "actor_ball.h"
#include "app_actions.h"
#include "cursor_io.h"
#import "effect_registration.h"
#import "effect_window.h"
#include "hotkey.h"
#include "platform_input_mock.h"

// Stands in for the EffectWindow the bed's registration fills in: a real one
// needs a display.
@interface BedWindowDouble : NSObject
@property (nonatomic, assign) void* cgImage;
@end
@implementation BedWindowDouble
@end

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
        g_time = time;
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

    BehaviorRegistry::Instance().CleanupAll(first);  // what is one goose's goes
    EXPECT_EQ(cleanups, 0);
    EXPECT_NE(states.GetWorld<BehaviorState>("world_thing"), nullptr);

    Frame();  // both geese have seen it on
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

// ---- Portals ----

class WorldPortalTest : public WorldThingsTest {
protected:
    static constexpr Vector2 kA{500, 300};
    static constexpr Vector2 kB{1400, 700};

    void SetUp() override {
        WorldThingsTest::SetUp();
        g_config.behaviors.control.portals = true;
        AddGoose({200, 950});
        AddGoose({1000, 950});
        Frame();
    }
    void PlaceBoth() {
        PlatformInputMock_SetMousePosition(kA.x, kA.y);
        Press(Key(g_config.portal.hotkey1));
        PlatformInputMock_SetMousePosition(kB.x, kB.y);
        Press(Key(g_config.portal.hotkey2));
    }
    // Where a goose is one frame after it stood in this place.
    Vector2 After(int index, Vector2 pos) {
        Goose* goose = ActorManager::Instance().getGeese()[index];
        goose->pos = pos;
        goose->target = pos;
        Frame();
        return goose->pos;
    }
    void ExpectWalksThrough(int index) {
        EXPECT_LT(Vector2::Distance(After(index, kA), kB), 1.0f);
        After(index, {1000, 950});  // out of the portals again
    }
    void ExpectStays(int index) {
        EXPECT_LT(Vector2::Distance(After(index, kA), kA), 30.0f);
        After(index, {1000, 950});
    }
};

TEST_F(WorldPortalTest, EveryGooseUsesThePortals) {
    PlaceBoth();
    ASSERT_EQ(Count(ActorType::Portal), 2);
    ExpectWalksThrough(0);
    ExpectWalksThrough(1);
}

TEST_F(WorldPortalTest, ALonePortalSendsNobody) {
    PlatformInputMock_SetMousePosition(kA.x, kA.y);
    Press(Key(g_config.portal.hotkey1));
    ASSERT_EQ(Count(ActorType::Portal), 1);
    ExpectStays(0);
    ExpectStays(1);
}

TEST_F(WorldPortalTest, WhatIsNotOnTheScreenDoesNotWork) {
    PlaceBoth();
    g_config.behaviors.control.portals = false;
    Frame();
    EXPECT_EQ(Count(ActorType::Portal), 0);
    ExpectStays(0);

    g_config.behaviors.control.portals = true;
    Frame();
    EXPECT_EQ(Count(ActorType::Portal), 0);
    ExpectStays(0);
    ExpectStays(1);

    PlaceBoth();
    ExpectWalksThrough(0);
    ExpectWalksThrough(1);
}

TEST_F(WorldPortalTest, WhatIsOnTheScreenWorksForTheGeeseAfterAClear) {
    PlaceBoth();
    AppActions_ClearGeese();
    AddGoose({200, 950});
    Frame();
    ASSERT_EQ(Count(ActorType::Portal), 2);
    ExpectWalksThrough(0);
}

TEST_F(WorldPortalTest, ANewGooseDoesNotSwitchThePortalsOnAgain) {
    PlaceBoth();
    Press(Key(g_config.portal.hotkey0));
    ExpectStays(0);
    AddGoose({200, 950});
    Frame();
    ExpectStays(0);
    ExpectStays(2);
    Press(Key(g_config.portal.hotkey0));
    ExpectWalksThrough(2);
}

// ---- Jail ----

class WorldJailTest : public WorldThingsTest {
protected:
    void SetUp() override {
        WorldThingsTest::SetUp();
        g_config.behaviors.control.jail = true;
        AddGoose({200, 950});
        AddGoose({1000, 950});
        Frame();
    }
    void JailAt(Vector2 pos) {
        cursor.cursor.position = pos;
        Press(Key(g_config.behaviors.jail.hotkeyO));
    }
    void Lock() { Press(Key(g_config.behaviors.jail.hotkeyP)); }
};

TEST_F(WorldJailTest, OneGooseGoesAndTheOtherStaysJailed) {
    JailAt({700, 400});
    Lock();
    const std::vector<Goose*> geese = ActorManager::Instance().getGeese();
    ASSERT_EQ(geese.size(), 2u);
    for (Goose* goose : geese) EXPECT_LT(Vector2::Distance(goose->pos, {700, 400}), 1.0f);

    ActorManager::Instance().remove(geese[0]);
    delete geese[0];
    geese[1]->pos = {1000, 950};
    Frame();
    EXPECT_LT(Vector2::Distance(geese[1]->pos, {700, 400}), 1.0f);
}

TEST_F(WorldJailTest, SwitchedOffWithNoGooseTheJailIsGoneWithTheNext) {
    JailAt({700, 400});
    Lock();
    AppActions_ClearGeese();
    g_config.behaviors.control.jail = false;
    AddGoose({200, 950});
    Frame();
    EXPECT_EQ(Count(ActorType::Jail), 0);

    g_config.behaviors.control.jail = true;
    Frame();
    EXPECT_GT(Vector2::Distance(ActorManager::Instance().getGeese()[0]->pos, {700, 400}), 100.0f);
}

// The oldest jail goes when there are too many: its cage too.
TEST_F(WorldJailTest, NoCageStaysThatHoldsNobody) {
    for (size_t i = 0; i <= kMaxJails; ++i) JailAt({100.0f + 150.0f * i, 400});
    EXPECT_EQ(Count(ActorType::Jail), (int)kMaxJails);
}

// ---- The work phase ----

class WorldPomodoroTest : public WorldThingsTest {
protected:
    void SetUp() override {
        WorldThingsTest::SetUp();
        g_config.behaviors.systems.pomodoro = true;
        AddGoose({200, 950});
        Frame();
    }
    static Goose* GooseAt(int index) { return ActorManager::Instance().getGeese()[index]; }
    // What the timer over this goose reads.
    std::string Timer(int index) {
        BehaviorContext ctx{};
        ctx.goose = GooseAt(index);
        ctx.time = time;
        MockPomoRenderer renderer;
        BehaviorRegistry::Instance().Get("pomodoro")->render(ctx.goose, ctx, &renderer);
        return renderer.firstText;
    }
};

TEST_F(WorldPomodoroTest, TheWorkPhaseLivesThroughAChangeOfLook) {
    Frame(600.5);
    ASSERT_EQ(Timer(0), "R 14:59");
    AppActions_RemakeGeese();
    Frame();
    EXPECT_EQ(Timer(0), "R 14:59");
}

TEST_F(WorldPomodoroTest, ASecondGooseIsInTheSamePhase) {
    Frame(600.5);
    AddGoose({1000, 950});
    Frame();
    EXPECT_EQ(Timer(0), "R 14:59");
    EXPECT_EQ(Timer(1), "R 14:59");

    int changes = 0;
    auto sub = EventBus::Instance().Subscribe<PomodoroPhaseChangedEvent>(
        [&](const PomodoroPhaseChangedEvent&) { ++changes; });
    Frame(900.0);
    Frame(0.5);
    EXPECT_EQ(Timer(0), "ATK! 04:59");
    EXPECT_EQ(Timer(1), "ATK! 04:59");
    EXPECT_EQ(changes, 1);
    EventBus::Instance().Unsubscribe(sub);
}

TEST_F(WorldPomodoroTest, ThePersonsClearAndTheSwitchStartAnew) {
    Frame(600.5);
    AppActions_ClearGeese();
    AddGoose({200, 950});
    Frame();
    Frame(0.5);
    EXPECT_EQ(Timer(0), "R 24:59");

    Frame(600.0);
    ASSERT_EQ(Timer(0), "R 14:59");
    g_config.behaviors.systems.pomodoro = false;
    Frame();
    g_config.behaviors.systems.pomodoro = true;
    Frame();
    Frame(0.5);
    EXPECT_EQ(Timer(0), "R 24:59");
}

TEST_F(WorldPomodoroTest, OneBedStandsInTheCornerWhileAGooseSleeps) {
    // The first is the app's own; test_effect_registration.mm adds more.
    const EffectRegistration* bed = nullptr;
    for (const auto& reg : EffectGetRegistrations()) {
        if (!bed && reg.type == EffectTypePomodoroBed) bed = &reg;
    }
    ASSERT_NE(bed, nullptr);
    const Vector2 corner{1920 - 150, 1080 - 100};
    EXPECT_TRUE(bed->getPositions().empty());

    AddGoose({1000, 950});
    for (int i : {0, 1}) GooseAt(i)->pos = corner;
    Frame();
    ASSERT_TRUE(GooseAt(0)->isResting && GooseAt(1)->isResting);
    ASSERT_FALSE(bed->getPositions().empty());
    EXPECT_EQ(bed->getPositions().size(), 1u);
    EXPECT_EQ(bed->getPositions()[0].x, corner.x);
    EXPECT_EQ(bed->getPositions()[0].y, corner.y);
    EXPECT_TRUE(bed->existsAt(corner));
    EXPECT_FALSE(bed->existsAt({10, 10}));

    // Its window gets the picture, and the size of it.
    CGImageRef picture = (CGImageRef)Pomodoro_GetBedInfo().bedImage;
    ASSERT_NE(picture, nullptr);
    const float larger = std::max(CGImageGetWidth(picture), CGImageGetHeight(picture));
    EXPECT_FLOAT_EQ(bed->getRadius(corner), larger * 0.5f);
    BedWindowDouble* window = [BedWindowDouble new];
    bed->configureWindow((EffectWindow*)window, {10, 10});
    EXPECT_EQ(window.cgImage, nullptr);
    bed->configureWindow((EffectWindow*)window, corner);
    EXPECT_EQ(window.cgImage, (void*)picture);

    g_config.behaviors.systems.pomodoro = false;
    Frame();
    EXPECT_TRUE(bed->getPositions().empty());
    EXPECT_FALSE(bed->existsAt(corner));
}
