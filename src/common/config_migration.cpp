// config_migration.cpp — the one-time move out of the shared settings directory.
//
// Until this app moved, it read and wrote ~/Library/Application Support/CadGoose
// — the same directory the macOS successor fork uses. Two apps in one directory
// share one config.toml and one themes/, and the two schemas have diverged
// (ROADMAP D1.1). This app's own directory is now named after its bundle id,
// and the shared directory's settings are copied over once.
//
// The copy, not the move: the app that still reads the shared directory needs
// it, and nothing here writes into it.
//
// Done means: this app's own directory holds the marker file, or a config.toml
// (its own settings are never written over). That the directory exists says
// nothing: the crash logger makes <dir>/logs at every start, also after a move
// that failed (CG.SETTINGSMOVEFAILS).
#include "config.h"
#include "app_identity.h"

#include <cerrno>
#include <cstdio>
#include <filesystem>
#include <fstream>
#include <string>
#include <system_error>
#include <unistd.h>
#include <vector>

namespace fs = std::filesystem;

namespace {

// The entries of the shared directory that are not settings.
//
//   logs/    runtime output (session and crash logs). This app writes its own.
//   Models/  the downloaded model weights: 633 MB on the owner's machine
//            (measured 2026-10-22). They are read-mostly state that both apps
//            use, so they are LINKED into this app's directory, not copied
//            into it: a copy would double 633 MB on the first launch.
constexpr const char* kLogsDirName = "logs";
constexpr const char* kModelsDirName = "Models";
// The one entry the move cannot do without.
constexpr const char* kConfigFileName = "config.toml";
// Written last. Its text is what the move said.
constexpr const char* kMarkerName = ".settings-moved";

// The entries left out, each with its reason: "looks.txt (No such file ...)".
using LeftOut = std::vector<std::string>;

void Leave(LeftOut& leftOut, const fs::path& name, const std::error_code& why) {
    leftOut.push_back(name.string() + " (" + why.message() + ")");
}

// Something is there under this name, a dead link included.
bool IsThere(const fs::path& path) {
    std::error_code ec;
    return fs::exists(fs::symlink_status(path, ec));
}

// A directory itself, not a link to one.
bool IsRealDirectory(const fs::path& path) {
    std::error_code ec;
    return fs::is_directory(fs::symlink_status(path, ec));
}

// The names in a directory, all read before anything is done with them: the
// loop over them may move them away.
std::vector<fs::path> NamesIn(const fs::path& dir, std::error_code& ec) {
    std::vector<fs::path> names;
    for (fs::directory_iterator it(dir, ec), end; !ec && it != end; it.increment(ec)) {
        names.push_back(it->path().filename());
    }
    return names;
}

// Copy one entry, leaving out (and naming) what cannot be copied. A link to a
// file is copied as the file; a link to a directory stays a link, because one
// that points at its own parent would be copied into itself without end.
void CopyEntry(const fs::path& from, const fs::path& to, const fs::path& name, LeftOut& leftOut) {
    std::error_code ec;
    if (IsRealDirectory(from)) {
        const std::vector<fs::path> names = NamesIn(from, ec);
        if (ec) return Leave(leftOut, name, ec);
        fs::create_directory(to, ec);
        if (ec) return Leave(leftOut, name, ec);
        for (const fs::path& child : names) CopyEntry(from / child, to / child, name / child, leftOut);
        return;
    }
    if (fs::is_directory(from, ec)) {
        fs::copy_symlink(from, to, ec);
    } else {
        fs::copy_file(from, to, ec);
    }
    if (ec) {
        Leave(leftOut, name, ec);
        fs::remove(to, ec);  // half a file is not the file
    }
}

// Rename unless something is there already (std::errc::file_exists).
std::error_code RenameIfAbsent(const fs::path& from, const fs::path& to) {
#if defined(__APPLE__)
    // In one step, so that settings this app saves at this moment stand.
    if (renamex_np(from.c_str(), to.c_str(), RENAME_EXCL) == 0) return {};
    if (errno != ENOTSUP) return {errno, std::generic_category()};
#endif
    // A volume without that call, or a platform that has nothing to migrate.
    if (IsThere(to)) return std::make_error_code(std::errc::file_exists);
    std::error_code ec;
    fs::rename(from, to, ec);
    return ec;
}

// Move an entry to its place. What is there already stands; a directory on both
// sides gets the entries it lacks. A link is never entered: Models/ in the copy
// is a link into the shared directory.
void PlaceEntry(const fs::path& from, const fs::path& to, const fs::path& name, LeftOut& leftOut) {
    std::error_code ec = RenameIfAbsent(from, to);
    if (!ec) return;
    if (ec != std::errc::file_exists) return Leave(leftOut, name, ec);
    if (!IsRealDirectory(from) || !IsRealDirectory(to)) return;
    const std::vector<fs::path> names = NamesIn(from, ec);
    if (ec) return Leave(leftOut, name, ec);
    for (const fs::path& child : names) PlaceEntry(from / child, to / child, name / child, leftOut);
}

// The copy, made beside the new directory and then put in place. The error is
// the one that stopped the move, and `at` says where it did.
std::error_code CopyAndPlace(const fs::path& legacyDir, const fs::path& staging,
                             const fs::path& newDir, LeftOut& leftOut, std::string& at) {
    std::error_code ec;
    at = staging.string();
    fs::remove_all(staging, ec);  // a dead process with this pid
    fs::create_directories(staging, ec);
    if (ec) return ec;

    // The settings first: without them the rest is not worth copying.
    // Only a plain "not found" means there are none; any other answer is an
    // error the copy will report.
    const bool hasConfig = fs::symlink_status(legacyDir / kConfigFileName, ec).type() !=
                           fs::file_type::not_found;
    ec.clear();
    at = kConfigFileName;
    if (hasConfig) fs::copy_file(legacyDir / kConfigFileName, staging / kConfigFileName, ec);
    if (ec) return ec;

    at = legacyDir.string();
    const std::vector<fs::path> names = NamesIn(legacyDir, ec);
    if (ec) return ec;
    for (const fs::path& name : names) {
        if (name == kLogsDirName || name == kConfigFileName || name == kMarkerName) continue;
        const fs::path from = legacyDir / name;
        if (name == kModelsDirName && fs::is_directory(from, ec)) {
            fs::create_directory_symlink(from, staging / name, ec);
            if (ec) Leave(leftOut, name, ec);
            continue;
        }
        CopyEntry(from, staging / name, name, leftOut);
    }

    // No directory there yet: the whole copy arrives in one rename.
    at = newDir.string();
    ec = RenameIfAbsent(staging, newDir);
    if (ec != std::errc::file_exists) return ec;

    // One is there: of a move that failed (logs/, an empty themes/) or of
    // another process that was faster. The settings go last, because from then
    // on the move counts as done.
    const std::vector<fs::path> copied = NamesIn(staging, ec);
    if (ec) return ec;
    for (const fs::path& name : copied) {
        if (name != kConfigFileName) PlaceEntry(staging / name, newDir / name, name, leftOut);
    }
    at = kConfigFileName;
    if (hasConfig) ec = RenameIfAbsent(staging / kConfigFileName, newDir / kConfigFileName);
    if (ec == std::errc::file_exists) ec.clear();
    return ec;
}

}  // namespace

