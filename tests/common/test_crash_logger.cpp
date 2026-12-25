// The crash logger's session log, read after a whole start of a process. The
// suite's own CrashLogger_Init() has long run by the time a test does.
#include <gtest/gtest.h>
#include <fcntl.h>
#include <filesystem>
#include <fstream>
#include <iterator>
#include <mach-o/dyld.h>
#include <spawn.h>
#include <string>
#include <sys/wait.h>
#include "app_identity.h"
#include "../test_scratch.h"

namespace fs = std::filesystem;

namespace {

void WriteFile(const fs::path& file, const std::string& content) {
    std::ofstream out(file);
    out << content;
}

std::string ReadFile(const fs::path& file) {
    std::ifstream in(file);
    return std::string((std::istreambuf_iterator<char>(in)), std::istreambuf_iterator<char>());
}

// What the move has to say must be in the session log. The move runs inside the
// first ConfigDirPath(), before the crash logger sends stderr to that log, so
// its words printed there and then are lost in an app started from the Finder.
// The subject is a whole start, hence a process: this binary, which test_main
// makes the probe when CADGOOSE_PROBE_HOME names its (planted) home.
std::string SessionLogOfOneStart(const fs::path& home) {
    char exe[4096];
    uint32_t size = sizeof(exe);
    if (_NSGetExecutablePath(exe, &size) != 0) return "no executable path";
    std::string homeVar = "HOME=" + home.string();
    std::string probeVar = "CADGOOSE_PROBE_HOME=" + home.string();
    char* env[] = {homeVar.data(), probeVar.data(), nullptr};
    char* argv[] = {exe, nullptr};
    const std::string bootLog = (home / "stderr.txt").string();
    posix_spawn_file_actions_t fa;
    posix_spawn_file_actions_init(&fa);
    posix_spawn_file_actions_addchdir(&fa, home.c_str());  // no ./config there
    posix_spawn_file_actions_addopen(&fa, 0, "/dev/null", O_RDONLY, 0);
    posix_spawn_file_actions_addopen(&fa, 2, bootLog.c_str(), O_CREAT | O_WRONLY | O_TRUNC, 0644);
    pid_t pid = 0;
    const int rc = posix_spawn(&pid, exe, &fa, nullptr, argv, env);  // spawn-ok: a whole start is the subject
    posix_spawn_file_actions_destroy(&fa);
    if (rc != 0) return "the probe did not start";
    int status = 0;
    if (waitpid(pid, &status, 0) != pid || !WIFEXITED(status) || WEXITSTATUS(status) != 0) {
        return "the probe failed: " + ReadFile(bootLog);
    }
    std::string log;
    const fs::path logs = home / "Library" / "Application Support" / CADGOOSE_BUNDLE_ID / "logs";
    std::error_code ec;
    for (const auto& entry : fs::directory_iterator(logs, ec)) {
        log += ReadFile(entry.path());
        fs::remove(entry.path());  // the next start in the same second has the same file name
    }
    return log;
}

}  // namespace

TEST(CrashLogger, TheSessionLogSaysWhatTheMoveDid) {
    const fs::path home = TestScratchMkdtemp("start");
    ASSERT_FALSE(home.empty());
    const fs::path support = home / "Library" / "Application Support";
    const fs::path mine = support / CADGOOSE_BUNDLE_ID;
    fs::create_directories(support / "CadGoose");
    fs::create_symlink(home / "later.toml", support / "CadGoose" / "config.toml");
    fs::create_symlink(home / "gone", support / "CadGoose" / "looks.txt");

    // First start: the settings cannot be read.
    std::string log = SessionLogOfOneStart(home);
    EXPECT_NE(log.find("[CONFIG]"), std::string::npos) << log;
    EXPECT_NE(log.find("next start"), std::string::npos) << log;
    EXPECT_TRUE(fs::exists(mine / "logs"));
    EXPECT_FALSE(fs::exists(mine / "config.toml"));

    // Second start: they can, and logs/ is in the way of nothing.
    WriteFile(home / "later.toml", "shared\n");
    log = SessionLogOfOneStart(home);
    EXPECT_EQ(ReadFile(mine / "config.toml"), "shared\n");
    EXPECT_NE(log.find("looks.txt"), std::string::npos) << log;

    // Third start: nothing left to say.
    log = SessionLogOfOneStart(home);
    EXPECT_NE(log.find("[CRASH] Crash logger active"), std::string::npos) << log;
    EXPECT_EQ(log.find("[CONFIG]"), std::string::npos) << log;
}
