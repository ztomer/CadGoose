// ===========================
// behavior_pomodoro.cpp
// Pomodoro Timer Behavior
// Work for 25 minutes, break for 5, long break after 4 sessions
// ===========================
#include "behavior.h"
#include "behaviors/states/pomodoro_state.h"
#include "event_bus.h"
#include "pomodoro_bed.h"
#include "actor.h"
#include "goose.h"
#include "../goose_behaviors.h"
#include "config.h"
#include "world.h"
#include "assets.h"
#include "renderer_interface.h"
#ifdef __APPLE__
#include "cg_renderer.h"
#endif
#include <cmath>

// --- Timing and layout constants ---
static constexpr float kDefaultWorkMinutes = 25.0f;
static constexpr float kSecondsPerMinute = 60.0f;
static constexpr float kBedMarginX = 150.0f;
static constexpr float kBedMarginY = 100.0f;
static constexpr float kArrivalThreshold = 10.0f;
static constexpr float kSlowRotateInterval = 2.0f;
static constexpr float kSlowRotateAmount = 15.0f;
static constexpr float kZzzAnimInterval = 1.5f;
static constexpr float kZzzAnimFrames = 3;
static constexpr float kManicRotationSpeed = 90.0f;
static constexpr float kTimerTextWidth = 80.0f;
static constexpr float kTimerTextHeight = 20.0f;
static constexpr float kTimerTextYOffset = 60.0f;
static constexpr float kTimerTextDrawYOffset = 48.0f;
static constexpr float kTimerTextXPad = 5.0f;
static constexpr float kBedWidth = 60.0f;
static constexpr float kBedHeight = 25.0f;
static constexpr float kBedInnerPad = 4.0f;
static constexpr float kZzzXOffset = 15.0f;
static constexpr float kZzzBaseYOffset = 80.0f;
static constexpr float kZzzFloatHeight = 15.0f;
static constexpr float kZzzFontsize = 14.0f;
static constexpr float kPomoFontsize = 11.0f;
static constexpr float kBgAlpha = 0.85f;
static constexpr float kFallbackBgR = 0.3f;
static constexpr float kFallbackBgG = 0.3f;
static constexpr float kFallbackBgB = 0.3f;
static constexpr float kWorkBgR = 0.2f;
static constexpr float kWorkBgG = 0.5f;
static constexpr float kWorkBgB = 0.2f;
static constexpr float kBreakBgR = 0.6f;
static constexpr float kBreakBgG = 0.2f;
static constexpr float kBreakBgB = 0.2f;
static constexpr float kBedFallbackR = 0.4f;
static constexpr float kBedFallbackG = 0.3f;
static constexpr float kBedFallbackB = 0.2f;
static constexpr float kBedFallbackAlpha = 0.7f;
static constexpr float kBedInnerR = 0.6f;
static constexpr float kBedInnerG = 0.5f;
static constexpr float kBedInnerB = 0.4f;
static constexpr float kBedInnerAlpha = 0.8f;
static constexpr float kZzzFallbackR = 0.9f;
static constexpr float kZzzFallbackG = 0.9f;
static constexpr float kZzzFallbackB = 1.0f;
static constexpr float kZzzAlphaFadeStart = 0.5f;
static constexpr float kAngleNormalizeHalf = 180.0f;
static constexpr float kAngleFull = 360.0f;
static constexpr float kDirTurnSpeed = 5.0f;
static constexpr float kWalkSpeedMultiplier = 1.0f;

#ifdef __APPLE__
static CGImageRef s_bedImage = nullptr;
static CGImageRef s_zzzImages[3] = {nullptr, nullptr, nullptr};
#else
static void* s_bedImage = nullptr;
static void* s_zzzImages[3] = {nullptr, nullptr, nullptr};
#endif

// The one bed: bottom-right corner with a fixed margin. Worked out when asked,
// never kept: at init() the renderer hasn't always assigned
// g_world.screenWidth/Height yet, and a screen can change its size.
static Vector2 ComputeBedPosition() {
    float w = (float)g_world.screenWidth;
    float h = (float)g_world.screenHeight;
    if (w <= 0 || h <= 0) return {-1.0f, -1.0f};
    return { w - kBedMarginX, h - kBedMarginY };
}

