#ifndef PORTAL_STATE_H
#define PORTAL_STATE_H

#include "behavior_state.h"

// Of one goose: it came out of a portal and has not left it yet.
struct PortalState : public BehaviorState {
    bool justTeleported = false;

    void Reset() override { justTeleported = false; }
};

// Of the desktop: the switch and the keys. The portals are the PortalActors.
struct PortalWorldState : public BehaviorState {
    bool on = true;
    bool toggleKeyDown = false;
    bool keyADown = false;
    bool keyBDown = false;
};

#endif
