// The Linux panel draws no control for a setting that does nothing there
// (CG.BOREDOMSTARTS).
#include <gtest/gtest.h>

#include <string>

#include "../../src/platform/linux/ui_options.h"
#include "config.h"

// A name the registry does not have would leave its control on the panel.
TEST(LinuxPanel, EveryHiddenSettingExists) {
    Config_Init();
    for (std::string_view key : kNoEffectOnLinux) {
        EXPECT_FALSE(LinuxPanel_Shows(key)) << key;
        EXPECT_NE(Config_FindOptionByKey(std::string(key)), nullptr) << key;
    }
}

TEST(LinuxPanel, ShowsWhatWorks) {
    for (const char* key : {"acid_enabled", "anger_enabled", "avoidance_enabled", "pomodoro_enabled",
                            "toys_enabled", "base_walk_speed", "global_scale", "audio_enabled",
                            "memes_enabled", "chase_enabled", "chase_chance", "visuals"}) {
        ASSERT_NE(Config_FindOptionByKey(key), nullptr) << key;
        EXPECT_TRUE(LinuxPanel_Shows(key)) << key;
    }
}
