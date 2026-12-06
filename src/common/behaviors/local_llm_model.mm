// local_llm_model.mm
// Model discovery and loading for local CoreML LLM
#include "local_llm.h"
#include "local_llm_testing.h"
#include "log.h"
#include "config.h"

#import <CoreML/CoreML.h>
#import <Foundation/Foundation.h>

#include <condition_variable>
#include <cstdint>
#include <mutex>

static MLModel* s_model = nil;
static LocalLLMState s_state = LocalLLMState::Unavailable;
static std::mutex s_stateMutex;
// Signalled on every state write: LocalLLM_AwaitLoad waits on it.
static std::condition_variable s_stateCv;
// Bumped by every load start and every Shutdown. A load job commits its result
// only while the epoch is still the one it started under, so a Shutdown (or a
// newer load) during Loading is never undone by the job finishing later.
static uint64_t s_epoch = 0;

extern void LocalLLM_LoadTokenizer(NSString* baseDir);

static NSString* FindModelAsset(const std::string& modelPath, const std::vector<std::string>& searchPaths) {
    NSFileManager* fm = [NSFileManager defaultManager];

    if (!modelPath.empty()) {
        NSString* path = [NSString stringWithUTF8String:modelPath.c_str()];
        if ([fm fileExistsAtPath:path]) {
            CG_DEBUG("LOCAL_LLM", "Found model via config path: %s", path.UTF8String);
            return path;
        }
    }

    NSString* configDir = [NSString stringWithUTF8String:ConfigDirPath().c_str()];
    NSString* modelsDir = [configDir stringByAppendingPathComponent:@"Models"];
    BOOL modelsDirExists = [fm fileExistsAtPath:modelsDir isDirectory:nil];
    CG_DEBUG("LOCAL_LLM", "Checking ConfigDir/Models: %s (exists=%d)", modelsDir.UTF8String, modelsDirExists);
    if (modelsDirExists) {
        NSArray* contents = [fm contentsOfDirectoryAtPath:modelsDir error:nil];
        CG_DEBUG("LOCAL_LLM", "  Contents: %lu items", (unsigned long)contents.count);
        for (NSString* item in contents) {
            NSString* fullPath = [modelsDir stringByAppendingPathComponent:item];
            BOOL isDir = NO;
            if ([fm fileExistsAtPath:fullPath isDirectory:&isDir] && isDir && [item hasSuffix:@".mlmodelc"]) {
                CG_DEBUG("LOCAL_LLM", "Found model in ConfigDir/Models: %s", fullPath.UTF8String);
                return fullPath;
            }
        }
    }

    NSArray* assetBases = @[
        @"/System/Library/AssetsV2/com_apple_MobileAsset_UAF_FM_GenerativeModels/purpose_auto",
        @"/System/Library/AssetsV2/PreinstalledAssetsV2/InstallWithOs/com_apple_MobileAsset_UAF_FM_GenerativeModels",
        @"/System/Library/AssetsV2/com_apple_MobileAsset_MLModels/purpose_auto",
        @"/System/Library/AssetsV2/com_apple_MobileAsset_SiriVocabulary/purpose_auto",
    ];
    for (NSString* base in assetBases) {
        BOOL baseExists = [fm fileExistsAtPath:base isDirectory:nil];
        CG_DEBUG("LOCAL_LLM", "Checking system path: %s (exists=%d)", base.UTF8String, baseExists);
        if (!baseExists) continue;
        NSArray* assets = [fm contentsOfDirectoryAtPath:base error:nil];
        CG_DEBUG("LOCAL_LLM", "  Assets: %lu items", (unsigned long)assets.count);
        for (NSString* asset in assets) {
            if (![asset hasSuffix:@".asset"] && ![asset hasSuffix:@".bundle"]) continue;
            NSString* assetData = [[base stringByAppendingPathComponent:asset] stringByAppendingPathComponent:@"AssetData"];
            BOOL isDir = NO;
            if (![fm fileExistsAtPath:assetData isDirectory:&isDir] || !isDir) continue;
            NSArray* models = [fm contentsOfDirectoryAtPath:assetData error:nil];
            for (NSString* m in models) {
                if ([m hasSuffix:@".mlmodelc"]) {
                    NSString* found = [assetData stringByAppendingPathComponent:m];
                    CG_DEBUG("LOCAL_LLM", "Found system model: %s", found.UTF8String);
                    return found;
                }
            }
        }
    }

    // macOS 26.5+: Check for .mlpackage files (newer format)
    NSArray* packageBases = @[
        @"/System/Library/AssetsV2/com_apple_MobileAsset_UAF_FM_GenerativeModels/purpose_auto",
        @"/System/Library/AssetsV2/PreinstalledAssetsV2/InstallWithOs/com_apple_MobileAsset_UAF_FM_GenerativeModels",
        @"/System/Library/AssetsV2/com_apple_MobileAsset_MLModels/purpose_auto",
    ];
    for (NSString* base in packageBases) {
        BOOL baseExists = [fm fileExistsAtPath:base isDirectory:nil];
        if (!baseExists) continue;
        NSArray* assets = [fm contentsOfDirectoryAtPath:base error:nil];
        for (NSString* asset in assets) {
            if (![asset hasSuffix:@".asset"] && ![asset hasSuffix:@".bundle"]) continue;
            NSString* assetData = [[base stringByAppendingPathComponent:asset] stringByAppendingPathComponent:@"AssetData"];
            BOOL isDir = NO;
            if (![fm fileExistsAtPath:assetData isDirectory:&isDir] || !isDir) continue;
            NSArray* models = [fm contentsOfDirectoryAtPath:assetData error:nil];
            for (NSString* m in models) {
                if ([m hasSuffix:@".mlpackage"]) {
                    NSString* found = [assetData stringByAppendingPathComponent:m];
                    CG_DEBUG("LOCAL_LLM", "Found .mlpackage model: %s", found.UTF8String);
                    return found;
                }
            }
        }
    }

    // Check custom search paths from config
    for (const auto& searchPath : searchPaths) {
        NSString* path = [NSString stringWithUTF8String:searchPath.c_str()];
        BOOL isDir = NO;
        if ([fm fileExistsAtPath:path isDirectory:&isDir] && isDir) {
            NSArray* contents = [fm contentsOfDirectoryAtPath:path error:nil];
            for (NSString* item in contents) {
                NSString* fullPath = [path stringByAppendingPathComponent:item];
                BOOL itemIsDir = NO;
                if ([fm fileExistsAtPath:fullPath isDirectory:&itemIsDir] && itemIsDir &&
                    ([item hasSuffix:@".mlmodelc"] || [item hasSuffix:@".mlpackage"])) {
                    CG_DEBUG("LOCAL_LLM", "Found model in custom path: %s", fullPath.UTF8String);
                    return fullPath;
                }
            }
        } else if ([fm fileExistsAtPath:path]) {
            if ([path hasSuffix:@".mlmodelc"] || [path hasSuffix:@".mlpackage"]) {
                CG_DEBUG("LOCAL_LLM", "Found model via custom path: %s", path.UTF8String);
                return path;
            }
        }
    }

    // Check ~/Library/Caches/com.apple.CoreML/ for cached models
    NSString* homeDir = NSHomeDirectory();
    NSString* coremlCache = [homeDir stringByAppendingPathComponent:@"Library/Caches/com.apple.CoreML"];
    BOOL cacheExists = [fm fileExistsAtPath:coremlCache isDirectory:nil];
    CG_DEBUG("LOCAL_LLM", "Checking CoreML cache: %s (exists=%d)", coremlCache.UTF8String, cacheExists);
    if (cacheExists) {
        NSDirectoryEnumerator* enumerator = [fm enumeratorAtPath:coremlCache];
        for (NSString* item in enumerator) {
            if ([item hasSuffix:@".mlmodelc"] || [item hasSuffix:@".mlpackage"]) {
                NSString* found = [coremlCache stringByAppendingPathComponent:item];
                CG_DEBUG("LOCAL_LLM", "Found cached model: %s", found.UTF8String);
                return found;
            }
        }
    }

    // Scan ConfigDir/Models for .mlpackage files too
    if (modelsDirExists) {
        NSArray* contents = [fm contentsOfDirectoryAtPath:modelsDir error:nil];
        for (NSString* item in contents) {
            NSString* fullPath = [modelsDir stringByAppendingPathComponent:item];
            BOOL isDir = NO;
            if ([fm fileExistsAtPath:fullPath isDirectory:&isDir] && isDir && [item hasSuffix:@".mlpackage"]) {
                CG_DEBUG("LOCAL_LLM", "Found .mlpackage in ConfigDir/Models: %s", fullPath.UTF8String);
                return fullPath;
            }
        }
    }

    NSString* bundled = [[NSBundle mainBundle] pathForResource:@"model" ofType:@"mlmodelc"];
    if (bundled) {
        CG_DEBUG("LOCAL_LLM", "Found bundled model: %s", bundled.UTF8String);
        return bundled;
    }

    CG_ERROR("LOCAL_LLM", "No CoreML model found after exhaustive search");
    return nil;
}

