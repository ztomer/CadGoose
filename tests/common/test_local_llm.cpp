#include <gtest/gtest.h>
#include <chrono>
#include <deque>
#include <future>
#include <memory>
#include <mutex>
#include <string>
#include <thread>

#include "local_llm.h"
#include "local_llm_testing.h"
#include "config.h"

// Every LocalLLM transition here is driven by the test through the seams in
// local_llm_testing.h: no test sleeps, and none depends on whether this machine
// has the FoundationModels system LLM or a CoreML model on disk. A future's
// wait_for is only a deadline that turns a hang into a failure.

namespace {

constexpr auto kDeadline = std::chrono::seconds(5);

// Holds background jobs until the test runs them, one at a time (a job may
// queue another, e.g. a download reloading the model).
class ManualExecutor {
public:
    void Push(std::function<void()> job) {
        std::lock_guard<std::mutex> lock(m_);
        jobs_.push_back(std::move(job));
    }
    size_t Size() {
        std::lock_guard<std::mutex> lock(m_);
        return jobs_.size();
    }
    bool RunOne() {
        std::function<void()> job;
        {
            std::lock_guard<std::mutex> lock(m_);
            if (jobs_.empty()) return false;
            job = std::move(jobs_.front());
            jobs_.pop_front();
        }
        job();
        return true;
    }
    void RunAll() {
        while (RunOne()) {}
    }

private:
    std::mutex m_;
    std::deque<std::function<void()>> jobs_;
};

constexpr const char* kMissingModel = "/nonexistent/cadgoose-test-model.mlmodelc";

}  // namespace

class LocalLLMTest : public ::testing::Test {
protected:
    void SetUp() override {
        Config_Init();
        seams_.foundationAvailable = [] { return false; };
        seams_.foundationGenerate = [](const char*, float, FoundationLLM_Callback, void*) {
            ADD_FAILURE() << "FoundationModels generation reached with the backend absent";
        };
        auto exec = exec_;
        seams_.runInBackground = [exec](long, std::function<void()> job) { exec->Push(std::move(job)); };
        seams_.findModel = [](const std::string&, const std::vector<std::string>&) { return std::string(); };
        Install();
        LocalLLM_Shutdown();
    }
    void TearDown() override {
        LocalLLM_Shutdown();
        exec_->RunAll();
        LocalLLM_ResetSeamsForTest();
    }
    void Install() { LocalLLM_SetSeamsForTest(seams_); }
    void RunJobsInline() {
        seams_.runInBackground = [](long, std::function<void()> job) { job(); };
        Install();
    }

    std::shared_ptr<ManualExecutor> exec_ = std::make_shared<ManualExecutor>();
    LocalLLMSeams seams_;
};

TEST_F(LocalLLMTest, StateIsUnavailableInitially) {
    EXPECT_EQ(LocalLLM_GetState(), LocalLLMState::Unavailable);
}

TEST_F(LocalLLMTest, QueueEmptyInitially) {
    EXPECT_EQ(LocalLLM_QueueSize(), 0);
    EXPECT_TRUE(LocalLLM_Dequeue().empty());
}

// No system LLM and no model on disk: the load resolves to Unavailable and
// Generate answers "" at once, never waiting out its 30 s load deadline.
TEST_F(LocalLLMTest, GenerateWithoutModelReturnsEmpty) {
    RunJobsInline();
    auto result = std::make_shared<std::promise<std::string>>();
    auto fut = result->get_future();
    // On its own thread: a Generate stuck in its load wait fails the deadline
    // below instead of hanging the test.
    std::thread caller([result] {
        LocalLLM_Generate("hello goose", 1.0f, [result](const std::string& text) {
            result->set_value(text);
        });
    });
    const auto status = fut.wait_for(kDeadline);
    caller.join();
    ASSERT_EQ(status, std::future_status::ready) << "Generate waited for a load that had already resolved";
    EXPECT_TRUE(fut.get().empty());
    EXPECT_EQ(LocalLLM_GetState(), LocalLLMState::Unavailable);
}

// Generate called while the model is Loading waits for the load, and answers
// "" when it resolves without a model.
TEST_F(LocalLLMTest, GenerateWhileLoadingReturnsEmpty) {
    auto waiting = std::make_shared<std::promise<void>>();
    auto waitingFut = waiting->get_future();
    seams_.onLoadWait = [waiting] { waiting->set_value(); };
    Install();
    LocalLLM_Init();
    ASSERT_EQ(LocalLLM_GetState(), LocalLLMState::Loading);

    auto result = std::make_shared<std::promise<std::string>>();
    auto fut = result->get_future();
    std::thread caller([result] {
        LocalLLM_Generate("test", 1.0f, [result](const std::string& text) { result->set_value(text); });
    });
    const bool waited = waitingFut.wait_for(kDeadline) == std::future_status::ready;
    exec_->RunAll();  // the load resolves: no model -> Unavailable
    caller.join();
    EXPECT_TRUE(waited) << "Generate never waited on the Loading state";
    ASSERT_EQ(fut.wait_for(kDeadline), std::future_status::ready);
    EXPECT_TRUE(fut.get().empty());
}

