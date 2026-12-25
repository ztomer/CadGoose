#ifndef BEHAVIOR_MANAGER_H
#define BEHAVIOR_MANAGER_H

#include <limits>
#include <unordered_map>
#include <memory>
#include <shared_mutex>
#include <string>
#include "behavior_state.h"
#include "event_bus.h"

class BehaviorStateManager {
public:
    static BehaviorStateManager& Instance() {
        static BehaviorStateManager inst;
        return inst;
    }

    template<typename T>
    T* GetOrCreate(int gooseId, const char* behaviorId) {
        uint64_t key = MakeKey(gooseId, behaviorId);
        std::unique_lock<std::shared_mutex> lock(mutex_);

        auto it = states.find(key);
        if (it != states.end()) {
            T* ptr = dynamic_cast<T*>(it->second.get());
            if (ptr) return ptr;
            states.erase(it);
        }
        auto state = std::make_unique<T>();
        T* ptr = state.get();
        states[key] = std::move(state);
        return ptr;
    }

    template<typename T>
    T* Get(int gooseId, const char* behaviorId) {
        uint64_t key = MakeKey(gooseId, behaviorId);
        std::shared_lock<std::shared_mutex> lock(mutex_);

        auto it = states.find(key);
        if (it != states.end()) {
            return dynamic_cast<T*>(it->second.get());
        }
        return nullptr;
    }

    // The state of a thing that exists once on the desktop, however many geese
    // there are (Behavior::world). It outlives every goose; it goes when the
    // behavior is switched off.
    template<typename T>
    T* GetOrCreateWorld(const char* behaviorId) { return GetOrCreate<T>(kWorldId, behaviorId); }

    template<typename T>
    T* GetWorld(const char* behaviorId) { return Get<T>(kWorldId, behaviorId); }

    void RemoveWorld(const char* behaviorId) {
        std::unique_lock<std::shared_mutex> lock(mutex_);
        states.erase(MakeKey(kWorldId, behaviorId));
    }

    bool Has(int gooseId, const char* behaviorId) {
        return Get<BehaviorState>(gooseId, behaviorId) != nullptr;
    }

    void RemoveForGoose(int gooseId) {
        std::unique_lock<std::shared_mutex> lock(mutex_);

        for (auto it = states.begin(); it != states.end(); ) {
            int storedId = static_cast<int>(it->first >> 32);
            if (storedId == gooseId) {
                it = states.erase(it);
            } else {
                ++it;
            }
        }
    }

    void ClearAll() {
        std::unique_lock<std::shared_mutex> lock(mutex_);
        states.clear();
    }

    size_t GetStateCount() const {
        std::shared_lock<std::shared_mutex> lock(mutex_);
        return states.size();
    }

private:
    static constexpr int kWorldId = std::numeric_limits<int>::min();  // no goose's id

    // States hold EventSubscriptions, so the bus must outlive them: made first,
    // it is destroyed last.
    BehaviorStateManager() { EventBus::Instance(); }

    // B-fix: FNV-1a on raw char* — no std::string allocation, same 64-bit key space.
    static uint64_t MakeKey(int gooseId, const char* behaviorId) {
        // FNV-1a 32-bit hash of the behavior ID string
        uint32_t hash = 2166136261u;
        for (const char* p = behaviorId; *p; ++p) {
            hash ^= static_cast<uint8_t>(*p);
            hash *= 16777619u;
        }
        return (static_cast<uint64_t>(gooseId) << 32) | hash;
    }

    mutable std::shared_mutex mutex_;
    std::unordered_map<uint64_t, std::unique_ptr<BehaviorState>> states;
};


#endif
