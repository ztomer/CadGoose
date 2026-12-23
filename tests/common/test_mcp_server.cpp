#include <gtest/gtest.h>
#include "../test_scratch.h"
#include "mcp_server.h"
#include <cstring>
#include <libproc.h>
#include <poll.h>
#include <sys/socket.h>
#include <sys/un.h>
#include <unistd.h>

#include <algorithm>
#include <chrono>
#include <condition_variable>
#include <memory>
#include <mutex>
#include <string>
#include <thread>
#include <vector>

// A socket path this process owns: the default /tmp/desktop-goose-mcp.sock
// belongs to a running CadGoose, which these tests used to unlink, and to
// any concurrent test binary (ROADMAP G0.3). Short, for sun_path's 104 bytes.
// Lazy, never a static initializer: those run before mimalloc is ready, and
// a string built there was freed by the other allocator (abort at startup).
static const std::string& TestSockPath() {
    static const std::string path = TestScratchPath("mcp.sock");
    return path;
}
#define TEST_MCP_SOCK_PATH TestSockPath().c_str()

class McpServerTest : public ::testing::Test {
protected:
    void SetUp() override {
        m_savedPath = MCP_SetInternalSocketPath(TestSockPath());
        unlink(TEST_MCP_SOCK_PATH);
    }

    void TearDown() override {
        if (MCP_IsInternalRunning()) {
            MCP_StopInternalServer();
        }
        unlink(TEST_MCP_SOCK_PATH);
        MCP_SetInternalSocketPath(m_savedPath);
    }

    std::string m_savedPath;

    // A client connected to the test's server, or -1.
    static int Connect() {
        int fd = socket(AF_UNIX, SOCK_STREAM, 0);
        if (fd < 0) return -1;

        struct sockaddr_un addr;
        memset(&addr, 0, sizeof(addr));
        addr.sun_family = AF_UNIX;
        strncpy(addr.sun_path, TEST_MCP_SOCK_PATH, sizeof(addr.sun_path) - 1);

        if (connect(fd, (struct sockaddr*)&addr, sizeof(addr)) != 0) {
            close(fd);
            return -1;
        }
        return fd;
    }

    static std::string SendRequest(const std::string& json) {
        const int fd = Connect();
        if (fd < 0) return {};

        std::string msg = json + "\n";
        write(fd, msg.c_str(), msg.size());
        shutdown(fd, SHUT_WR);

        std::string response;
        char buf[4096];
        while (true) {
            int n = (int)read(fd, buf, sizeof(buf));
            if (n <= 0) break;
            response.append(buf, (size_t)n);
        }
        close(fd);
        return response;
    }
};

TEST_F(McpServerTest, StartStopCycle) {
    EXPECT_FALSE(MCP_IsInternalRunning());
    EXPECT_TRUE(MCP_StartInternalServer());
    EXPECT_TRUE(MCP_IsInternalRunning());
    MCP_StopInternalServer();
    EXPECT_FALSE(MCP_IsInternalRunning());
}

// Stop used to close the listening fd while the server thread could still be in
// accept() on it, and Darwin's close() then sometimes waits on that accept()
// forever: the suite hung in McpServerTest's TearDown (ROADMAP G0.13). The hang
// itself is too rare to loop for (6 hangs in 1.04 million cycles of the old
// server), so this pins the order that rules it out: the listener stays open until
// the thread is done with its client.
TEST_F(McpServerTest, StopClosesTheListenerOnlyAfterItsThreadIsDone) {
    ASSERT_TRUE(MCP_StartInternalServer());
    // More than the socket buffers hold and no newline: the write returns once
    // the server has taken this client, and leaves it waiting for the rest.
    const int serving = Connect();
    ASSERT_GE(serving, 0);
    const std::string unfinished(48 * 1024, 'x');
    ASSERT_EQ(write(serving, unfinished.data(), unfinished.size()), (ssize_t)unfinished.size());
    // Never accepted, so the only thing it can see is the listener closing.
    const int queued = Connect();
    ASSERT_GE(queued, 0);

    std::thread stopper([] { MCP_StopInternalServer(); });
    while (MCP_IsInternalRunning()) std::this_thread::yield();
    pollfd listenerClosed{queued, POLLIN, 0};
    EXPECT_EQ(poll(&listenerClosed, 1, 100), 0) << "the listener was closed under the server thread";

    close(serving);
    EXPECT_EQ(poll(&listenerClosed, 1, 10000), 1) << "Stop() left the listener open";
    stopper.join();
    close(queued);
}

