#include <gtest/gtest.h>
#include <cstdlib>
#include <filesystem>
#include <fstream>
#include <map>
#include <string>
#include "config.h"
#include "app_identity.h"

namespace fs = std::filesystem;

// The settings directory of the installed app is named after its bundle id
// (ROADMAP D1.1). Before the move it was the shared
// ~/Library/Application Support/CadGoose, which the macOS successor fork also
// reads and writes: two apps, one config.toml, two schemas.
//
// No test here may setenv/unsetenv/chdir: the process environment and cwd are
// shared with every thread in the binary (ROADMAP G0.12). The resolution is
// tested through ResolveConfigDir over explicit sources, and the migration
// through explicit paths.
namespace {

// A temp dir this test owns, removed on every exit path.
struct OwnedTempDir {
    fs::path path;
    OwnedTempDir() {
        std::string tmpl = (fs::temp_directory_path() / "cadgoose-migrate-XXXXXX").string();
        path = mkdtemp(tmpl.data()) != nullptr ? fs::path(tmpl) : fs::path();
    }
    ~OwnedTempDir() {
        std::error_code ec;
        if (!path.empty()) fs::remove_all(path, ec);
    }
    OwnedTempDir(const OwnedTempDir&) = delete;
    OwnedTempDir& operator=(const OwnedTempDir&) = delete;
};

void WriteFile(const fs::path& file, const std::string& content) {
    fs::create_directories(file.parent_path());
    std::ofstream out(file);
    out << content;
}

std::string ReadFile(const fs::path& file) {
    std::ifstream in(file);
    return std::string((std::istreambuf_iterator<char>(in)), std::istreambuf_iterator<char>());
}

// Every entry below `dir`: its kind, its content or link target, and when it
// was last written. Two equal snapshots are an unchanged directory.
std::map<std::string, std::string> Snapshot(const fs::path& dir) {
    std::map<std::string, std::string> out;
    for (const auto& entry : fs::recursive_directory_iterator(dir)) {
        std::string what;
        if (entry.is_symlink()) {
            what = "link " + fs::read_symlink(entry.path()).string();
        } else {
            what = entry.is_directory() ? "dir" : "file " + ReadFile(entry.path());
            what += " " + std::to_string(static_cast<long long>(
                              entry.last_write_time().time_since_epoch().count()));
        }
        out[entry.path().lexically_relative(dir).string()] = what;
    }
    return out;
}

// One test's shared directory and this app's own, side by side.
struct TwoDirs {
    OwnedTempDir root;
    fs::path legacy = root.path / "CadGoose";
    fs::path mine = root.path / "com.desktoppad.CadGoose";

    // Nothing but the two directories: no staging directory left behind.
    bool NothingLeftBeside() const {
        for (const auto& entry : fs::directory_iterator(root.path)) {
            if (entry.path() != legacy && entry.path() != mine) return false;
        }
        return true;
    }
};

}  // namespace

TEST(ConfigMigration, ThisAppsDirectoryIsNamedAfterItsBundleId) {
    ConfigDirSources src;
    src.home = "/Users/nobody";
    src.cwd = "/nonexistent-cwd";
#if defined(__APPLE__)
    EXPECT_EQ(ResolveConfigDir(src),
              fs::path("/Users/nobody") / "Library" / "Application Support" / CADGOOSE_BUNDLE_ID);
#else
    EXPECT_EQ(ResolveConfigDir(src), fs::path("/Users/nobody") / ".config" / "desktop-goose");
#endif
}

TEST(ConfigMigration, EachBundleIdGetsItsOwnDirectory) {
    // The isolation is a property of the id, not of a hardcoded path: two apps
    // with two ids cannot land in one directory.
    ConfigDirSources src;
    src.home = "/Users/nobody";
    src.cwd = "/nonexistent-cwd";
    const fs::path mine = ResolveConfigDir(src, CADGOOSE_BUNDLE_ID);
    const fs::path theirs = ResolveConfigDir(src, "com.example.OtherGoose");
#if defined(__APPLE__)
    EXPECT_NE(mine, theirs);
    EXPECT_EQ(mine.parent_path(),
              fs::path("/Users/nobody") / "Library" / "Application Support");
    EXPECT_EQ(theirs.parent_path(), mine.parent_path());
    EXPECT_EQ(theirs.filename(), "com.example.OtherGoose");
#else
    // The Linux path is not bundle-id based; keeping the assertion here in the
    // same shape would make this file fail if it were ever built there.
    EXPECT_EQ(mine, theirs);
#endif
}

