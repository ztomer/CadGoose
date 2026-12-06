#pragma once
#include <mutex>
#include <string>

struct ConfigOption;

// Every CFG_STRING field in the config registry is read and written ONLY here,
// under one mutex (ROADMAP M1.2). The fields are std::string objects that more
// than one thread touches: the MCP server thread rewrites hotkeys
// (set_hotkey) and string settings (set_config), while the main thread saves
// and loads config.toml. A std::string read while another thread reassigns it
// is a data race, so a per-call-site lock is the wrong shape (one site always
// forgets it, which is how Config_SaveAll came to read the hotkeys bare).
//
// The hotkey cache (hotkey_cache.cpp) takes the same mutex, so a hotkey
// written through Hotkey_SetName and one written through the registry are
// serialized against each other and against every save.

// The one lock for registry string storage. Never held across a call that
// could take it again (the copy members and Get/Set below take it).
std::mutex& Config_StringMutex();

class ConfigString;

// Holding one is holding Config_StringMutex(). ConfigString_Load and
// ConfigString_Store take it as their proof, so an unlocked load or store
// does not compile either (CG.STRBARE).
class ConfigStringLock {
public:
    ConfigStringLock() : m_lock(Config_StringMutex()) {}
    ConfigStringLock(const ConfigStringLock&) = delete;
    ConfigStringLock& operator=(const ConfigStringLock&) = delete;
    ~ConfigStringLock() = default;

private:
    std::lock_guard<std::mutex> m_lock;
};

// A registry string field. Its storage is private, so the only reads and
// writes of it are ConfigString_Load and ConfigString_Store (CG.STRBARE): a
// bare `g_config.ai.customModel` read or assignment does not compile, where a
// plain std::string field let 25 call sites skip the lock. CONFIG_STRING
// registers only a ConfigString (ConfigString_Register), so a registry
// string cannot be a bare one. Copying one (a whole Config, as a test's
// baseline does) loads and stores under the lock; there is no move, so a
// move is that same copy.
class ConfigString {
public:
    ConfigString() = default;
    explicit ConfigString(const char* value) : m_value(value) {}
    explicit ConfigString(std::string value) : m_value(std::move(value)) {}
    ConfigString(const ConfigString& other);
    ConfigString& operator=(const ConfigString& other);
    ~ConfigString() = default;

private:
    std::string m_value;
    friend std::string ConfigString_Load(const ConfigStringLock& held, const ConfigString& field);
    friend void ConfigString_Store(const ConfigStringLock& held, ConfigString& field, std::string value);
};

// The only reads and writes of a registry string's storage, under the lock
// `held` proves. Each one is also reported to ThreadSanitizer as an access to
// the string object, because the copy and assignment themselves mostly run in
// libc++.dylib, which TSan does not see.
std::string ConfigString_Load(const ConfigStringLock& held, const ConfigString& field);
void ConfigString_Store(const ConfigStringLock& held, ConfigString& field, std::string value);

// One locked read or write, for a caller that does not already hold the lock.
std::string ConfigString_Get(const ConfigString& field);
void ConfigString_Set(ConfigString& field, std::string value);

// What CONFIG_STRING stores as the option's pointer: a function, not a cast,
// so neither a std::string* nor a void* registers as a registry string.
inline void* ConfigString_Register(ConfigString* field) { return field; }

// Copy of the option's string value, taken under the lock.
std::string ConfigOption_GetString(const ConfigOption& opt);

// Replace the option's string value under the lock.
void ConfigOption_SetString(const ConfigOption& opt, std::string value);