// Exposed for EffectWindowManager: the bed shows while a goose sleeps in it.
PomodoroBedInfo Pomodoro_GetBedInfo() {
    bool visible = false;
    for (const Goose* goose : ActorManager::Instance().getGeese()) {
        auto* state = BehaviorStateManager::Instance().Get<PomodoroState>(goose->id, "pomodoro");
        if (state && state->isSleeping) visible = true;
    }
    return {ComputeBedPosition(), visible, (void*)s_bedImage};
}

// The person's timer. It starts with the first goose, and ends with the switch
// or with Clear Geese (AppActions_ClearGeese).
static PomodoroWorldState& Timer(double now) {
    auto* timer = BehaviorStateManager::Instance().GetOrCreateWorld<PomodoroWorldState>("pomodoro");
    if (!timer->started) {
        timer->started = true;
        timer->phaseStartTime = now;
    }
    return *timer;
}

static void init(BehaviorContext& ctx) {
    auto* state = BehaviorStateManager::Instance().GetOrCreate<PomodoroState>(ctx.goose->id, "pomodoro");
    state->Reset();
    Timer(ctx.time);

#ifdef __APPLE__
    if (!s_bedImage) {
        s_bedImage = g_assets.GetBehaviorImage("Assets/Items/Bed/bed.png");
        s_zzzImages[0] = g_assets.GetBehaviorImage("Assets/Items/Bed/z1.png");
        s_zzzImages[1] = g_assets.GetBehaviorImage("Assets/Items/Bed/z2.png");
        s_zzzImages[2] = g_assets.GetBehaviorImage("Assets/Items/Bed/z3.png");
    }
#endif
}

static double GetPhaseDuration(PomodoroPhase phase) {
    const auto& cfg = g_config.behaviors.pomodoro;
    switch (phase) {
        case PomodoroPhase::Work: return cfg.workMinutes * kSecondsPerMinute;
        case PomodoroPhase::Break: return cfg.breakMinutes * kSecondsPerMinute;
        case PomodoroPhase::LongBreak: return cfg.longBreakMinutes * kSecondsPerMinute;
    }
    return kDefaultWorkMinutes * kSecondsPerMinute;
}

// The first goose to tick after the end of a phase starts the next one for all.
static void AdvancePhase(PomodoroWorldState& timer, int gooseId, double time) {
    if (time - timer.phaseStartTime < GetPhaseDuration(timer.phase)) return;

    const auto& cfg = g_config.behaviors.pomodoro;
    if (timer.phase == PomodoroPhase::Work) {
        timer.completedSessions++;
        if (timer.completedSessions >= cfg.sessionsBeforeLongBreak) {
            timer.phase = PomodoroPhase::LongBreak;
            timer.completedSessions = 0;
        } else {
            timer.phase = PomodoroPhase::Break;
        }
        timer.isAggressive = cfg.enableAggressiveMode;
    } else {
        timer.phase = PomodoroPhase::Work;
        timer.isAggressive = false;
    }
    timer.phaseStartTime = time;
    EventBus::Instance().Publish(PomodoroPhaseChangedEvent{gooseId, static_cast<int>(timer.phase), time});
}

