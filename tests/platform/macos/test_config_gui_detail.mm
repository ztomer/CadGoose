// test_config_gui_detail.mm - the pane beside the behavior list: a control it shows
// changes a setting the file keeps, or the name of a goose. Fourteen sliders once
// changed nothing (CG.BOREDOMSTARTS).
#import <Cocoa/Cocoa.h>
#include <gtest/gtest.h>

#include <filesystem>
#include <optional>
#include <sstream>
#include <string>
#include <vector>

#include "config.h"
#include "config_gui_helpers.h"
#include "hotkey_cache.h"
#include "world.h"
#include "../../test_scratch.h"

namespace {

// Everything a control of the pane may change, as text.
std::string Everything() {
    std::ostringstream out;
    for (const ConfigOption& opt : g_configRegistry) {
        std::string value;
        Config_GetValueByKey(opt.key, &value);
        out << opt.key << '=' << value << '\n';
    }
    for (auto* g : ActorManager::Instance().getGeese()) out << g->id << '=' << g->name << '\n';
    return out.str();
}

// Moves a control to a value it does not show and sends its action, as a click does.
void Operate(NSControl* control) {
    if ([control isKindOfClass:[NSSlider class]]) {
        auto* slider = static_cast<NSSlider*>(control);
        const double middle = (slider.minValue + slider.maxValue) / 2;
        slider.doubleValue = slider.doubleValue == middle ? slider.maxValue : middle;
    } else {
        control.stringValue = [control.stringValue isEqualToString:@"7"] ? @"8" : @"7";
    }
    [control sendAction:control.action to:control.target];
}

NSArray<NSControl*>* ControlsOf(BehaviorDetailView* pane) {
    NSMutableArray<NSControl*>* found = [NSMutableArray array];
    for (NSView* view in pane.contentView.subviews)
        if ([view isKindOfClass:[NSControl class]] && static_cast<NSControl*>(view).action)
            [found addObject:static_cast<NSControl*>(view)];
    return found;
}

class DetailPane : public ::testing::Test {
protected:
    void SetUp() override {
        Config_Init();
        dir_ = TestScratchMkdtemp("detail");
        ASSERT_FALSE(dir_.empty());
        override_.emplace(dir_);
        for (int i = 0; i < kHotkeys; ++i) names_.push_back(Hotkey_Name(static_cast<HotkeyId>(i)));
        ActorManager::Instance().destroyAllOfType(ActorType::Goose);
        ActorManager::Instance().add(new Goose(1, "Planted", 1920, 1080));
    }
    void TearDown() override {
        ActorManager::Instance().destroyAllOfType(ActorType::Goose);
        for (int i = 0; i < kHotkeys; ++i) Hotkey_SetName(static_cast<HotkeyId>(i), names_[i]);
        override_.reset();
    }
    static constexpr int kHotkeys = static_cast<int>(HotkeyId::Count);
    std::vector<std::string> names_;
    std::filesystem::path dir_;
    std::optional<ScopedConfigDirOverride> override_;
};

TEST_F(DetailPane, EveryControlChangesSomething) {
    @autoreleasepool {
        auto* pane = [[BehaviorDetailView alloc] initWithFrame:NSMakeRect(0, 0, 182, 476)];
        int operated = 0;
        for (const ConfigOption& opt : g_configRegistry) {
            if (std::string(opt.section) != "Behavior" || opt.type != CFG_BOOL) continue;
            [pane configureForBehavior:@(opt.key)];
            EXPECT_GT(pane.contentView.subviews.count, 0U) << opt.key << ": the pane is empty";
            for (NSControl* control in ControlsOf(pane)) {
                const std::string before = Everything();
                Operate(control);
                ++operated;
                EXPECT_NE(Everything(), before)
                    << opt.key << ": the control \"" << control.identifier.UTF8String << "\" does nothing";
            }
        }
        // Seven hotkeys and one goose: fewer means the pane was never looked at.
        EXPECT_GE(operated, kHotkeys + 1);
    }
}

// Which of the AI tab's address fields the person sees, per provider. A field its
// provider does not read would change nothing (CG.BOREDOMSTARTS).
TEST(AITab, ShowsOnlyTheFieldsTheProviderReads) {
    @autoreleasepool {
        const Config::AIConfig saved = g_config.ai;
        for (int provider = Config::kProviderFoundation; provider <= Config::kProviderCustom; ++provider) {
            g_config.ai.providerType = provider;
            auto* tab = [[AITabView alloc] initWithFrame:NSMakeRect(0, 0, 627, 476)];
            const bool local = provider == Config::kProviderOsaurus || provider == Config::kProviderOllama;
            const bool custom = provider == Config::kProviderCustom;
            EXPECT_EQ(!tab.portField.hidden, local) << "port, provider " << provider;
            EXPECT_EQ(!tab.modelPopup.hidden, local) << "model list, provider " << provider;
            EXPECT_EQ(!tab.endpointField.hidden, custom) << "endpoint, provider " << provider;
            EXPECT_EQ(!tab.customModelField.hidden, custom) << "model name, provider " << provider;
            [NSObject cancelPreviousPerformRequestsWithTarget:tab];
        }
        g_config.ai = saved;
    }
}

}  // namespace