TEST(ConfigMigration, TheSharedDirectoryIsNotThisAppsDirectory) {
    // The shared directory is the one this app used to use, and the one the
    // macOS successor fork still uses. This app's own directory is not it.
    ConfigDirSources src;
    src.home = "/Users/nobody";
    src.cwd = "/nonexistent-cwd";
    const auto shared = LegacyConfigDirPath(src);
#if defined(__APPLE__)
    ASSERT_TRUE(shared.has_value());
    EXPECT_EQ(*shared,
              fs::path("/Users/nobody") / "Library" / "Application Support" / "CadGoose");
    EXPECT_NE(ResolveConfigDir(src), *shared);
#else
    EXPECT_FALSE(shared.has_value());
#endif
}

TEST(ConfigMigration, OldDirectoryPresentNewAbsentIsCopied) {
    OwnedTempDir root;
    ASSERT_FALSE(root.path.empty());
    const fs::path legacy = root.path / "CadGoose";
    const fs::path fresh = root.path / "com.desktoppad.CadGoose";
    WriteFile(legacy / "config.toml", "goose = [\"Shagoose\"]\n");
    WriteFile(legacy / "themes" / "gangland.toml", "[theme]\nname = \"gangland\"\n");

    EXPECT_EQ(MigrateLegacyConfigDir(legacy, fresh), ConfigMigrationOutcome::kMigrated);

    // The settings are in this app's own directory now...
    EXPECT_TRUE(fs::exists(fresh / "config.toml"));
    EXPECT_EQ(ReadFile(fresh / "config.toml"), "goose = [\"Shagoose\"]\n");
    EXPECT_TRUE(fs::exists(fresh / "themes" / "gangland.toml"));
    // ...and the shared directory is still there: the app that reads it needs it.
    EXPECT_TRUE(fs::exists(legacy / "config.toml"));
    EXPECT_TRUE(fs::exists(legacy / "themes" / "gangland.toml"));
}

TEST(ConfigMigration, BothPresentTouchesNothing) {
    OwnedTempDir root;
    ASSERT_FALSE(root.path.empty());
    const fs::path legacy = root.path / "CadGoose";
    const fs::path mine = root.path / "com.desktoppad.CadGoose";
    WriteFile(legacy / "config.toml", "shared\n");
    WriteFile(mine / "config.toml", "mine\n");

    EXPECT_EQ(MigrateLegacyConfigDir(legacy, mine), ConfigMigrationOutcome::kNothingToMigrate);

    // This app's own settings are untouched, and the shared ones are too.
    EXPECT_EQ(ReadFile(mine / "config.toml"), "mine\n");
    EXPECT_EQ(ReadFile(legacy / "config.toml"), "shared\n");
    // Nothing was copied in: the shared themes/ did not arrive.
    EXPECT_FALSE(fs::exists(mine / "themes"));
}

TEST(ConfigMigration, NeitherPresentDoesNothing) {
    OwnedTempDir root;
    ASSERT_FALSE(root.path.empty());
    const fs::path legacy = root.path / "CadGoose";
    const fs::path mine = root.path / "com.desktoppad.CadGoose";

    EXPECT_EQ(MigrateLegacyConfigDir(legacy, mine), ConfigMigrationOutcome::kNothingToMigrate);
    EXPECT_FALSE(fs::exists(mine));
    EXPECT_FALSE(fs::exists(legacy));
}

TEST(ConfigMigration, RunningTwiceMigratesOnce) {
    OwnedTempDir root;
    ASSERT_FALSE(root.path.empty());
    const fs::path legacy = root.path / "CadGoose";
    const fs::path mine = root.path / "com.desktoppad.CadGoose";
    WriteFile(legacy / "config.toml", "shared\n");

    EXPECT_EQ(MigrateLegacyConfigDir(legacy, mine), ConfigMigrationOutcome::kMigrated);
    WriteFile(legacy / "config.toml", "shared again\n");
    EXPECT_EQ(MigrateLegacyConfigDir(legacy, mine), ConfigMigrationOutcome::kNothingToMigrate);
    // The second run copied nothing: the first run's copy stands.
    EXPECT_EQ(ReadFile(mine / "config.toml"), "shared\n");
}