// --- Seams (local_llm_testing.h) ---

static std::mutex s_seamMutex;
static std::shared_ptr<const LocalLLMSeams> s_seams;

static LocalLLMSeams DefaultSeams() {
    LocalLLMSeams d;
    d.foundationAvailable = [] { return FoundationLLM_IsAvailable() != 0; };
    d.foundationGenerate = [](const char* prompt, float temperature,
                              FoundationLLM_Callback callback, void* context) {
        FoundationLLM_Generate(prompt, temperature, callback, context);
    };
    d.runInBackground = [](long priority, std::function<void()> job) {
        auto shared = std::make_shared<std::function<void()>>(std::move(job));
        dispatch_async(dispatch_get_global_queue(priority, 0), ^{ (*shared)(); });
    };
    d.findModel = [](const std::string& modelPath, const std::vector<std::string>& searchPaths) {
        NSString* found = FindModelAsset(modelPath, searchPaths);
        return found ? std::string(found.UTF8String) : std::string();
    };
    d.onLoadWait = [] {};
    return d;
}

void LocalLLM_SetSeamsForTest(const LocalLLMSeams& seams) {
    LocalLLMSeams merged = DefaultSeams();
    if (seams.foundationAvailable) merged.foundationAvailable = seams.foundationAvailable;
    if (seams.foundationGenerate) merged.foundationGenerate = seams.foundationGenerate;
    if (seams.runInBackground) merged.runInBackground = seams.runInBackground;
    if (seams.findModel) merged.findModel = seams.findModel;
    if (seams.onLoadWait) merged.onLoadWait = seams.onLoadWait;
    std::lock_guard<std::mutex> lock(s_seamMutex);
    s_seams = std::make_shared<const LocalLLMSeams>(std::move(merged));
}