static void tick(Goose* goose, BehaviorContext& ctx, double dt, double time) {
    auto* state = BehaviorStateManager::Instance().GetOrCreate<PomodoroState>(goose->id, "pomodoro");
    const auto& cfg = g_config.behaviors.pomodoro;

    if (!g_config.behaviors.systems.pomodoro) {
        goose->isResting = false;
        state->isSleeping = false;
        if (state->accumulatedRotation > 0) {
            goose->dir -= state->accumulatedRotation;
            state->accumulatedRotation = 0;
        }
        if (state->speedMultiplierApplied) {
            goose->currentSpeed = g_config.movement.baseWalkSpeed;
            state->speedMultiplierApplied = false;
        }
        return;
    }

    PomodoroWorldState& timer = Timer(time);
    AdvancePhase(timer, goose->id, time);
    if (timer.phase != PomodoroPhase::Work) state->isSleeping = false;

    if (timer.phase == PomodoroPhase::Work) {
        if (goose->state == GooseState::FETCHING || goose->state == GooseState::RETURNING) {
            DropHeldItem(*goose, time, g_world.screenWidth, g_world.screenHeight);
            goose->state = GooseState::WANDER;
        }
        goose->forceItemFetch = FetchType::Random;

        if (!state->isSleeping) {
            const Vector2 bed = ComputeBedPosition();
            float distToBed = Vector2::Distance(goose->pos, bed);
            float arrivalThreshold = kArrivalThreshold;

            if (distToBed > arrivalThreshold) {
                goose->isResting = false;
                Vector2 toBed = bed - goose->pos;
                Vector2 dir = Vector2::Normalize(toBed);
                float walkSpeed = g_config.movement.baseWalkSpeed;
                goose->vel = dir * walkSpeed;
                goose->target = bed;
                goose->currentSpeed = walkSpeed;

                float targetAngle = std::atan2(dir.y, dir.x) * RAD_TO_DEG;
                float angleDiff = targetAngle - goose->dir;
                while (angleDiff > kAngleNormalizeHalf) angleDiff -= kAngleFull;
                while (angleDiff < -kAngleNormalizeHalf) angleDiff += kAngleFull;
                goose->dir += angleDiff * kDirTurnSpeed * (float)dt;
            } else {
                state->isSleeping = true;
                goose->isResting = true;
                goose->vel = {0, 0};
                goose->target = goose->pos;
            }
        } else {
            goose->isResting = true;
            goose->vel = {0, 0};
            goose->target = goose->pos;

            state->slowRotateTimer += dt;
            if (state->slowRotateTimer > kSlowRotateInterval) {
                state->slowRotateDir = -state->slowRotateDir;
                state->slowRotateTimer = 0;
            }
            float slowRotateAmount = kSlowRotateAmount * (float)dt * (float)state->slowRotateDir;
            goose->dir += slowRotateAmount;
            state->accumulatedRotation += slowRotateAmount;

            state->zzzAnimTime += dt;
            if (state->zzzAnimTime > kZzzAnimInterval) {
                state->zzzAnimTime = 0;
                state->zzzFrame = (state->zzzFrame + 1) % (int)kZzzAnimFrames;
            }
        }

        if (state->accumulatedRotation > 0 && !state->isSleeping) {
            goose->dir -= state->accumulatedRotation;
            state->accumulatedRotation = 0;
        }
        if (state->speedMultiplierApplied) {
            goose->currentSpeed = 0.0f;
            state->speedMultiplierApplied = false;
        }
    } else if (timer.isAggressive && (timer.phase == PomodoroPhase::Break || timer.phase == PomodoroPhase::LongBreak)) {
        goose->isResting = false;
        float rotationAmount = kManicRotationSpeed * (float)dt;
        goose->dir += rotationAmount;
        state->accumulatedRotation += rotationAmount;

        if (time - state->lastHonkTime >= cfg.aggressiveHonkInterval) {
            goose->onHonk();
            state->lastHonkTime = time;
        }

        if (!state->speedMultiplierApplied) {
            goose->currentSpeed = g_config.movement.baseRunSpeed * cfg.aggressiveSpeedMultiplier;
            state->speedMultiplierApplied = true;
        }
    } else {
        goose->isResting = false;
        if (state->accumulatedRotation > 0) {
            goose->dir -= state->accumulatedRotation;
            state->accumulatedRotation = 0;
        }
        if (state->speedMultiplierApplied) {
            goose->currentSpeed = g_config.movement.baseWalkSpeed;
            state->speedMultiplierApplied = false;
        }
    }
}

static void cleanupPomoFont(BehaviorContext&) {
    s_bedImage = nullptr;
    for (int i = 0; i < 3; i++) {
        s_zzzImages[i] = nullptr;
    }
}

