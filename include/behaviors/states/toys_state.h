#ifndef TOYS_STATE_H
#define TOYS_STATE_H

#include "behavior_state.h"

// When this goose last brought a toy. The toys are the ToyActors.
struct ToysState : public BehaviorState {
    double lastSpawnTime = 0;

    void Reset() override { lastSpawnTime = 0; }
};

#endif
