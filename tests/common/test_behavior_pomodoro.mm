#import "test_behavior_pomodoro_fixture.h"

#include <memory>

#include "actor.h"
#include "actor_dropped_item.h"
#include "cursor_io.h"
#include "goose_behaviors.h"

TEST_F(BehaviorPomodoroTest, InitCreatesStateAndBedPosition) {
    auto* b = BehaviorRegistry::Instance().Get("pomodoro");
    ASSERT_NE(b, nullptr);
    b->init(ctx);

    auto* state = BehaviorStateManager::Instance().Get<PomodoroState>(1, "pomodoro");
    ASSERT_NE(state, nullptr);
    EXPECT_EQ(state->bedPosition.x, 1770);
    EXPECT_EQ(state->bedPosition.y, 980);
    EXPECT_EQ(state->phase, PomodoroPhase::Work);
    EXPECT_EQ(state->phaseStartTime, 0);
}

TEST_F(BehaviorPomodoroTest, InitNoScreenDims) {
    g_world.screenWidth = 0;
    g_world.screenHeight = 0;
    auto* b = BehaviorRegistry::Instance().Get("pomodoro");
    ASSERT_NE(b, nullptr);
    b->init(ctx);

    auto* state = BehaviorStateManager::Instance().Get<PomodoroState>(1, "pomodoro");
    ASSERT_NE(state, nullptr);
    EXPECT_EQ(state->bedPosition.x, -1);
    EXPECT_EQ(state->bedPosition.y, -1);
}

TEST_F(BehaviorPomodoroTest, DisabledBehaviorResetsState) {
    auto* b = BehaviorRegistry::Instance().Get("pomodoro");
    ASSERT_NE(b, nullptr);
    b->init(ctx);

    auto* state = BehaviorStateManager::Instance().Get<PomodoroState>(1, "pomodoro");
    ASSERT_NE(state, nullptr);

    g_config.behaviors.systems.pomodoro = false;
    goose->isResting = true;
    state->accumulatedRotation = 90;
    state->speedMultiplierApplied = true;
    goose->currentSpeed = 999;

    b->tick(goose, ctx, 0.016, 1.0);

    EXPECT_FALSE(goose->isResting);
    EXPECT_FLOAT_EQ(goose->currentSpeed, g_config.movement.baseWalkSpeed);
}

TEST_F(BehaviorPomodoroTest, WorkPhaseWalksToBed) {
    auto* b = BehaviorRegistry::Instance().Get("pomodoro");
    ASSERT_NE(b, nullptr);
    b->init(ctx);

    ctx.time = 0.1;
    b->tick(goose, ctx, 0.016, 0.1);

    Vector2 expectedBed{1770, 980};
    EXPECT_FALSE(goose->isResting);
    EXPECT_FLOAT_EQ(goose->target.x, expectedBed.x);
    EXPECT_FLOAT_EQ(goose->target.y, expectedBed.y);
    EXPECT_GT(Vector2::Length(goose->vel), 0);
}

TEST_F(BehaviorPomodoroTest, WorkToBreakTransition) {
    auto* b = BehaviorRegistry::Instance().Get("pomodoro");
    ASSERT_NE(b, nullptr);
    b->init(ctx);

    int eventCount = 0;
    auto sub = EventBus::Instance().Subscribe<PomodoroPhaseChangedEvent>(
        [&](const PomodoroPhaseChangedEvent&) { ++eventCount; });

    ctx.time = 65.0;
    b->tick(goose, ctx, 0.016, 65.0);

    auto* state = BehaviorStateManager::Instance().Get<PomodoroState>(1, "pomodoro");
    ASSERT_NE(state, nullptr);
    EXPECT_EQ(state->phase, PomodoroPhase::Break);
    EXPECT_EQ(state->completedSessions, 1);
    EXPECT_TRUE(state->isAggressive);
    EXPECT_EQ(eventCount, 1);

    EventBus::Instance().Unsubscribe(sub);
}