TEST(ConfigMigration, RuntimeLogsAreNotCopied) {
    // The logs are this run's output, not settings: the shared ones stay in the
    // shared directory.
    OwnedTempDir root;
    ASSERT_FALSE(root.path.empty());
    const fs::path legacy = root.path / "CadGoose";
    const fs::path mine = root.path / "com.desktoppad.CadGoose";
    WriteFile(legacy / "logs" / "session-20260101_000000.log", "noise\n");
    WriteFile(legacy / "config.toml", "shared\n");

    EXPECT_EQ(MigrateLegacyConfigDir(legacy, mine), ConfigMigrationOutcome::kMigrated);
    EXPECT_FALSE(fs::exists(mine / "logs"));
    EXPECT_TRUE(fs::exists(legacy / "logs" / "session-20260101_000000.log"));
}

TEST(ConfigMigration, ModelWeightsAreLinkedNotCopied) {
    // The weights are 633 MB on the owner's machine (measured 2026-10-22) and
    // both apps read them, so they are linked, not copied.
    OwnedTempDir root;
    ASSERT_FALSE(root.path.empty());
    const fs::path legacy = root.path / "CadGoose";
    const fs::path mine = root.path / "com.desktoppad.CadGoose";
    WriteFile(legacy / "Models" / "model.mlmodelc" / "weights.bin", "big\n");
    WriteFile(legacy / "config.toml", "shared\n");

    EXPECT_EQ(MigrateLegacyConfigDir(legacy, mine), ConfigMigrationOutcome::kMigrated);
    EXPECT_TRUE(fs::is_symlink(mine / "Models"));
    EXPECT_EQ(fs::read_symlink(mine / "Models"), legacy / "Models");
    // The weights are where they were: nothing was copied.
    EXPECT_TRUE(fs::exists(legacy / "Models" / "model.mlmodelc" / "weights.bin"));
}

// One entry that cannot be copied costs that entry, not the settings
// (CG.SETTINGSMOVEFAILS): it is left out and named.
TEST(ConfigMigration, AnEntryThatCannotBeCopiedIsLeftOutAndNamed) {
    TwoDirs d;
    ASSERT_FALSE(d.root.path.empty());
    WriteFile(d.legacy / "config.toml", "shared\n");
    WriteFile(d.legacy / "themes" / "gangland.toml", "theme\n");
    fs::create_symlink(d.root.path / "gone", d.legacy / "looks.txt");
    fs::create_symlink(d.root.path / "gone", d.legacy / "themes" / "dead.toml");
    const auto before = Snapshot(d.legacy);

    std::string said;
    EXPECT_EQ(MigrateLegacyConfigDir(d.legacy, d.mine, &said), ConfigMigrationOutcome::kMigrated);

    EXPECT_EQ(ReadFile(d.mine / "config.toml"), "shared\n");
    EXPECT_EQ(ReadFile(d.mine / "themes" / "gangland.toml"), "theme\n");
    EXPECT_NE(said.find("looks.txt"), std::string::npos) << said;
    EXPECT_NE(said.find("themes/dead.toml"), std::string::npos) << said;
    EXPECT_EQ(Snapshot(d.legacy), before);
    EXPECT_TRUE(d.NothingLeftBeside());
}

// The settings file is the one entry the move cannot do without. The move that
// failed on it says so and is tried again at the next start, although by then
// the crash logger's logs/ and an empty themes/ stand in the new directory.
TEST(ConfigMigration, AFailedMoveIsSaidAndTriedAgain) {
    TwoDirs d;
    ASSERT_FALSE(d.root.path.empty());
    WriteFile(d.legacy / "themes" / "gangland.toml", "theme\n");
    WriteFile(d.legacy / "TextMemes" / "one.txt", "meme\n");
    // A dead link, not an unreadable file: root can read any file.
    fs::create_symlink(d.root.path / "later.toml", d.legacy / "config.toml");
    const auto before = Snapshot(d.legacy);

    std::string said;
    EXPECT_EQ(MigrateLegacyConfigDir(d.legacy, d.mine, &said), ConfigMigrationOutcome::kFailed);
    EXPECT_NE(said.find("config.toml"), std::string::npos) << said;
    EXPECT_NE(said.find("next start"), std::string::npos) << said;
    EXPECT_FALSE(fs::exists(d.mine));
    EXPECT_TRUE(d.NothingLeftBeside());

    WriteFile(d.mine / "logs" / "session.log", "this run\n");
    fs::create_directories(d.mine / "themes");
    WriteFile(d.root.path / "later.toml", "shared\n");
    EXPECT_EQ(MigrateLegacyConfigDir(d.legacy, d.mine, &said), ConfigMigrationOutcome::kMigrated);
    EXPECT_EQ(ReadFile(d.mine / "config.toml"), "shared\n");
    EXPECT_EQ(ReadFile(d.mine / "themes" / "gangland.toml"), "theme\n");
    EXPECT_EQ(ReadFile(d.mine / "TextMemes" / "one.txt"), "meme\n");
    EXPECT_EQ(ReadFile(d.mine / "logs" / "session.log"), "this run\n");
    EXPECT_EQ(Snapshot(d.legacy), before);

    // ...and that was the last time.
    EXPECT_EQ(MigrateLegacyConfigDir(d.legacy, d.mine, &said),
              ConfigMigrationOutcome::kNothingToMigrate);
    EXPECT_EQ(said, "");
}