static void render(Goose* goose, BehaviorContext& ctx, IRenderer* irenderer) {
    if (!irenderer) return;

    auto* state = BehaviorStateManager::Instance().Get<PomodoroState>(goose->id, "pomodoro");
    const auto* timer = BehaviorStateManager::Instance().GetWorld<PomodoroWorldState>("pomodoro");
    if (!state || !timer) return;

    IRenderer& renderer = *irenderer;

    double elapsed = ctx.time - timer->phaseStartTime;
    double remaining = GetPhaseDuration(timer->phase) - elapsed;
    int minutes = (int)(remaining / kSecondsPerMinute);
    int seconds = (int)fmod(remaining, kSecondsPerMinute);

    const char* phaseLabel = "R";
    float bgR = kFallbackBgR, bgG = kFallbackBgG, bgB = kFallbackBgB;

    switch (timer->phase) {
        case PomodoroPhase::Work:
            phaseLabel = "R";
            bgR = kWorkBgR; bgG = kWorkBgG; bgB = kWorkBgB;
            break;
        case PomodoroPhase::Break:
            phaseLabel = timer->isAggressive ? "ATK!" : "B";
            bgR = kBreakBgR; bgG = kBreakBgG; bgB = kBreakBgB;
            break;
        case PomodoroPhase::LongBreak:
            phaseLabel = timer->isAggressive ? "ATK!" : "LB";
            bgR = kBreakBgR; bgG = kBreakBgG; bgB = kBreakBgB;
            break;
    }

    char timerText[32];
    snprintf(timerText, sizeof(timerText), "%s %02d:%02d", phaseLabel, minutes, seconds);

    Vector2 headPos = goose->rig.neckHead;
    float textWidth = kTimerTextWidth;
    float textHeight = kTimerTextHeight;

    renderer.SaveState();
    renderer.DrawRoundedRect({headPos.x - textWidth/2, headPos.y - kTimerTextYOffset, textWidth, textHeight},
                             8.0f,
                             RenderColor{bgR, bgG, bgB, kBgAlpha});
    // Subtle highlight for liquid glass effect
    renderer.DrawRoundedRect({headPos.x - textWidth/2 + 1.0f, headPos.y - kTimerTextYOffset + 1.0f,
                              textWidth - 2.0f, textHeight * 0.5f},
                             6.0f,
                             RenderColor{1.0f, 1.0f, 1.0f, 0.06f});

    {
        float measured = renderer.MeasureText(timerText, kPomoFontsize);
        float textX = headPos.x - measured / 2.0f;
        renderer.DrawText(timerText, {textX, headPos.y - kTimerTextDrawYOffset}, RenderColor::White(), kPomoFontsize);
    }

    if (state->isSleeping) {
        // Bed now renders via independent EffectWindow
        const char* zzzStr;
        switch (state->zzzFrame) {
            case 0: zzzStr = "Z"; break;
            case 1: zzzStr = "z"; break;
            default: zzzStr = "."; break;
        }

        float zzzX = headPos.x + kZzzXOffset;
        float zzzY = headPos.y - kZzzBaseYOffset - (float)(state->zzzAnimTime / kZzzAnimInterval) * kZzzFloatHeight;
        float zzzAlpha = 1.0f - (float)(state->zzzAnimTime / kZzzAnimInterval) * kZzzAlphaFadeStart;

        void* zzzImg = (void*)s_zzzImages[state->zzzFrame];
        float imgW = 0, imgH = 0;
        if (zzzImg && renderer.GetImageSize(zzzImg, &imgW, &imgH) && imgW > 0) {
            renderer.SetAlpha(zzzAlpha);
            renderer.SaveState();
            renderer.Translate(zzzX, zzzY);
            renderer.Scale(1.0f, -1.0f);
            renderer.DrawImage(zzzImg, RenderRect{-imgW/2, -imgH/2, imgW, imgH});
            renderer.RestoreState();
        } else {
            renderer.DrawText(zzzStr, {zzzX, zzzY},
                              RenderColor{kZzzFallbackR, kZzzFallbackG, kZzzFallbackB, zzzAlpha},
                              kZzzFontsize);
        }
    }

    renderer.RestoreState();
}

static Behavior g_pomodoroBehavior = BEHAVIOR_DEF_WORLD(
    "pomodoro", "Pomodoro", "Pomodoro timer: goose rests during work, goes wild during break",
    g_config.behaviors.systems.pomodoro, init, tick, render, cleanupPomoFont, false
);

REGISTER_BEHAVIOR(g_pomodoroBehavior);
