// Backend.h - what the ViewModels know about the backend (the Model side of MVVM).
//
//   View (.slint) --callback--> ViewModel --command()--> IBackend
//   View (.slint) <--property-- ViewModel <--listener-- IBackend
//
// MockBackend implements it for the PC; the socket client (riserbotd, NDJSON) will implement it on the Pi.
// Snapshots are plain data: no Slint, no Qt. Times are milliseconds since the Unix epoch.
#pragma once
#include <cstdint>
#include <functional>
#include <map>
#include <string>
#include <vector>

struct PomodoroSnapshot {
    enum class Phase { Idle, Focus, Paused, ShortBreak, LongBreak };
    Phase phase = Phase::Idle;
    int remainingSec = 0;
    int totalSec = 0;
    int round = 1;
    int todayCount = 0;
};

struct WeatherDay {
    std::int64_t dayMs = 0;
    std::string code;   // clear, partly, cloudy, rain, storm, snow, fog
    int hi = 0, lo = 0;
};

struct WeatherHour {
    std::int64_t tMs = 0;   // start of the hour
    double tempC = 0;
    std::string code;       // like WeatherDay::code
    int rain = -1;          // probability of precipitation in %, -1 = unknown
};

// Air quality of the location (weather.air). aqi is the US AQI; pm values are ug/m3, negative = no value.
struct AirQuality {
    bool has = false;
    int aqi = 0;
    double pm25 = -1, pm10 = -1;
};

// Sunrise and sunset of today (weather.sun); ms since the epoch, 0 = unknown.
struct SunTimes {
    std::int64_t sunriseMs = 0, sunsetMs = 0;
};

struct WeatherSnapshot {
    double tempC = 0, feelsC = 0;
    int humidity = 0;
    std::string condition = "cloudy";
    std::string description;       // already in the display language (from the backend)
    std::string city;              // TODO: moves to the settings ViewModel
    std::vector<WeatherDay> forecast;   // [0] is today
    std::vector<WeatherHour> hourly;    // the next hours (up to 12); empty when the backend has none
    AirQuality air;                     // air.has = false when the backend has no data
    SunTimes sun;
    std::int64_t updatedAtMs = 0;
    bool stale = false;
};

struct CalendarEvent {
    std::string title;
    std::int64_t startMs = 0, endMs = 0;
    std::string source;   // "google" | "outlook" | "caldav"
    bool allDay = false;
};

// One desktop todo (todo.list). Read-only on the Pi: order is the order received, never sorted.
struct TodoItem {
    std::string title;
    std::string priority;   // "low" | "normal" | "high" | "urgent" (unknown values are kept as-is)
    std::string status;     // "todo" | "inProgress"
    bool hasDue = false;
    std::int64_t dueMs = 0;
};

struct TodoSnapshot {
    bool received = false;   // false until the first todo.list arrives
    std::vector<TodoItem> items;
};

// What the desktop is playing (media.state). Read-only data; the Pi sends only media.control (previous / playPause / next). Progress is not sent: the ViewModel counts on from positionMs.
struct MediaSnapshot {
    bool received = false;     // false until the first media.state arrives
    bool active = false;       // false = nothing is playing (every field below is then empty)
    bool stale = false;        // the desktop app is disconnected: show it paused, do not advance
    std::string app, title, artist, album;
    bool playing = false;
    std::int64_t durationMs = 0;   // 0 = live or unknown
    std::int64_t positionMs = 0;   // at the moment the message was received
    std::string artJpeg;           // the cover (JPEG bytes); empty = no cover
};

struct LauncherApp {
    std::string id, name, icon;   // the desktop agent owns the real command; the UI only sends the id
};

// One setting value. Keys are dotted, like the backend config: "pomodoro.focus", "appearance.accent", ...
struct SettingValue {
    bool b = false;
    int i = 0;
    double d = 0;   // Type::Double (weather.lat / weather.lon)
    std::string s;
    enum class Type { Bool, Int, Double, String } type = Type::String;