TEST_F(BehaviorPomodoroTest, BreakToWorkTransition) {
    auto* b = BehaviorRegistry::Instance().Get("pomodoro");
    ASSERT_NE(b, nullptr);
    b->init(ctx);

    ctx.time = 65.0;
    b->tick(goose, ctx, 0.016, 65.0);

    ctx.time = 130.0;
    b->tick(goose, ctx, 0.016, 130.0);

    auto* state = BehaviorStateManager::Instance().Get<PomodoroState>(1, "pomodoro");
    ASSERT_NE(state, nullptr);
    EXPECT_EQ(state->phase, PomodoroPhase::Work);
    EXPECT_FALSE(state->isAggressive);
}

TEST_F(BehaviorPomodoroTest, SessionsReachLongBreak) {
    auto* b = BehaviorRegistry::Instance().Get("pomodoro");
    ASSERT_NE(b, nullptr);
    b->init(ctx);

    ctx.time = 65.0;
    b->tick(goose, ctx, 0.016, 65.0);

    ctx.time = 130.0;
    b->tick(goose, ctx, 0.016, 130.0);

    ctx.time = 195.0;
    b->tick(goose, ctx, 0.016, 195.0);

    auto* state = BehaviorStateManager::Instance().Get<PomodoroState>(1, "pomodoro");
    ASSERT_NE(state, nullptr);
    EXPECT_EQ(state->phase, PomodoroPhase::LongBreak);
    EXPECT_EQ(state->completedSessions, 0);
}

TEST_F(BehaviorPomodoroTest, LongBreakToWork) {
    auto* b = BehaviorRegistry::Instance().Get("pomodoro");
    ASSERT_NE(b, nullptr);
    b->init(ctx);

    ctx.time = 65.0;
    b->tick(goose, ctx, 0.016, 65.0);
    ctx.time = 130.0;
    b->tick(goose, ctx, 0.016, 130.0);
    ctx.time = 195.0;
    b->tick(goose, ctx, 0.016, 195.0);
    ctx.time = 260.0;
    b->tick(goose, ctx, 0.016, 260.0);

    auto* state = BehaviorStateManager::Instance().Get<PomodoroState>(1, "pomodoro");
    ASSERT_NE(state, nullptr);
    EXPECT_EQ(state->phase, PomodoroPhase::Work);
}

TEST_F(BehaviorPomodoroTest, AggressiveBreakRotatesAndHonks) {
    auto* b = BehaviorRegistry::Instance().Get("pomodoro");
    ASSERT_NE(b, nullptr);
    b->init(ctx);

    ctx.time = 65.0;
    b->tick(goose, ctx, 0.016, 65.0);

    auto* state = BehaviorStateManager::Instance().Get<PomodoroState>(1, "pomodoro");
    ASSERT_NE(state, nullptr);
    EXPECT_EQ(state->phase, PomodoroPhase::Break);
    EXPECT_TRUE(state->isAggressive);

    float dirBefore = goose->dir;
    EXPECT_GE(goose->honkCount, 1);

    ctx.time = 67.0;
    b->tick(goose, ctx, 2.0, 67.0);

    EXPECT_NE(goose->dir, dirBefore);
    EXPECT_GE(goose->honkCount, 2);
}

TEST_F(BehaviorPomodoroTest, SleepStateAtBed) {
    auto* b = BehaviorRegistry::Instance().Get("pomodoro");
    ASSERT_NE(b, nullptr);
    b->init(ctx);

    goose->pos = {1765, 975};

    ctx.time = 0.1;
    b->tick(goose, ctx, 0.016, 0.1);

    auto* state = BehaviorStateManager::Instance().Get<PomodoroState>(1, "pomodoro");
    ASSERT_NE(state, nullptr);
    EXPECT_TRUE(state->isSleeping);
    EXPECT_TRUE(goose->isResting);
    EXPECT_FLOAT_EQ(goose->vel.x, 0);
    EXPECT_FLOAT_EQ(goose->vel.y, 0);

    ctx.time = 2.1;
    b->tick(goose, ctx, 2.0, 2.1);

    EXPECT_GT(state->slowRotateTimer, 0);
}