// Settings changed in this app after a failed move are this app's own: the
// shared ones are not taken any more.
TEST(ConfigMigration, OwnSettingsAfterAFailedMoveStand) {
    TwoDirs d;
    ASSERT_FALSE(d.root.path.empty());
    fs::create_directories(d.legacy);
    fs::create_symlink(d.root.path / "later.toml", d.legacy / "config.toml");
    EXPECT_EQ(MigrateLegacyConfigDir(d.legacy, d.mine), ConfigMigrationOutcome::kFailed);

    WriteFile(d.mine / "config.toml", "mine\n");
    WriteFile(d.root.path / "later.toml", "shared\n");
    EXPECT_EQ(MigrateLegacyConfigDir(d.legacy, d.mine), ConfigMigrationOutcome::kNothingToMigrate);
    EXPECT_EQ(ReadFile(d.mine / "config.toml"), "mine\n");
}

// A move into a directory in use adds what is missing and writes over nothing.
// Models/ is a link into the shared directory in the copy and may be a real
// directory here: merging the two must not reach through the link and move the
// shared weights out.
TEST(ConfigMigration, MovingIntoADirectoryInUseKeepsWhatIsThere) {
    TwoDirs d;
    ASSERT_FALSE(d.root.path.empty());
    WriteFile(d.legacy / "config.toml", "shared\n");
    WriteFile(d.legacy / "themes" / "both.toml", "shared\n");
    WriteFile(d.legacy / "themes" / "shared.toml", "shared\n");
    WriteFile(d.legacy / "Models" / "weights.bin", "big\n");
    WriteFile(d.mine / "themes" / "both.toml", "mine\n");
    WriteFile(d.mine / "Models" / "own.bin", "own\n");
    const auto before = Snapshot(d.legacy);

    EXPECT_EQ(MigrateLegacyConfigDir(d.legacy, d.mine), ConfigMigrationOutcome::kMigrated);

    EXPECT_EQ(ReadFile(d.mine / "config.toml"), "shared\n");
    EXPECT_EQ(ReadFile(d.mine / "themes" / "both.toml"), "mine\n");
    EXPECT_EQ(ReadFile(d.mine / "themes" / "shared.toml"), "shared\n");
    EXPECT_EQ(ReadFile(d.mine / "Models" / "own.bin"), "own\n");
    EXPECT_FALSE(fs::exists(d.mine / "Models" / "weights.bin"));
    EXPECT_EQ(Snapshot(d.legacy), before);
    EXPECT_TRUE(d.NothingLeftBeside());
}

// Deleting config.toml resets the app; it does not bring the shared settings
// back.
TEST(ConfigMigration, DeletingTheSettingsDoesNotMoveThemAgain) {
    TwoDirs d;
    ASSERT_FALSE(d.root.path.empty());
    WriteFile(d.legacy / "config.toml", "shared\n");
    EXPECT_EQ(MigrateLegacyConfigDir(d.legacy, d.mine), ConfigMigrationOutcome::kMigrated);
    fs::remove(d.mine / "config.toml");
    EXPECT_EQ(MigrateLegacyConfigDir(d.legacy, d.mine), ConfigMigrationOutcome::kNothingToMigrate);
    EXPECT_FALSE(fs::exists(d.mine / "config.toml"));
}

