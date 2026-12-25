// behavior_ball.mm
// Ball behavior — thin wrapper that creates BallActor and delegates to it.
// The actual ball logic lives in actor_ball.mm (Actor, not Behavior).

#include "behavior.h"
#include "behaviors/states/ball_state.h"
#include "goose.h"
#include "goose_activity.h"
#include "config.h"
#include "world.h"
#include "actor.h"
#include "actor_ball.h"
#include "cursor_io.h"
#include <cmath>

// The one ball: it lies in the actor list, which moves it once a frame.
static BallActor* FindBall() {
    return static_cast<BallActor*>(ActorManager::Instance().findByType(ActorType::Ball));
}

// A ball stops about two seconds after a kick; only one that is kicked on and on
// takes a goose to this.
static constexpr double kBallChaseSeconds = 8.0;

// The target stays where the ball was last, so the goose walks up to it.
static void EndChase(Goose* goose) {
    if (goose->state == GooseState::CHASE_BALL) goose->state = GooseState::WANDER;
}

static void init(BehaviorContext& ctx) {
    (void)ctx;
    // A second goose finds the ball where it lies.
    if (!FindBall()) ActorManager::Instance().add(new BallActor());
}

static void tick(Goose* goose, BehaviorContext& ctx, double dt, double time) {
    (void)ctx; (void)dt;
    BallActor* ball = FindBall();
    if (!ball) {
        EndChase(goose);
        return;
    }

    // Check goose kick
    float gooseFootSize = g_config.render.footSize;
    ball->onGooseKick(goose->pos, gooseFootSize, time);

    // If ball was kicked by goose, update goose target
    if (ball->wasKicked()) {
        ball->clearKickedFlag();
        EndChase(goose);
        if (goose->state == GooseState::WANDER) {
            goose->target = ball->position().toVector2();
            goose->currentSpeed = g_config.movement.baseWalkSpeed * 0.7f;
        }
    }

    // Check cursor kick
    if (g_cursorProvider) {
        CursorState cs = g_cursorProvider->Read();
        if (cs.hasPos()) {
            ball->onCursorKick(cs.position, time);

            // Kicked by the cursor: the goose runs after the ball
            if (ball->wasKicked()) {
                ball->clearKickedFlag();
                if (goose->state == GooseState::WANDER) {
                    goose->state = GooseState::CHASE_BALL;
                    goose->chaseStartTime = time;
                }
            }
        }
    }

    // The walk leaves the target alone in CHASE_BALL: it is set here only.
    if (goose->state == GooseState::CHASE_BALL) {
        goose->target = ball->position().toVector2();
        if (ball->speed <= 0.0f || time - goose->chaseStartTime > kBallChaseSeconds || Goose_IsHeld(*goose)) {
            EndChase(goose);
        }
    }
}

static void render(Goose* goose, BehaviorContext& ctx, IRenderer* irenderer) {
    // Ball renders via its own BehaviorElementWindow
    (void)goose; (void)ctx; (void)irenderer;
}

static void cleanup(BehaviorContext& ctx) {
    EndChase(ctx.goose);
    ActorManager::Instance().destroyAllOfType(ActorType::Ball);
}

static Behavior g_ballBehavior = BEHAVIOR_DEF_WORLD(
    "ball", "Ball", "Ball that goose chases and kicks. Based on BallMod by TheOrlando",
    g_config.behaviors.fun.ball, init, tick, render, cleanup, false
);

REGISTER_BEHAVIOR(g_ballBehavior);
