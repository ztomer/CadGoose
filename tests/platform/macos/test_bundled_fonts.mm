// test_bundled_fonts.mm - the fonts the app ships and the fonts its text asks for
// (CG.UNUSEDFONTS). Sixteen faces were once shipped and loaded by none: the folder
// they lay in was handed to a call that takes one file.
#import <Cocoa/Cocoa.h>
#import <CoreText/CoreText.h>
#include <gtest/gtest.h>

#include <filesystem>
#include <fstream>
#include <regex>
#include <set>
#include <sstream>
#include <string>

namespace fs = std::filesystem;

namespace {

// Named by the build (cmake/Tests.cmake): half of the gate's steps start the suite in build/.
const fs::path kRoot = CG_SOURCE_ROOT;

// The text of every file below `folder` of the source tree with one of `kinds`.
std::string TextOf(const char* folder, const std::set<std::string>& kinds) {
    std::ostringstream all;
    for (const auto& entry : fs::recursive_directory_iterator(kRoot / folder))
        if (kinds.contains(entry.path().extension().string())) all << std::ifstream(entry.path()).rdbuf();
    return all.str();
}

TEST(BundledFonts, EachIsNamedWhereTextIsDrawn) {
    const std::string text = TextOf("src", {".mm", ".cpp", ".h"}) +
                             TextOf("Assets", {".html", ".css"}) + TextOf("config", {".toml"});
    ASSERT_NE(text.find("systemFontOfSize"), std::string::npos) << "the sources were not read";
    for (const auto& entry : fs::recursive_directory_iterator(kRoot / "Assets")) {
        const std::string kind = entry.path().extension().string();
        if (kind != ".ttf" && kind != ".otf" && kind != ".ttc" && kind != ".woff2") continue;
        NSURL* url = [NSURL fileURLWithPath:@(entry.path().c_str())];
        NSArray* faces = CFBridgingRelease(CTFontManagerCreateFontDescriptorsFromURL((__bridge CFURLRef)url));
        bool named = false;
        for (id face in faces)
            for (CFStringRef attribute : {kCTFontFamilyNameAttribute, kCTFontNameAttribute, kCTFontDisplayNameAttribute}) {
                NSString* name = CFBridgingRelease(
                    CTFontDescriptorCopyAttribute((__bridge CTFontDescriptorRef)face, attribute));
                named = named || (name && text.find("\"" + std::string(name.UTF8String) + "\"") != std::string::npos);
            }
        EXPECT_TRUE(named) << entry.path() << " is shipped and no text names it";
    }
}

TEST(BundledFonts, EachNamedFontExists) {
    const std::string text = TextOf("src", {".mm"});
    const std::regex call("fontWithName:@\"([^\"]+)\"");
    std::set<std::string> names;
    for (std::sregex_iterator it(text.begin(), text.end(), call), end; it != end; ++it) names.insert((*it)[1]);
    ASSERT_FALSE(names.empty());
    for (const std::string& name : names)
        EXPECT_NE([NSFont fontWithName:@(name.c_str()) size:12], nil) << name << " is asked for and not there";
}

}  // namespace
