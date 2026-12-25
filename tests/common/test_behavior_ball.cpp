// ===========================
// test_behavior_ball.cpp
// Unit tests for Ball behavior
// ===========================
#include "behaviors/states/all.h"
#include "gtest/gtest.h"
#include <cmath>

#include "behavior.h"
#include "config.h"
#include "actor.h"
#include "cursor_io.h"
#include "goose.h"
#include "random_util.h"
#include "world.h"
#include "behaviors/states/ball_state.h"

static void ResetBallGlobals() {
}

TEST(BallBehavior, BallStateCreation) {
    auto& mgr = BehaviorStateManager::Instance();
    auto* state = mgr.GetOrCreate<BallState>(0, "ball");
    ASSERT_NE(state, nullptr);
    state->Reset();
    EXPECT_EQ(state->balls.size(), 0);
}

TEST(BallBehavior, BallPhysics_BounceOffWall) {
    auto& mgr = BehaviorStateManager::Instance();
    auto* state = mgr.GetOrCreate<BallState>(0, "ball");
    ASSERT_NE(state, nullptr);
    state->Reset();
    state->balls.resize(1);

    auto& ball = state->balls[0];
    ball.active = true;
    ball.pos = {10.0f, 50.0f};
    ball.vel = {-100.0f, 0.0f};
    ball.radius = 20.0f;

    float screenW = 800.0f;
    float screenH = 600.0f;

    ball.pos.x += ball.vel.x * 0.016f;
    if (ball.pos.x < ball.radius) {
        ball.pos.x = ball.radius;
        ball.vel.x *= -1.0f;
    }

    EXPECT_EQ(ball.pos.x, 20.0f);
    EXPECT_GE(ball.vel.x, 0.0f);
}

TEST(BallBehavior, BallGoesOffScreenRight) {
    auto& mgr = BehaviorStateManager::Instance();
    auto* state = mgr.GetOrCreate<BallState>(0, "ball");
    state->Reset();
    state->balls.resize(1);

    auto& ball = state->balls[0];
    ball.active = true;
    ball.pos = {790.0f, 50.0f};
    ball.vel = {200.0f, 0.0f};
    ball.radius = 20.0f;

    float screenW = 800.0f;
    float dt = 0.016f;

    ball.pos.x += ball.vel.x * dt;
    if (ball.pos.x > screenW - ball.radius) {
        ball.pos.x = screenW - ball.radius;
        ball.vel.x *= -1.0f;
    }

    EXPECT_EQ(ball.pos.x, screenW - ball.radius);
    EXPECT_LT(ball.vel.x, 0.0f);
}

TEST(BallBehavior, BallDistanceFromPoint) {
    Vector2 ballCenter{100.0f, 100.0f};
    Vector2 cursorPos{110.0f, 100.0f};
    float radius = 20.0f;

    float dx = cursorPos.x - ballCenter.x;
    float dy = cursorPos.y - ballCenter.y;
    float dist = std::sqrt(dx * dx + dy * dy);

    EXPECT_LT(dist, radius);
    EXPECT_TRUE(dist < radius);
}

TEST(BallBehavior, BallOutsideCursorRange) {
    Vector2 ballCenter{100.0f, 100.0f};
    Vector2 cursorPos{200.0f, 200.0f};
    float radius = 20.0f;

    float dx = cursorPos.x - ballCenter.x;
    float dy = cursorPos.y - ballCenter.y;
    float dist = std::sqrt(dx * dx + dy * dy);

    EXPECT_GT(dist, radius);
    EXPECT_FALSE(dist < radius);
}

TEST(BallBehavior, BallNormalization) {
    Vector2 vel{3.0f, 4.0f};
    float len = std::sqrt(vel.x * vel.x + vel.y * vel.y);
    EXPECT_FLOAT_EQ(len, 5.0f);

    Vector2 normalized = vel / len;
    EXPECT_FLOAT_EQ(normalized.x, 0.6f);
    EXPECT_FLOAT_EQ(normalized.y, 0.8f);

    float newLen = std::sqrt(normalized.x * normalized.x + normalized.y * normalized.y);
    EXPECT_NEAR(newLen, 1.0f, 0.001f);
}

TEST(BallBehavior, BallKickDirection) {
    Vector2 ballCenter{100.0f, 100.0f};
    Vector2 cursorPos{80.0f, 100.0f};

    Vector2 kickDir = Vector2{ballCenter.x - cursorPos.x, ballCenter.y - cursorPos.y};
    float len = Vector2::Length(kickDir);
    Vector2 normalized = kickDir / len;

    EXPECT_GT(normalized.x, 0.0f);
    EXPECT_NEAR(normalized.y, 0.0f, 0.001f);
}

