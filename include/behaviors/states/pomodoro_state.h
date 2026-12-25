#ifndef POMODORO_STATE_H
#define POMODORO_STATE_H

#include "behavior_state.h"

enum class PomodoroPhase : int {
    Work = 0,
    Break = 1,
    LongBreak = 2
};

// Of one goose: how it spends the phase.
struct PomodoroState : public BehaviorState {
    double lastHonkTime = 0;
    float accumulatedRotation = 0.0f;
    bool speedMultiplierApplied = false;

    // Sleep mode fields
    bool isSleeping = false;
    double zzzAnimTime = 0;
    int zzzFrame = 0;
    double slowRotateDir = 1.0f;
    double slowRotateTimer = 0;

    void Reset() override {
        lastHonkTime = 0;
        accumulatedRotation = 0.0f;
        speedMultiplierApplied = false;
        isSleeping = false;
        zzzAnimTime = 0;
        zzzFrame = 0;
        slowRotateDir = 1.0f;
        slowRotateTimer = 0;
    }
};

// Of the desktop: the person's work timer.
struct PomodoroWorldState : public BehaviorState {
    bool started = false;
    PomodoroPhase phase = PomodoroPhase::Work;
    double phaseStartTime = 0;
    int completedSessions = 0;
    bool isAggressive = false;
};

#endif
