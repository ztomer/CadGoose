#import "effect_window.h"
// effect_reg_pomodorobed.mm
// Registers PomodoroBed effect type with EffectWindowManager.

#import "effect_registration.h"
#import "pomodoro_bed.h"
#import <algorithm>
#import <cmath>

static std::vector<Vector2> PomodoroBed_GetPositions() {
    const auto bed = Pomodoro_GetBedInfo();
    if (!bed.visible) return {};
    return {bed.position};
}

static bool PomodoroBed_ExistsAt(const Vector2& pos) {
    const auto bed = Pomodoro_GetBedInfo();
    return bed.visible && std::abs(bed.position.x - pos.x) < 1.0f && std::abs(bed.position.y - pos.y) < 1.0f;
}

static float PomodoroBed_GetRadius(const Vector2& pos) {
    CGImageRef img = (CGImageRef)Pomodoro_GetBedInfo().bedImage;
    if (!img || !PomodoroBed_ExistsAt(pos)) return 30.0f;
    return std::max((float)CGImageGetWidth(img), (float)CGImageGetHeight(img)) * 0.5f;
}

static void PomodoroBed_ConfigureWindow(EffectWindow* win, const Vector2& pos) {
    if (PomodoroBed_ExistsAt(pos)) win.cgImage = Pomodoro_GetBedInfo().bedImage;
}

static struct PomodoroBedRegistration {
    PomodoroBedRegistration() {
        EffectRegister({
            EffectTypePomodoroBed,
            PomodoroBed_GetPositions,
            PomodoroBed_GetRadius,
            PomodoroBed_ExistsAt,
            PomodoroBed_ConfigureWindow
        });
    }
} s_pomodoroBedReg;