TEST_F(BehaviorPomodoroTest, BedPositionUpdatesOnScreenResize) {
    auto* b = BehaviorRegistry::Instance().Get("pomodoro");
    ASSERT_NE(b, nullptr);
    b->init(ctx);

    auto* state = BehaviorStateManager::Instance().Get<PomodoroState>(1, "pomodoro");
    ASSERT_NE(state, nullptr);
    EXPECT_FLOAT_EQ(state->bedPosition.x, 1770);

    g_world.screenWidth = 2560;
    g_world.screenHeight = 1440;

    ctx.time = 0.1;
    b->tick(goose, ctx, 0.016, 0.1);

    EXPECT_FLOAT_EQ(state->bedPosition.x, 2410);
    EXPECT_FLOAT_EQ(state->bedPosition.y, 1340);
}




TEST_F(BehaviorPomodoroTest, PomodoroGetBedInfo) {
    auto* b = BehaviorRegistry::Instance().Get("pomodoro");
    ASSERT_NE(b, nullptr);
    b->init(ctx);

    PomodoroBedInfo info = Pomodoro_GetBedInfo(1);

    EXPECT_FLOAT_EQ(info.position.x, 1770);
    EXPECT_FLOAT_EQ(info.position.y, 980);
    EXPECT_FALSE(info.visible);
}

TEST_F(BehaviorPomodoroTest, PomodoroGetBedInfoNoState) {
    PomodoroBedInfo info = Pomodoro_GetBedInfo(999);
    EXPECT_FLOAT_EQ(info.position.x, 0);
    EXPECT_FLOAT_EQ(info.position.y, 0);
    EXPECT_FALSE(info.visible);
    EXPECT_EQ(info.bedImage, nullptr);
}

TEST_F(BehaviorPomodoroTest, WorkPhaseForceItemFetchNegative) {
    auto* b = BehaviorRegistry::Instance().Get("pomodoro");
    ASSERT_NE(b, nullptr);
    b->init(ctx);

    goose->forceItemFetch = static_cast<FetchType>(5);

    ctx.time = 0.1;
    b->tick(goose, ctx, 0.016, 0.1);

    EXPECT_EQ(goose->forceItemFetch, FetchType::Random);
}

TEST_F(BehaviorPomodoroTest, WorkPhaseCancelsFetchingWithHeldItem) {
    auto* b = BehaviorRegistry::Instance().Get("pomodoro");
    ASSERT_NE(b, nullptr);
    b->init(ctx);

    goose->state = GooseState::FETCHING;
    goose->heldItem = new ItemData();

    ctx.time = 0.1;
    b->tick(goose, ctx, 0.016, 0.1);

    EXPECT_EQ(goose->state, GooseState::WANDER);
    EXPECT_EQ(goose->heldItem, nullptr);
}

// The work phase sends the goose to bed; the note in its beak falls where it stands
// (CG.WORKPHASELOSES).
TEST_F(BehaviorPomodoroTest, WorkPhaseLeavesTheCarriedNoteInTheWorld) {
    auto* b = BehaviorRegistry::Instance().Get("pomodoro");
    ASSERT_NE(b, nullptr);
    for (GooseState carrying : {GooseState::FETCHING, GooseState::RETURNING}) {
        b->init(ctx);
        ActorManager::Instance().removeAllDroppedItems();
        goose->state = carrying;
        goose->heldItem = new ItemData();
        goose->heldItem->type = ItemData::TEXT;
        goose->heldItem->textContent = std::make_shared<const std::string>("remember the milk");
        goose->dragInit = true;

        ctx.time = 0.1;
        b->tick(goose, ctx, 0.016, 0.1);

        const auto& dropped = ActorManager::Instance().getDroppedItems();
        ASSERT_EQ(dropped.size(), 1u) << "the note is lost";
        ASSERT_NE(dropped.front()->item().data, nullptr);
        EXPECT_EQ(*dropped.front()->item().data->textContent, "remember the milk");
        EXPECT_EQ(goose->heldItem, nullptr);
        EXPECT_FALSE(goose->dragInit) << "the next item would swing from the old place";
        EXPECT_EQ(goose->state, GooseState::WANDER);
    }
    ActorManager::Instance().removeAllDroppedItems();
}

