#ifndef BREADCRUMB_STATE_H
#define BREADCRUMB_STATE_H

#include "behavior_state.h"

// The key that drops crumbs, once for the desktop. The crumbs themselves are
// the BreadcrumbActors in the actor list.
struct BreadCrumbState : public BehaviorState {
    bool wasKeyDown = false;
    double lastKeyCheck = 0;

    void Reset() override {
        wasKeyDown = false;
        lastKeyCheck = 0;
    }
};

#endif