    static SettingValue ofBool(bool v) { SettingValue x; x.type = Type::Bool; x.b = v; return x; }
    static SettingValue ofInt(int v) { SettingValue x; x.type = Type::Int; x.i = v; return x; }
    static SettingValue ofDouble(double v) { SettingValue x; x.type = Type::Double; x.d = v; return x; }
    static SettingValue ofString(std::string v) { SettingValue x; x.type = Type::String; x.s = std::move(v); return x; }
};
using SettingsMap = std::map<std::string, SettingValue>;

struct PcMacro {
    std::string id, name;   // built-in ids (mute, screenshot, lock) are translated by the View; others show `name`
};

struct PcSnapshot {
    bool online = true;
    double cpu = 0, gpu = 0;                 // percent
    double ramUsedGB = 0, ramTotalGB = 0;
    int cpuMHz = 0;                          // 0 = unknown
    int gpuTemp = -1;                        // -1 = unknown
    double netDownMBs = 0, netUpMBs = 0;
    int volume = 0, brightness = 0, mic = 0; // percent
    bool muted = false, micMuted = false;
    std::string infoName, infoCpu, infoGpu, infoOs;
    std::vector<PcMacro> macros;
};

struct WifiNetwork {
    std::string ssid;
    int signal = 0;                // 0-100
    std::string security;          // open | psk | unsupported
    bool saved = false, active = false;
};

// The Pi's own network link (not the PC's)
struct NetworkStatus {
    bool connected = false, wired = false;
    std::string ssid;
    int signal = 0;
    std::string ip;                // "" = none
    bool scanning = false;
    std::vector<WifiNetwork> networks;
};

// Answer to network.scan / connect / forget; code: ok, auth_failed, not_found, dhcp_failed, timeout, busy, unavailable
struct NetworkResult {
    std::string op, ssid;          // op: scan | connect | forget
    bool ok = false;
    std::string code;
};

struct ModuleInfo {
    std::string id, type, fwVer;
    bool updating = false;
    int progress = 0;              // 0-100 while updating
};

// OS update (SWUpdate) as riserbotd reports it: system.update. Done = installed, takes effect after a reboot.
struct UpdateStatus {
    enum class State { Idle, Updating, Done, Failed };
    State state = State::Idle;
    int percent = 0;               // 0-100, meaningful while Updating
};

// Link to riserbotd. Mock = in-process demo backend, no daemon.
enum class LinkState { Mock, Online, Offline };

class IBackend {
public:
    using Args = std::map<std::string, std::string>;

    virtual ~IBackend() = default;
    // UI -> backend. `type` is the protocol command name, e.g. "pomodoro.start", "app.launch".
    virtual void command(const std::string &type, const Args &args = {}) = 0;
    virtual std::string backendVersion() const { return {}; }   // riserbotd version from hello.ack; "" for the mock

    // Backend -> UI. Each listener is called on every change and once right after it is set.
    virtual void setPomodoroListener(std::function<void(const PomodoroSnapshot &)> fn) = 0;
    virtual void setWeatherListener(std::function<void(const WeatherSnapshot &)> fn) = 0;
    virtual void setCalendarListener(std::function<void(const std::vector<CalendarEvent> &)> fn) = 0;
    virtual void setTodoListener(std::function<void(const TodoSnapshot &)> fn) = 0;
    virtual void setMediaListener(std::function<void(const MediaSnapshot &)> fn) = 0;
    virtual void setLauncherListener(std::function<void(const std::vector<LauncherApp> &)> fn) = 0;
    virtual void setPcListener(std::function<void(const PcSnapshot &)> fn) = 0;
    // Several ViewModels depend on settings (units, theme, durations), so this one adds a listener.
    // Change a setting with command("settings.set", {{"key", ...}, {"value", ...}}).
    virtual void addSettingsListener(std::function<void(const SettingsMap &)> fn) = 0;
    virtual void setNetworkListener(std::function<void(const NetworkStatus &)> fn) = 0;
    virtual void setNetworkResultListener(std::function<void(const NetworkResult &)> fn) = 0;
    virtual void setModuleListener(std::function<void(const std::vector<ModuleInfo> &)> fn) = 0;
    virtual void setLinkListener(std::function<void(LinkState)> fn) = 0;
    virtual void setUpdateListener(std::function<void(const UpdateStatus &)> fn) = 0;
};