// The real tick, after the walk as in Goose::tick. A cursor kick used to put the
// goose in CHASE_CURSOR with no start time, and the next frame ended it as an old
// chase (CG.GOOSEFAULTS1223).
namespace {
struct KickingCursor : ICursorProvider {
    CursorState cursor{.position = {0, 0}, .caps = CAP_GET_POS};
    CursorState Read() override { return cursor; }
    void Execute(const CursorAction&) override {}
};
}  // namespace

class BallChaseTest : public ::testing::Test {
protected:
    void SetUp() override {
        BehaviorStateManager::Instance().ClearAll();
        behavior = BehaviorRegistry::Instance().Get("ball");
        ASSERT_NE(behavior, nullptr);
        g_cursorProvider = &cursor;
        g_world.screenWidth = 1920;
        g_world.screenHeight = 1080;
        g_world.cursorGrabberId = -1;
        g_config.cursor.chaseChance = 0;
        g_config.behaviors.fun.avoidance = false;
        rng_util::Seed(1);
        goose.pos = {300, 900};
        goose.target = {300, 100};
        ctx.goose = &goose;
        ctx.world = &g_world;
        behavior->init(ctx);
        ball = ActorManager::Instance().findByType(ActorType::Ball);
        ASSERT_NE(ball, nullptr);
    }
    void TearDown() override {
        if (behavior) behavior->cleanup(ctx);
    }

    Vector2 BallPos() const { return ball->position().toVector2(); }
    float AimError() const { return Vector2::Distance(goose.target, BallPos()); }
    void Frame(double dt = 0.016) {
        time += dt;
        goose.Update(0.016, time, 1920, 1080, cursor.cursor);
        behavior->tick(&goose, ctx, 0.016, time);
        ActorManager::Instance().tickAll(g_world, 0.016, time);  // the ball: this goose is not in the list
    }
    // The cursor touches the ball from the left, so it rolls to the right.
    void Kick() {
        cursor.cursor.position = BallPos() - Vector2{10, 0};
        Frame();
    }

    Behavior* behavior = nullptr;
    KickingCursor cursor;
    Goose goose{1, "goose", 1920, 1080};
    BehaviorContext ctx{};
    Actor* ball = nullptr;
    double time = 10.0;
};

TEST_F(BallChaseTest, TheGooseRunsAfterAKickedBall) {
    Kick();
    for (int i = 0; i < 10; ++i) {
        Frame();
        ASSERT_LT(AimError(), 10.0f) << "frame " << i;  // the ball rolls on after the aim
    }
    EXPECT_GT(goose.currentSpeed, g_config.movement.baseWalkSpeed * 1.2f);
    EXPECT_NE(goose.state, GooseState::SNATCH_CURSOR);
}

TEST_F(BallChaseTest, TheChaseEndsWhereTheBallStops) {
    Kick();
    ASSERT_EQ(goose.state, GooseState::CHASE_BALL);
    int frames = 0;
    while (goose.state == GooseState::CHASE_BALL && ++frames < 400) Frame();
    EXPECT_EQ(goose.state, GooseState::WANDER);
    EXPECT_GT(frames, 20);
    Vector2 rest = BallPos();
    Frame();
    EXPECT_EQ(Vector2::Distance(BallPos(), rest), 0.0f);
    EXPECT_LT(AimError(), 1.0f);  // it still walks up to the ball
}

TEST_F(BallChaseTest, TheChaseEndsWhenTheGooseReachesTheBall) {
    Kick();
    time += 0.6;  // past the ball's own wait between two kicks
    goose.pos = BallPos();
    goose.vel = {0, 0};
    behavior->tick(&goose, ctx, 0.016, time);
    EXPECT_EQ(goose.state, GooseState::WANDER);
}

TEST_F(BallChaseTest, ABallKickedOnAndOnIsNotChasedForEver) {
    Kick();
    Frame(7.9);
    EXPECT_EQ(goose.state, GooseState::CHASE_BALL);
    Frame(0.2);
    EXPECT_EQ(goose.state, GooseState::WANDER);
}

TEST_F(BallChaseTest, AHeldGooseLeavesTheBallAlone) {
    goose.isResting = true;
    Kick();
    EXPECT_EQ(goose.state, GooseState::WANDER);

    goose.isResting = false;
    time += 0.6;
    Kick();
    ASSERT_EQ(goose.state, GooseState::CHASE_BALL);
    goose.isResting = true;
    Frame();
    EXPECT_EQ(goose.state, GooseState::WANDER);
}

// One ball for all geese: switching it off runs cleanup once, for whichever goose
// ticks first; the others end their chase in the tick that finds no ball.
TEST_F(BallChaseTest, SwitchingTheBallOffEndsTheChase) {
    Kick();
    ASSERT_EQ(goose.state, GooseState::CHASE_BALL);
    behavior->cleanup(ctx);
    EXPECT_EQ(goose.state, GooseState::WANDER);

    goose.state = GooseState::CHASE_BALL;
    behavior->tick(&goose, ctx, 0.016, time);
    EXPECT_EQ(goose.state, GooseState::WANDER);
}
