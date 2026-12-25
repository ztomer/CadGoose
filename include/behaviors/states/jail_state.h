#ifndef JAIL_STATE_H
#define JAIL_STATE_H

#include "behavior_state.h"

// Of one goose: whether it sits in a jail, which other behaviors ask and whose
// change is an event of that goose.
struct JailState : public BehaviorState {
    bool isJailed = false;

    void Reset() override {
        isJailed = false;
    }
};

// Of the desktop: the lock and the keys. The jails are the JailActors.
struct JailWorldState : public BehaviorState {
    bool locked = false;
    bool setKeyDown = false;
    bool lockKeyDown = false;
};

#endif
