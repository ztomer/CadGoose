// goose_behaviors_wander.cpp
// Wander behavior logic
#include "goose.h"
#include "goose_activity.h"
#include "random_util.h"
#include "world.h"
#include "config.h"
#include "goose_math.h"
#include "assets.h"
#include "goose_behaviors.h"
#include "actor.h"
#include "actor_dropped_item.h"
#include "log.h"
#include <cmath>
#include <cstdio>

// C-fix: Count fetching geese from precomputed cache (no vector rebuild).
extern int GooseSeparationCache_CountFetching();

static constexpr float kMinDt = 0.016f;

CursorAction handleChaseCursor(Goose& g, double time, const CursorState& cursor, int w, int h) {

    if (g_world.cursorGrabberId != -1 && g_world.cursorGrabberId != g.id) {
        g.state = GooseState::WANDER;
        g.PickNewTarget(w, h);
        return {};
    }

    if (!cursor.hasPos()) {
        g.state = GooseState::WANDER;
        g.PickNewTarget(w, h);
        return {};
    }

    double chaseDuration = time - g.chaseStartTime;
    if (chaseDuration > g_config.item.fetchCooldown * 2.0f) {
        DebugLog("[CHASE] t=%.1f g%d: chase timeout (%.1fs)\n", time, g.id, chaseDuration);
        g.state = GooseState::WANDER;
        g.PickNewTarget(w, h);
        return {};
    }

    g.target = cursor.position;

    Vector2 btPoint = g.GetBeakTipDevice();
    float catchThreshold = std::max(WorldCoord::Scale(22.0f), 15.0f);
    float dist = Vector2::Distance(btPoint, g.target);
    Vector2 bodyDev = WorldCoord::RigBody(g).toVector2();
    Vector2 neckDev = WorldCoord::RigNeckHead(g).toVector2();
    DebugLog("[CHASE] t=%.1f g%d: dir=%.0f body=(%.0f,%.0f) neck=(%.0f,%.0f) beak=(%.0f,%.0f) cursor=(%.0f,%.0f) dist=%.1f thr=%.1f grab=%d\n",
            time, g.id, g.dir, bodyDev.x, bodyDev.y, neckDev.x, neckDev.y,
            btPoint.x, btPoint.y, g.target.x, g.target.y, dist, catchThreshold, g_world.cursorGrabberId);
    if (dist < catchThreshold) {
        if (g_world.cursorGrabberId == -1) {
            g.StartSnatch(time, g.target);
        } else {
            g.state = GooseState::WANDER;
            g.PickNewTarget(w, h);
        }
    }
    return {};
}