ConfigMigrationOutcome MigrateLegacyConfigDir(const fs::path& legacyDir,
                                              const fs::path& newDir, std::string* said) {
    if (said != nullptr) said->clear();
    std::error_code ec;
    if (legacyDir.empty() || newDir.empty() || legacyDir == newDir ||
        fs::equivalent(legacyDir, newDir, ec)) {
        return ConfigMigrationOutcome::kNothingToMigrate;
    }
    if (IsThere(newDir / kMarkerName) || IsThere(newDir / kConfigFileName)) {
        return ConfigMigrationOutcome::kNothingToMigrate;
    }
    if (fs::symlink_status(legacyDir, ec).type() == fs::file_type::not_found) {
        // This app was here first. A shared directory that appears later is
        // the other app's, so the question is settled now.
        if (fs::is_directory(newDir, ec)) std::ofstream(newDir / kMarkerName) << "nothing to move\n";
        return ConfigMigrationOutcome::kNothingToMigrate;
    }

    fs::path staging = newDir;
    staging += ".migrating-" + std::to_string(static_cast<long long>(getpid()));
    LeftOut leftOut;
    std::string at;
    const std::error_code failed = CopyAndPlace(legacyDir, staging, newDir, leftOut, at);
    fs::remove_all(staging, ec);

    std::string words;
    if (failed) {
        words = "The settings in " + legacyDir.string() + " were NOT taken over: " + at + " (" +
                failed.message() + "). The app runs on its defaults and tries again at its next "
                "start, unless a setting is changed here first: then this app's own settings "
                "stand. The old directory is unchanged.";
    } else {
        words = "The settings in " + legacyDir.string() + " were copied to " + newDir.string();
        for (size_t i = 0; i < leftOut.size(); ++i) {
            words += (i == 0 ? ", except " : ", ") + leftOut[i];
        }
        words += ". The old directory is unchanged.";
        std::ofstream(newDir / kMarkerName) << words << "\n";
    }
    if (said != nullptr) *said = words;
    return failed ? ConfigMigrationOutcome::kFailed : ConfigMigrationOutcome::kMigrated;
}

std::string MigrateLegacySettings(const ConfigDirSources& src) {
    // A directory the app was pointed at on purpose is not the installed app's
    // business (the test suite points at its own sandbox; a user can point at
    // another directory).
    if (src.configDirEnv) return {};
    const auto installed = InstalledConfigDirPath(src, CADGOOSE_BUNDLE_ID);
    if (!installed) return {};  // no home directory, or a platform without one
    const auto legacy = LegacyConfigDirPath(src);
    if (!legacy) return {};
    // The development tree (./config) is the developer's, not the user's: the
    // app must not migrate the user's settings because it was started from a
    // checkout.
    if (ResolveConfigDir(src, CADGOOSE_BUNDLE_ID) != *installed) return {};
    std::string said;
    MigrateLegacyConfigDir(*legacy, *installed, &said);
    return said;
}

std::string MigrateLegacySettings() {
    return MigrateLegacySettings(ConfigDirSources_FromProcess());
}