// Stop must wake a thread waiting for a client: without the wake it hangs at the
// first cycle, so a few are enough. A hang cannot be asserted from the hung
// thread, so the cycles run on a worker; the deadline is only the failure limit.
TEST_F(McpServerTest, StartStopNeverHangs) {
    constexpr int kCycles = 20;
    struct Progress {
        std::mutex mutex;
        std::condition_variable changed;
        int cycles = 0;
        bool done = false;
    };
    // Shared with the worker, which outlives this frame when it hangs.
    const auto progress = std::make_shared<Progress>();
    std::thread worker([progress] {
        for (int i = 0; i < kCycles; ++i) {
            if (!MCP_StartInternalServer()) break;
            // A request first, as the hung test did: the thread is then
            // waiting for the second time when Stop arrives.
            if (i % 2 == 0) SendRequest("{\"jsonrpc\":\"2.0\",\"method\":\"notifications/initialized\"}");
            MCP_StopInternalServer();
            std::lock_guard<std::mutex> lock(progress->mutex);
            ++progress->cycles;
        }
        std::lock_guard<std::mutex> lock(progress->mutex);
        progress->done = true;
        progress->changed.notify_one();
    });
    std::unique_lock<std::mutex> lock(progress->mutex);
    if (!progress->changed.wait_for(lock, std::chrono::seconds(60), [&] { return progress->done; })) {
        worker.detach();  // stuck in Stop(); nothing can join it
        FAIL() << "start/stop hung after " << progress->cycles << " cycles";
    }
    lock.unlock();
    worker.join();
    EXPECT_EQ(progress->cycles, kCycles);
}

// The open sockets and pipes of this process: what a server opens. Other files
// (a log another thread opens) are not the server's and are not counted.
static int OpenSocketsAndPipes() {
    std::vector<proc_fdinfo> fds(4096);
    const int bytes = proc_pidinfo(getpid(), PROC_PIDLISTFDS, 0, fds.data(),
                                   (int)(fds.size() * sizeof(proc_fdinfo)));
    const auto end = fds.begin() + bytes / (int)sizeof(proc_fdinfo);
    return (int)std::count_if(fds.begin(), end, [](const proc_fdinfo& fd) {
        return fd.proc_fdtype == PROX_FDTYPE_SOCKET || fd.proc_fdtype == PROX_FDTYPE_PIPE;
    });
}

TEST_F(McpServerTest, StartStopLeavesNoFdOpen) {
    const auto cycle = [] {
        ASSERT_TRUE(MCP_StartInternalServer());
        SendRequest("{\"jsonrpc\":\"2.0\",\"method\":\"notifications/initialized\"}");
        MCP_StopInternalServer();
    };
    cycle();  // anything opened once and kept is open from here on
    const int before = OpenSocketsAndPipes();
    ASSERT_TRUE(MCP_StartInternalServer());
    EXPECT_GT(OpenSocketsAndPipes(), before) << "the count does not see a running server's fds";
    MCP_StopInternalServer();
    for (int i = 0; i < 5; ++i) cycle();
    EXPECT_EQ(OpenSocketsAndPipes(), before);
}

TEST_F(McpServerTest, StartIdempotent) {
    EXPECT_TRUE(MCP_StartInternalServer());
    EXPECT_TRUE(MCP_StartInternalServer());
    EXPECT_TRUE(MCP_IsInternalRunning());
    MCP_StopInternalServer();
}