void LocalLLM_ResetSeamsForTest() {
    std::lock_guard<std::mutex> lock(s_seamMutex);
    s_seams = std::make_shared<const LocalLLMSeams>(DefaultSeams());
}

std::shared_ptr<const LocalLLMSeams> LocalLLM_Seams() {
    std::lock_guard<std::mutex> lock(s_seamMutex);
    if (!s_seams) s_seams = std::make_shared<const LocalLLMSeams>(DefaultSeams());
    return s_seams;
}

// --- State machine ---

static void SetStateLocked(LocalLLMState state) {
    s_state = state;
    s_stateCv.notify_all();
}

// Commits a load job's outcome unless a Shutdown or a newer load superseded it.
static bool CommitLoad(uint64_t epoch, LocalLLMState state, MLModel* model) {
    std::lock_guard<std::mutex> lock(s_stateMutex);
    if (s_epoch != epoch) return false;
    s_model = model;
    SetStateLocked(state);
    return true;
}

static bool LoadSuperseded(uint64_t epoch) {
    std::lock_guard<std::mutex> lock(s_stateMutex);
    return s_epoch != epoch;
}

static void LoadModelJob(uint64_t epoch, const std::string& modelPathSnapshot,
                         const std::vector<std::string>& searchPathsSnapshot,
                         const std::shared_ptr<const LocalLLMSeams>& seams) {
    @autoreleasepool {
        const std::string found = seams->findModel(modelPathSnapshot, searchPathsSnapshot);
        if (found.empty()) {
            CG_ERROR("LOCAL_LLM", "No CoreML model found");
            CommitLoad(epoch, LocalLLMState::Unavailable, nil);
            return;
        }
        if (LoadSuperseded(epoch)) return;
        NSString* modelPath = [NSString stringWithUTF8String:found.c_str()];

        NSError* err = nil;
        MLModelConfiguration* config = [[MLModelConfiguration alloc] init];
        config.computeUnits = MLComputeUnitsAll;

        MLModel* model = [MLModel modelWithContentsOfURL:[NSURL fileURLWithPath:modelPath]
                                           configuration:config
                                                   error:&err];
        if (!model) {
            CG_ERROR("LOCAL_LLM", "Failed: %s", err.localizedDescription.UTF8String);
            CommitLoad(epoch, LocalLLMState::Error, nil);
            return;
        }

        MLModelDescription* desc = model.modelDescription;
        NSString* modelDesc = (NSString*)desc.metadata[MLModelDescriptionKey];
        CG_DEBUG("LOCAL_LLM", "Model: %s", modelDesc.UTF8String);
        for (NSString* name in desc.inputDescriptionsByName) {
            MLFeatureDescription* fd = desc.inputDescriptionsByName[name];
            CG_DEBUG("LOCAL_LLM", "  Input: %s (type=%d)", name.UTF8String, (int)fd.type);
        }
        for (NSString* name in desc.outputDescriptionsByName) {
            MLFeatureDescription* fd = desc.outputDescriptionsByName[name];
            CG_DEBUG("LOCAL_LLM", "  Output: %s (type=%d)", name.UTF8String, (int)fd.type);
        }

        if (LoadSuperseded(epoch)) return;
        LocalLLM_LoadTokenizer([modelPath stringByDeletingLastPathComponent]);

        if (CommitLoad(epoch, LocalLLMState::Ready, model)) CG_DEBUG("LOCAL_LLM", "Ready");
    }
}

