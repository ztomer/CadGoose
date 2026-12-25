#ifndef ANGER_STATE_H
#define ANGER_STATE_H

#include "behavior_state.h"
#include "event_bus.h"

struct AngerState : public BehaviorState {
    float angerLevel = 0.0f;
    double lastAngerIncrease = 0;
    double lastPunchTime = 0;
    bool isPunching = false;
    Vector2 goosePos{0, 0}; // where the goose was at its last tick
    EventSubscription honkSub;
    EventSubscription cursorSub;

    void Reset() override {
        angerLevel = 0.0f;
        lastAngerIncrease = 0;
        lastPunchTime = 0;
        isPunching = false;
        goosePos = {0, 0};
        honkSub.Reset();
        cursorSub.Reset();
    }
};

#endif