// The note it dropped beside its bed stays there: a sleeping goose picks nothing up,
// or it would take and drop the note again and again until the break.
TEST_F(BehaviorPomodoroTest, SleepingGooseLeavesTheNoteAlone) {
    auto* b = BehaviorRegistry::Instance().Get("pomodoro");
    ASSERT_NE(b, nullptr);
    b->init(ctx);
    ActorManager::Instance().removeAllDroppedItems();
    goose->pos = BehaviorStateManager::Instance().Get<PomodoroState>(1, "pomodoro")->bedPosition;
    goose->state = GooseState::RETURNING;
    goose->heldItem = new ItemData();
    goose->heldItem->type = ItemData::TEXT;
    b->tick(goose, ctx, 0.016, 0.1);
    b->tick(goose, ctx, 0.016, 0.2);
    ASSERT_TRUE(goose->isResting);
    ASSERT_EQ(ActorManager::Instance().getDroppedItems().size(), 1u);

    const double later = 0.2 + g_config.item.pickupCooldown + 1.0;
    tryPickupItem(*goose, later, 1920, 1080);
    EXPECT_EQ(goose->heldItem, nullptr);
    EXPECT_EQ(ActorManager::Instance().getDroppedItems().size(), 1u);

    goose->isResting = false;  // awake, the same goose takes it
    tryPickupItem(*goose, later, 1920, 1080);
    EXPECT_NE(goose->heldItem, nullptr);
    delete goose->heldItem;
    goose->heldItem = nullptr;
    ActorManager::Instance().removeAllDroppedItems();
}

// A goose that slept through the work phase stood still in the wild break: nothing
// said it no longer rests (CG.WORKPHASELOSES).
TEST_F(BehaviorPomodoroTest, SleptGooseChasesInTheAggressiveBreak) {
    auto* b = BehaviorRegistry::Instance().Get("pomodoro");
    ASSERT_NE(b, nullptr);
    b->init(ctx);
    auto* state = BehaviorStateManager::Instance().Get<PomodoroState>(1, "pomodoro");
    ASSERT_NE(state, nullptr);
    goose->pos = state->bedPosition;
    b->tick(goose, ctx, 0.016, 0.1);
    b->tick(goose, ctx, 0.016, 0.2);
    ASSERT_TRUE(goose->isResting) << "the goose never slept";

    const double breakTime = g_config.behaviors.pomodoro.workMinutes * 60.0 + 1.0;
    b->tick(goose, ctx, 0.016, breakTime);
    ASSERT_NE(state->phase, PomodoroPhase::Work);
    ASSERT_TRUE(state->isAggressive);
    EXPECT_FALSE(goose->isResting);
    const Vector2 bed = goose->pos;
    goose->target = {200, 200};
    for (int i = 1; i <= 30; ++i) goose->Update(1.0 / 60.0, breakTime + i / 60.0, 1920, 1080, CursorState{});
    EXPECT_GT(Vector2::Distance(goose->pos, bed), 10.0f) << "the goose stands still in its bed";

    // and it goes for the cursor, which a resting goose never does
    goose->attackMouseBias = 100;
    goose->cursorChaseEnabled = true;
    goose->state = GooseState::WANDER;
    goose->target = goose->pos;
    CursorState cursor;
    cursor.caps = CAP_GET_POS;
    cursor.position = {200, 200};
    goose->Update(1.0 / 60.0, breakTime + 1.0, 1920, 1080, cursor);
    EXPECT_EQ(goose->state, GooseState::CHASE_CURSOR);
}

