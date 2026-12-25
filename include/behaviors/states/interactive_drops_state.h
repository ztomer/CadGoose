#ifndef INTERACTIVE_DROPS_STATE_H
#define INTERACTIVE_DROPS_STATE_H

#include "behavior_state.h"

// When this goose dropped its last flower. The flowers are the FlowerActors.
struct InteractiveDropsState : public BehaviorState {
    double lastDropTime = 0;

    void Reset() override { lastDropTime = 0; }
};

#endif
