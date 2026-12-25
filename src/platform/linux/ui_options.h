#pragma once
// Which settings the Linux panel draws a control for. The panel makes one per
// setting of a section, and a setting whose last reader is a stub on Linux
// (linux_stubs.cpp: keys, the mouse button, what a behavior draws) would be a
// control that does nothing. The settings themselves stay, for the Mac.
#include <algorithm>
#include <array>
#include <string_view>

inline constexpr std::array<std::string_view, 26> kNoEffectOnLinux = {
    // drawn on the Mac only
    "ball_enabled", "hats_enabled", "rainbow_enabled", "autumn_leaves_enabled", "peeking_enabled",
    "nametag_enabled", "health_enabled", "presence_enabled", "visible_enabled",
    "interactive_drops_flower_grow_time",
    // need a key or the mouse button
    "breadcrumbs_enabled", "honcker_enabled", "jail_enabled", "portals_enabled", "drag_enabled",
    "honcker_hotkey", "jail_hotkey_o", "jail_hotkey_p", "portal_hotkey_1", "portal_hotkey_2",
    "portal_hotkey_0", "breadcrumbs_hotkey",
    // one sound switch and one look on Linux
    "audio_muted", "appearance_mode", "light_theme_role", "dark_theme_role",
};

inline bool LinuxPanel_Shows(std::string_view key) {
    return std::ranges::find(kNoEffectOnLinux, key) == kNoEffectOnLinux.end();
}