void handleWander(Goose& g, double time, const CursorState& cursor, int w, int h) {

    bool chased = false;

    // A held goose stands on its target, so it is here at every frame.
    const bool held = Goose_IsHeld(g);
    bool canChase = (g_world.cursorGrabberId == -1) && !held;
    bool chaseEnabled = g.cursorChaseEnabled;
    bool cursorValid = cursor.hasPos();
    if (canChase && chaseEnabled && cursorValid) {
        int totalChance = g_config.cursor.chaseChance + g.attackMouseBias;
        int roll = rng_util::RandRange(100);
        DebugLog("[WALKER] t=%.1f g%d: grab=-%d ena=%d valid=%d chance=%d roll=%d\n",
                time, g.id, g_world.cursorGrabberId, chaseEnabled, cursorValid, totalChance, roll);
        if (totalChance > 100) totalChance = 100;
        if (roll < totalChance) {
            g.state = GooseState::CHASE_CURSOR;
            g.chaseStartTime = time;
            g.target = cursor.position;
            extern void triggerHonk(Goose& g, double time, double cd, double& lastBucket);
            triggerHonk(g, time, g_config.honk.chaseCooldown, g.honkState.lastChase);
            chased = true;
        }
    }

    if (!chased) {
        bool canFetch = (time - g.lastDropTime) > (g_config.item.fetchCooldown + g.randomOffset) && !held;
        DebugLog("[FETCH] t=%.1f g%d: lastDrop=%.1f cooldown=%.1f canFetch=%d held=%d\n",
                time, g.id, g.lastDropTime, g_config.item.fetchCooldown, canFetch, held);

        int memeProb = g_config.general.memesEnabled ? g.memeFetchBias : 0;
        int noteProb = g.noteFetchBias;
        int totalBias = memeProb + noteProb;
        int trigger = g_config.item.fetchBaseChance + totalBias;
        if (trigger > g_config.item.maxFetchBias) trigger = g_config.item.maxFetchBias;

        int fetchCount = 0;
        // C-fix: Read fetching count from the precomputed flat cache populated
        // by GooseSeparationCache_Update at the start of each tick batch.
        // Avoids rebuilding a vector<Goose*> on every wander decision.
        fetchCount = GooseSeparationCache_CountFetching();

        int fetchRoll = rng_util::RandRange(100);
        DebugLog("[FETCH] t=%.1f g%d: trigger=%d roll=%d fetchCount=%d maxGeese=%d\n",
                time, g.id, trigger, fetchRoll, fetchCount, g_config.item.maxFetchGeese);

        if (canFetch && fetchCount < g_config.item.maxFetchGeese && fetchRoll < trigger) {
            FetchType fetchType = FetchType::Text;
            if (g_config.general.memesEnabled && totalBias > 0) {
                int memeShare = memeProb * 100 / (totalBias + 1);
                fetchType = (rng_util::RandRange(100) < memeShare) ? FetchType::Meme : FetchType::Text;
            }
            DebugLog("[FETCH] t=%.1f g%d: TRIGGERED fetch type=%s\n", time, g.id, fetchType == FetchType::Meme ? "MEME" : "TEXT");
            g.ForceFetch(fetchType, w, h, time);
        } else {
            if (!canFetch) DebugLog("[FETCH] g%d: skipped (cooldown, lastDrop=%.1f)\n", g.id, g.lastDropTime);
            else if (fetchCount >= g_config.item.maxFetchGeese) DebugLog("[FETCH] g%d: skipped (max geese fetching=%d)\n", g.id, fetchCount);
            else if (fetchRoll >= trigger) DebugLog("[FETCH] g%d: skipped (roll=%d >= trigger=%d)\n", g.id, fetchRoll, trigger);
            g.PickNewTarget(w, h);

            const auto& allItems = ActorManager::Instance().getDroppedItems();
            if (g_config.general.memesEnabled && (rng_util::RandRange(100)) < g_config.item.heistChancePercent && !allItems.empty()) {
                std::vector<DroppedItemActor*> validItems;
                validItems.reserve(allItems.size());
                for (auto* a : allItems) {
                    if (a && !a->pinned()) validItems.push_back(a);
                }
                if (!validItems.empty()) {
                    auto* actor = validItems[rng_util::RandRange((int)validItems.size())];
                    const DroppedItem& item = actor->item();
                    Vector2 centerDevice = WorldCoord::ItemCenter(item).toVector2();
                    Vector2 gooseScreen = g.pos;
                    Vector2 toCenter = centerDevice - gooseScreen;
                    float len = Vector2::Length(toCenter);
                    Vector2 approachDir = (len < 1e-4f) ? Vector2{0.0f, -1.0f} : Vector2{toCenter.x / len, toCenter.y / len};
                    float halfDim = std::max(WorldCoord::ItemSize(item.data).x, WorldCoord::ItemSize(item.data).y) * 0.5f;
                    float margin = WorldCoord::Scale((float)g_config.item.heistApproachMargin);
                    Vector2 approachDevice = centerDevice - approachDir * (halfDim + margin);
                    g.target = approachDevice;
                }
            }

            if ((rng_util::RandRange(g_config.honk.wanderHonkDivisor)) == 0) {
                extern void triggerHonk(Goose& g, double time, double cd, double& lastBucket);
                triggerHonk(g, time, g_config.honk.genericCooldown, g.honkState.lastGeneric);
            }
        }
    }
}