TEST_F(BehaviorPomodoroTest, BedPositionUpdatesFromNegative) {
    g_world.screenWidth = 0;
    g_world.screenHeight = 0;
    auto* b = BehaviorRegistry::Instance().Get("pomodoro");
    ASSERT_NE(b, nullptr);
    b->init(ctx);

    auto* state = BehaviorStateManager::Instance().Get<PomodoroState>(1, "pomodoro");
    ASSERT_NE(state, nullptr);
    EXPECT_EQ(state->bedPosition.x, -1);

    g_world.screenWidth = 1920;
    g_world.screenHeight = 1080;

    ctx.time = 0.1;
    b->tick(goose, ctx, 0.016, 0.1);

    EXPECT_FLOAT_EQ(state->bedPosition.x, 1770);
}

TEST_F(BehaviorPomodoroTest, NonAggressiveBreakNoRotation) {
    g_config.behaviors.pomodoro.enableAggressiveMode = false;
    auto* b = BehaviorRegistry::Instance().Get("pomodoro");
    ASSERT_NE(b, nullptr);
    b->init(ctx);

    ctx.time = 65.0;
    b->tick(goose, ctx, 0.016, 65.0);

    auto* state = BehaviorStateManager::Instance().Get<PomodoroState>(1, "pomodoro");
    ASSERT_NE(state, nullptr);
    EXPECT_EQ(state->phase, PomodoroPhase::Break);
    EXPECT_FALSE(state->isAggressive);

    EXPECT_FALSE(goose->isResting);
}

TEST_F(BehaviorPomodoroTest, CleanupFunction) {
    auto* b = BehaviorRegistry::Instance().Get("pomodoro");
    ASSERT_NE(b, nullptr);
    b->cleanup(ctx);
}



TEST_F(BehaviorPomodoroTest, NonAggressiveBreakResetsAccumulatedRotation) {
    g_config.behaviors.pomodoro.enableAggressiveMode = false;
    auto* b = BehaviorRegistry::Instance().Get("pomodoro");
    ASSERT_NE(b, nullptr);
    b->init(ctx);

    ctx.time = 65.0;
    b->tick(goose, ctx, 0.016, 65.0);

    auto* state = BehaviorStateManager::Instance().Get<PomodoroState>(1, "pomodoro");
    ASSERT_NE(state, nullptr);
    EXPECT_EQ(state->phase, PomodoroPhase::Break);
    EXPECT_FALSE(state->isAggressive);

    state->accumulatedRotation = 90.0f;
    state->speedMultiplierApplied = true;
    float dirBefore = goose->dir;

    ctx.time = 66.0;
    b->tick(goose, ctx, 1.0, 66.0);

    EXPECT_NE(goose->dir, dirBefore);
    EXPECT_FLOAT_EQ(state->accumulatedRotation, 0);
    EXPECT_FALSE(state->speedMultiplierApplied);
    EXPECT_FLOAT_EQ(goose->currentSpeed, g_config.movement.baseWalkSpeed);
}

TEST_F(BehaviorPomodoroTest, SleepSlowRotationFlips) {
    auto* b = BehaviorRegistry::Instance().Get("pomodoro");
    ASSERT_NE(b, nullptr);
    b->init(ctx);

    goose->pos = {1765, 975};

    ctx.time = 0.1;
    b->tick(goose, ctx, 0.016, 0.1);

    auto* state = BehaviorStateManager::Instance().Get<PomodoroState>(1, "pomodoro");
    ASSERT_NE(state, nullptr);
    ASSERT_TRUE(state->isSleeping);

    float dir1 = goose->dir;
    ctx.time = 3.0;
    b->tick(goose, ctx, 2.9, 3.0);
    float dir2 = goose->dir;
    EXPECT_NE(dir1, dir2);

    ctx.time = 6.0;
    b->tick(goose, ctx, 3.0, 6.0);
    float dir3 = goose->dir;
    EXPECT_NE(dir3, dir2);
}