TEST_F(LocalLLMTest, InitEventuallyLeavesLoadingState) {
    LocalLLM_Init();
    EXPECT_EQ(LocalLLM_GetState(), LocalLLMState::Loading);
    ASSERT_TRUE(exec_->RunOne());
    EXPECT_EQ(LocalLLM_GetState(), LocalLLMState::Unavailable);
}

// The FoundationModels backend makes Init Ready at once; Shutdown resets it.
TEST_F(LocalLLMTest, ShutdownResetsState) {
    seams_.foundationAvailable = [] { return true; };
    Install();
    LocalLLM_Init();
    ASSERT_EQ(LocalLLM_GetState(), LocalLLMState::Ready);
    EXPECT_EQ(exec_->Size(), 0u) << "the system LLM needs no background load";
    LocalLLM_Shutdown();
    EXPECT_EQ(LocalLLM_GetState(), LocalLLMState::Unavailable);
}

TEST_F(LocalLLMTest, ShutdownClearsQueue) {
    LocalLLM_Shutdown();
    EXPECT_EQ(LocalLLM_QueueSize(), 0);
    EXPECT_TRUE(LocalLLM_Dequeue().empty());
}

TEST_F(LocalLLMTest, DownloadEmptyUrlReturnsError) {
    RunJobsInline();
    auto result = std::make_shared<std::promise<std::pair<bool, std::string>>>();
    auto fut = result->get_future();
    LocalLLM_DownloadModel("", [result](bool success, const std::string& path) {
        result->set_value({success, path});
    });
    ASSERT_EQ(fut.wait_for(kDeadline), std::future_status::ready);
    auto res = fut.get();
    EXPECT_FALSE(res.first);
    EXPECT_TRUE(res.second.empty());
}

// The FoundationModels path hands the prompt and the temperature through
// unchanged, delivers the answer, and frees the generator for the next call.
TEST_F(LocalLLMTest, FoundationGenerateForwardsTemperature) {
    auto seen = std::make_shared<std::pair<std::string, float>>();
    seams_.foundationAvailable = [] { return true; };
    seams_.foundationGenerate = [seen](const char* prompt, float temperature,
                                       FoundationLLM_Callback callback, void* context) {
        *seen = {prompt, temperature};
        callback("HONK", context);
    };
    Install();
    std::string first, second;
    LocalLLM_Generate("hot test", 1.999f, [&first](const std::string& text) { first = text; });
    EXPECT_EQ(seen->first, "hot test");
    EXPECT_FLOAT_EQ(seen->second, 1.999f);
    EXPECT_EQ(first, "HONK");
    LocalLLM_Generate("again", 0.5f, [&second](const std::string& text) { second = text; });
    EXPECT_EQ(second, "HONK") << "the first generation left the generator busy";
}

// A Shutdown during Loading stays shut down: the load job finishing later
// (here: its model fails to load) must not write its state over it.
TEST_F(LocalLLMTest, ShutdownDuringLoadingIsSafe) {
    seams_.findModel = [](const std::string&, const std::vector<std::string>&) {
        return std::string(kMissingModel);
    };
    Install();
    LocalLLM_Init();
    ASSERT_EQ(LocalLLM_GetState(), LocalLLMState::Loading);
    LocalLLM_Shutdown();
    ASSERT_TRUE(exec_->RunOne());
    EXPECT_EQ(LocalLLM_GetState(), LocalLLMState::Unavailable);

    // Without the Shutdown the same job resolves to Error: the check above
    // would see the job's write if it were not superseded.
    LocalLLM_Init();
    ASSERT_TRUE(exec_->RunOne());
    EXPECT_EQ(LocalLLM_GetState(), LocalLLMState::Error);
}

// Init while Loading starts no second load; once the load resolves, Init
// starts a fresh one.
TEST_F(LocalLLMTest, RepeatedInitQueuesOneLoad) {
    for (int i = 0; i < 5; i++) LocalLLM_Init();
    EXPECT_EQ(exec_->Size(), 1u);
    EXPECT_EQ(LocalLLM_GetState(), LocalLLMState::Loading);
    ASSERT_TRUE(exec_->RunOne());
    ASSERT_EQ(LocalLLM_GetState(), LocalLLMState::Unavailable);
    LocalLLM_Init();
    EXPECT_EQ(exec_->Size(), 1u);
}