TEST_F(McpServerTest, StopIdempotent) {
    MCP_StopInternalServer();
    EXPECT_FALSE(MCP_IsInternalRunning());
}

TEST_F(McpServerTest, InitializeViaSocket) {
    ASSERT_TRUE(MCP_StartInternalServer());
    std::string resp = SendRequest(
        "{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"initialize\"}");
    ASSERT_FALSE(resp.empty());
    EXPECT_NE(resp.find("\"jsonrpc\":\"2.0\""), std::string::npos);
    EXPECT_NE(resp.find("\"id\":1"), std::string::npos);
    EXPECT_NE(resp.find("protocolVersion"), std::string::npos);
}

TEST_F(McpServerTest, ToolsListViaSocket) {
    ASSERT_TRUE(MCP_StartInternalServer());
    std::string resp = SendRequest(
        "{\"jsonrpc\":\"2.0\",\"id\":2,\"method\":\"tools/list\"}");
    ASSERT_FALSE(resp.empty());
    EXPECT_NE(resp.find("\"id\":2"), std::string::npos);
    EXPECT_NE(resp.find("spawn_goose"), std::string::npos);
}

TEST_F(McpServerTest, ResourcesListViaSocket) {
    ASSERT_TRUE(MCP_StartInternalServer());
    std::string resp = SendRequest(
        "{\"jsonrpc\":\"2.0\",\"id\":3,\"method\":\"resources/list\"}");
    ASSERT_FALSE(resp.empty());
    EXPECT_NE(resp.find("\"id\":3"), std::string::npos);
    EXPECT_NE(resp.find("config://"), std::string::npos);
}

TEST_F(McpServerTest, ToolsCallSpawnGooseViaSocket) {
    ASSERT_TRUE(MCP_StartInternalServer());
    std::string resp = SendRequest(
        "{\"jsonrpc\":\"2.0\",\"id\":4,\"method\":\"tools/call\","
        "\"params\":{\"name\":\"spawn_goose\"}}");
    ASSERT_FALSE(resp.empty());
    EXPECT_NE(resp.find("\"id\":4"), std::string::npos);
}

TEST_F(McpServerTest, UnknownMethodViaSocket) {
    ASSERT_TRUE(MCP_StartInternalServer());
    std::string resp = SendRequest(
        "{\"jsonrpc\":\"2.0\",\"id\":5,\"method\":\"nonexistent\"}");
    ASSERT_FALSE(resp.empty());
    EXPECT_NE(resp.find("Method not found"), std::string::npos);
}

TEST_F(McpServerTest, EmptyLineReturnsEmpty) {
    ASSERT_TRUE(MCP_StartInternalServer());
    std::string resp = SendRequest("");
    EXPECT_TRUE(resp.empty());
}

TEST_F(McpServerTest, NotificationsInitializedReturnsEmpty) {
    ASSERT_TRUE(MCP_StartInternalServer());
    std::string resp = SendRequest(
        "{\"jsonrpc\":\"2.0\",\"method\":\"notifications/initialized\"}");
    EXPECT_TRUE(resp.empty());
}

TEST_F(McpServerTest, RequestTooLarge) {
    ASSERT_TRUE(MCP_StartInternalServer());
    std::string big(66000, 'A');
    std::string json = "{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"" + big + "\"}";
    std::string resp = SendRequest(json);
    EXPECT_TRUE(resp.empty());
}

// Start reports failure, and leaves nothing running, when its socket path
// cannot be bound.
TEST_F(McpServerTest, APathTooLongForAUnixSocketIsRefused) {
    MCP_SetInternalSocketPath(TestSockPath() + std::string(200, 'x'));
    EXPECT_FALSE(MCP_StartInternalServer());
    EXPECT_FALSE(MCP_IsInternalRunning());
}

TEST_F(McpServerTest, AMissingDirectoryFailsTheBind) {
    MCP_SetInternalSocketPath(TestSockPath() + "-no-such-dir/s");
    EXPECT_FALSE(MCP_StartInternalServer());
    EXPECT_FALSE(MCP_IsInternalRunning());
}
