#include "config_string.h"
#include "config.h"

#if defined(__SANITIZE_THREAD__)
#define CONFIG_STRING_TSAN 1
#elif defined(__has_feature)
#if __has_feature(thread_sanitizer)
#define CONFIG_STRING_TSAN 1
#endif
#endif
#ifdef CONFIG_STRING_TSAN
#include <sanitizer/tsan_interface.h>
#endif

namespace {

// TSan reports a race only between two accesses it instrumented, and most of
// std::string's copy and assignment runs in libc++.dylib, which it does not
// instrument: with ConfigOption_SetString's lock removed, the save-race test
// passed 9 of 10 runs (CG.TAUDTSANLOOP). So every registry string access also
// reports itself to TSan as a read or write of the string object, which makes
// an unlocked access a race TSan sees on every run, whatever libc++ inlines.
// Outside a TSan build these compile to nothing.
//
// The tag is registered at static initialization, not in a function-local
// static: TSan models a magic static's guard as a release and acquire, which
// would order the first caller's earlier accesses before every other thread's
// and could hide a race. The caller pc is null because this file is
// instrumented, so TSan already has the whole stack.
#ifdef CONFIG_STRING_TSAN
void* const kStringTag = __tsan_external_register_tag("config string");
#endif

void NoteRead([[maybe_unused]] const ConfigString& field) {
#ifdef CONFIG_STRING_TSAN
    __tsan_external_read(const_cast<ConfigString*>(&field), nullptr, kStringTag);
#endif
}

void NoteWrite([[maybe_unused]] ConfigString& field) {
#ifdef CONFIG_STRING_TSAN
    __tsan_external_write(&field, nullptr, kStringTag);
#endif
}

}  // namespace

std::mutex& Config_StringMutex() {
    static std::mutex mutex;
    return mutex;
}

std::string ConfigString_Load(const ConfigStringLock& /*held*/, const ConfigString& field) {
    NoteRead(field);
    return field.m_value;
}

void ConfigString_Store(const ConfigStringLock& /*held*/, ConfigString& field, std::string value) {
    NoteWrite(field);
    field.m_value = std::move(value);
}

std::string ConfigString_Get(const ConfigString& field) {
    const ConfigStringLock held;
    return ConfigString_Load(held, field);
}

void ConfigString_Set(ConfigString& field, std::string value) {
    const ConfigStringLock held;
    ConfigString_Store(held, field, std::move(value));
}

// The new object is not shared yet, so only the source's read needs the lock.
ConfigString::ConfigString(const ConfigString& other) : m_value(ConfigString_Get(other)) {}

ConfigString& ConfigString::operator=(const ConfigString& other) {
    if (this == &other) return *this;
    const ConfigStringLock held;
    ConfigString_Store(held, *this, ConfigString_Load(held, other));
    return *this;
}

std::string ConfigOption_GetString(const ConfigOption& opt) {
    if (opt.type != CFG_STRING || opt.ptr == nullptr) return {};
    return ConfigString_Get(*static_cast<const ConfigString*>(opt.ptr));
}

void ConfigOption_SetString(const ConfigOption& opt, std::string value) {
    if (opt.type != CFG_STRING || opt.ptr == nullptr) return;
    ConfigString_Set(*static_cast<ConfigString*>(opt.ptr), std::move(value));
}
