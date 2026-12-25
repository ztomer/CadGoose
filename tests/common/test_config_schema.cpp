// Config schema versioning and the one-shot migrations it gates (ROADMAP M1.1).
//
// The class under test: a persisted setting must hold across a load. Before
// M1.1, Config_LoadAll forced audio_enabled = true on every macOS load, so a
// user's `false` never survived a restart. The repair it stood in for (files
// written by the old `false` default) is now a versioned migration that runs
// once per file: the next save stamps the current schema version.
#include <gtest/gtest.h>
#include "../test_scratch.h"
#include <cstdlib>
#include <filesystem>
#include <fstream>
#include <sstream>
#include <string>
#include <utility>
#include <vector>
#include "config.h"
#include "toml.hpp"

namespace fs = std::filesystem;

namespace {

// A private config dir for one test, restored and removed on every exit path.
class ConfigSchemaTest : public ::testing::Test {
protected:
    void SetUp() override {
        Config_Init();
        const std::string dirTemplate = TestScratchMkdtemp("schema");
        const char* dirResult = dirTemplate.empty() ? nullptr : dirTemplate.c_str();
        ASSERT_NE(dirResult, nullptr);
        m_dir = dirResult;
        m_override.emplace(m_dir);
        m_savedAudio = g_config.general.audioEnabled;
    }
    void TearDown() override {
        g_config.general.audioEnabled = m_savedAudio;
        m_override.reset();
        std::error_code ec;
        fs::remove_all(m_dir, ec);
    }
    void WriteConfig(const std::string& body) {
        std::ofstream out(m_dir / "config.toml");
        out << body;
    }
    std::string ReadConfig() {
        std::ifstream in(m_dir / "config.toml");
        std::stringstream ss;
        ss << in.rdbuf();
        return ss.str();
    }

    fs::path m_dir;
    std::optional<ScopedConfigDirOverride> m_override;
    bool m_savedAudio = true;
};

}  // namespace

TEST_F(ConfigSchemaTest, AudioDisabledHoldsAcrossLoad) {
    WriteConfig("[meta]\nschema_version = " + std::to_string(kConfigSchemaVersion) +
                "\n[General]\naudio_enabled = false\n");
    g_config.general.audioEnabled = true;
    Config_LoadAll();
    EXPECT_FALSE(g_config.general.audioEnabled);
}

TEST_F(ConfigSchemaTest, AudioDisabledSurvivesSaveAndReload) {
    g_config.general.audioEnabled = false;
    Config_SaveAll();
    g_config.general.audioEnabled = true;
    Config_LoadAll();
    EXPECT_FALSE(g_config.general.audioEnabled);
}

TEST_F(ConfigSchemaTest, SaveStampsCurrentSchemaVersion) {
    Config_SaveAll();
    auto parsed = toml::parse(m_dir / "config.toml");
    EXPECT_EQ(Config_SchemaVersionOf(parsed), kConfigSchemaVersion);
}

TEST_F(ConfigSchemaTest, UnversionedFileIsVersionOne) {
    auto tbl = toml::parse_str("[General]\nglobal_scale = 1.0\n");
    EXPECT_EQ(Config_SchemaVersionOf(tbl), 1);
}

// The old poisoned default: a version-1 file carrying audio_enabled = false is
// repaired once, and the repair is persisted by the next save so it never runs
// again for that file.
TEST_F(ConfigSchemaTest, OldSchemaAudioFalseMigratesExactlyOnce) {
    WriteConfig("[General]\naudio_enabled = false\n");
    g_config.general.audioEnabled = false;
    Config_LoadAll();
    EXPECT_TRUE(g_config.general.audioEnabled) << "v1 file: migration repairs the old default";

    Config_SaveAll();  // stamps the current version
    g_config.general.audioEnabled = false;
    Config_SaveAll();  // the user now chooses false
    g_config.general.audioEnabled = true;
    Config_LoadAll();
    EXPECT_FALSE(g_config.general.audioEnabled) << "v2 file: the user's false holds";
}

TEST_F(ConfigSchemaTest, MigrationLeavesOtherKeysAlone) {
    auto tbl = toml::parse_str("[General]\naudio_enabled = false\naudio_muted = true\n");
    auto migrated = Config_MigrateSchema(tbl);
    EXPECT_EQ(Config_SchemaVersionOf(migrated), kConfigSchemaVersion);
    EXPECT_TRUE(toml::find<bool>(migrated, "General", "audio_enabled"));
    EXPECT_TRUE(toml::find<bool>(migrated, "General", "audio_muted"));
}

TEST_F(ConfigSchemaTest, MigrationOfCurrentVersionIsIdentity) {
    auto tbl = toml::parse_str("[meta]\nschema_version = " + std::to_string(kConfigSchemaVersion) +
                               "\n[General]\naudio_enabled = false\n");
    auto migrated = Config_MigrateSchema(tbl);
    EXPECT_FALSE(toml::find<bool>(migrated, "General", "audio_enabled"));
}

// Settings this version no longer has. A file an older version wrote still
// names them (CG.BOREDOMSTARTS).
struct RetiredKey { const char* section; const char* key; };
static const RetiredKey kRetiredKeys[] = {
    {"Behavior", "boredom_enabled"},
    {"Behavior", "ai_enabled"},
    {"Behavior", "config_gui_enabled"},
    {"Behavior", "interactive_drops_puddle_lifetime"},
    {"AI", "custom_port"},
    {"General", "failsafe_hotkey"},
    {"Movement", "friction"},
    {"Movement", "max_speed"},
    {"Movement", "move_distance_threshold"},
    {"Movement", "run_speed_multiplier"},
};

TEST_F(ConfigSchemaTest, RetiredKeysLoadQuietlyAndLoseNothing) {
    // Every switch of the file is the opposite of the default, so a value the
    // load loses reads as the default again.
    std::vector<std::pair<const ConfigOption*, bool>> saved;
    toml::table root;
    for (const auto& opt : g_configRegistry) {
        if (opt.type != CFG_BOOL) continue;
        const bool value = *static_cast<bool*>(opt.ptr);
        saved.emplace_back(&opt, value);
        root[opt.section][opt.key] = !value;
    }
    ASSERT_GT(saved.size(), 20u);
    for (const auto& retired : kRetiredKeys) root[retired.section][retired.key] = true;
    root["meta"]["schema_version"] = kConfigSchemaVersion;
    WriteConfig(toml::format(toml::value(root)));

    testing::internal::CaptureStdout();
    testing::internal::CaptureStderr();
    Config_LoadAll();
    EXPECT_EQ(testing::internal::GetCapturedStdout(), "");
    EXPECT_EQ(testing::internal::GetCapturedStderr(), "");
    for (const auto& [opt, value] : saved) {
        EXPECT_EQ(*static_cast<bool*>(opt->ptr), !value) << opt->section << "." << opt->key;
    }

    Config_SaveAll();
    for (const auto& retired : kRetiredKeys) {
        EXPECT_EQ(Config_FindOptionByKey(retired.key), nullptr) << retired.key;
        EXPECT_EQ(ReadConfig().find("\n" + std::string(retired.key) + " = "), std::string::npos) << retired.key;
    }
    for (const auto& [opt, value] : saved) *static_cast<bool*>(opt->ptr) = value;
}
