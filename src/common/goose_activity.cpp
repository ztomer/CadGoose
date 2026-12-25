// goose_activity.cpp
#include "goose_activity.h"

#include "behavior.h"
#include "behaviors/states/boredom_state.h"
#include "behaviors/states/jail_state.h"
#include "goose.h"

static bool IsJailed(const Goose& goose) {
    auto* jail = BehaviorStateManager::Instance().Get<JailState>(goose.id, "jail");
    return jail && jail->isJailed;
}

bool Goose_IsHeld(const Goose& goose) {
    return goose.isResting || IsJailed(goose);
}

const char* Goose_ActivityName(const Goose& goose) {
    if (IsJailed(goose)) return "In Jail";
    if (goose.isResting) return "Sleeping";
    auto* boredom = BehaviorStateManager::Instance().Get<BoredomState>(goose.id, "boredom");
    if (boredom && boredom->isLyingDown) return "Lying Down";
    if (goose.isChewing) return "Eating";
    switch (goose.state) {
        case GooseState::WANDER: return "Wandering";
        case GooseState::FETCHING: return "Fetching";
        case GooseState::RETURNING: return "Returning";
        case GooseState::CHASE_CURSOR: return "Chasing Cursor";
        case GooseState::SNATCH_CURSOR: return "Snatching Cursor";
        case GooseState::CHASE_BALL: return "Chasing Ball";
    }
    return "Unknown";
}