static bool LoadInFlightOrDone() {
    std::lock_guard<std::mutex> lock(s_stateMutex);
    return s_state == LocalLLMState::Loading || s_state == LocalLLMState::Ready;
}

void LocalLLM_Init() {
    if (LoadInFlightOrDone()) return;
    auto seams = LocalLLM_Seams();
    // The FoundationModels probe is system IPC: never under the state lock.
    const bool foundation = seams->foundationAvailable();

    uint64_t epoch = 0;
    std::string modelPathSnapshot;
    std::vector<std::string> searchPathsSnapshot;
    {
        std::lock_guard<std::mutex> lock(s_stateMutex);
        if (s_state == LocalLLMState::Loading || s_state == LocalLLMState::Ready) return;
        epoch = ++s_epoch;
        if (foundation) {
            CG_DEBUG("LOCAL_LLM", "Ready (FoundationModels backend, macOS 26+)");
            SetStateLocked(LocalLLMState::Ready);
            return;
        }
        SetStateLocked(LocalLLMState::Loading);
        // Snapshot config values on the calling thread (may be background)
        // before passing to the model search, since g_config is not atomic.
        modelPathSnapshot = ConfigString_Get(g_config.ai.localLlmModelPath);
        searchPathsSnapshot = g_config.ai.localLlmSearchPaths;
    }
    // Dispatched outside the lock: an executor that runs the job inline (a
    // test's) must be able to take the lock.
    seams->runInBackground(DISPATCH_QUEUE_PRIORITY_LOW,
        [epoch, modelPathSnapshot, searchPathsSnapshot, seams] {
            LoadModelJob(epoch, modelPathSnapshot, searchPathsSnapshot, seams);
        });
}

LocalLLMState LocalLLM_AwaitLoad(std::chrono::milliseconds deadline) {
    auto seams = LocalLLM_Seams();
    std::unique_lock<std::mutex> lock(s_stateMutex);
    if (s_state == LocalLLMState::Loading) seams->onLoadWait();
    s_stateCv.wait_for(lock, deadline, [] { return s_state != LocalLLMState::Loading; });
    return s_state;
}

LocalLLMState LocalLLM_GetState() {
    std::lock_guard<std::mutex> lock(s_stateMutex);
    return s_state;
}

MLModel* LocalLLM_GetModel() {
    std::lock_guard<std::mutex> lock(s_stateMutex);
    return s_model;
}

bool LocalLLM_IsReady() {
    std::lock_guard<std::mutex> lock(s_stateMutex);
    return s_state == LocalLLMState::Ready && s_model != nil;
}

void LocalLLM_Shutdown() {
    std::lock_guard<std::mutex> lock(s_stateMutex);
    ++s_epoch;  // an in-flight load job may no longer commit
    s_model = nil;
    SetStateLocked(LocalLLMState::Unavailable);
    LocalLLM_ClearTokenizer();
}