// This app was here first and runs on its defaults (no config.toml). A shared
// directory that appears later is the other app's, not this app's old one.
TEST(ConfigMigration, ASharedDirectoryThatAppearsLaterIsNotTaken) {
    TwoDirs d;
    ASSERT_FALSE(d.root.path.empty());
    fs::create_directories(d.mine / "logs");
    EXPECT_EQ(MigrateLegacyConfigDir(d.legacy, d.mine), ConfigMigrationOutcome::kNothingToMigrate);
    WriteFile(d.legacy / "config.toml", "the other app's\n");
    EXPECT_EQ(MigrateLegacyConfigDir(d.legacy, d.mine), ConfigMigrationOutcome::kNothingToMigrate);
    EXPECT_FALSE(fs::exists(d.mine / "config.toml"));
}

// Someone linked the two directories together: there is nothing to move, and
// writing into one is writing into the other.
TEST(ConfigMigration, OneDirectoryUnderTwoNamesIsLeftAlone) {
    TwoDirs d;
    ASSERT_FALSE(d.root.path.empty());
    WriteFile(d.legacy / "themes" / "gangland.toml", "theme\n");
    fs::create_directory_symlink(d.legacy, d.mine);
    const auto before = Snapshot(d.legacy);
    EXPECT_EQ(MigrateLegacyConfigDir(d.legacy, d.mine), ConfigMigrationOutcome::kNothingToMigrate);
    EXPECT_EQ(Snapshot(d.legacy), before);
}

// A link to a directory is kept as a link: followed, one that points at its
// own parent would be copied into itself until the path is too long.
TEST(ConfigMigration, ALinkToADirectoryStaysALink) {
    TwoDirs d;
    ASSERT_FALSE(d.root.path.empty());
    WriteFile(d.legacy / "config.toml", "shared\n");
    WriteFile(d.legacy / "themes" / "gangland.toml", "theme\n");
    fs::create_directory_symlink(".", d.legacy / "themes" / "loop");

    EXPECT_EQ(MigrateLegacyConfigDir(d.legacy, d.mine), ConfigMigrationOutcome::kMigrated);
    EXPECT_EQ(ReadFile(d.mine / "config.toml"), "shared\n");
    EXPECT_EQ(fs::read_symlink(d.mine / "themes" / "loop"), fs::path("."));
}

// The decision the running app makes at startup: the shared directory is
// migrated only when the app is the installed app reading its own directory.
// The shared directory is a macOS thing (the Linux path is not bundle-id
// based), so these are macOS cases.
#if defined(__APPLE__)
TEST(ConfigMigration, TheInstalledAppMigratesTheSharedDirectory) {
    OwnedTempDir root;
    ASSERT_FALSE(root.path.empty());
    const fs::path support = root.path / "Library" / "Application Support";
    WriteFile(support / "CadGoose" / "config.toml", "shared\n");

    ConfigDirSources src;
    src.home = root.path.string();
    src.cwd = root.path / "cwd";  // empty: not a development tree

    MigrateLegacySettings(src);

    EXPECT_TRUE(fs::exists(support / "com.desktoppad.CadGoose" / "config.toml"));
    EXPECT_EQ(ReadFile(support / "com.desktoppad.CadGoose" / "config.toml"), "shared\n");
}

TEST(ConfigMigration, AnAppPointedElsewhereMigratesNothing) {
    // The test suite points the app at its own sandbox: it must never touch
    // the user's real shared directory.
    OwnedTempDir root;
    ASSERT_FALSE(root.path.empty());
    const fs::path support = root.path / "Library" / "Application Support";
    WriteFile(support / "CadGoose" / "config.toml", "shared\n");

    ConfigDirSources src;
    src.home = root.path.string();
    src.cwd = root.path / "cwd";
    src.configDirEnv = (root.path / "elsewhere").string();

    MigrateLegacySettings(src);

    EXPECT_FALSE(fs::exists(support / "com.desktoppad.CadGoose"));
    EXPECT_FALSE(fs::exists(root.path / "elsewhere"));
}

TEST(ConfigMigration, TheDevelopmentTreeMigratesNothing) {
    // Started from a checkout, the app reads ./config: the user's shared
    // directory is none of its business.
    OwnedTempDir root;
    ASSERT_FALSE(root.path.empty());
    const fs::path support = root.path / "Library" / "Application Support";
    WriteFile(support / "CadGoose" / "config.toml", "shared\n");
    WriteFile(root.path / "cwd" / "config" / "config.toml", "dev\n");

    ConfigDirSources src;
    src.home = root.path.string();
    src.cwd = root.path / "cwd";

    MigrateLegacySettings(src);

    EXPECT_FALSE(fs::exists(support / "com.desktoppad.CadGoose"));
}
#endif  // __APPLE__
