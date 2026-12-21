// MockBackend.cpp - see MockBackend.h for the state flow and the demo data.
#include "MockBackend.h"
#include "TimeFormat.h"
#include "DebugLog.h"

#include <cstdlib>
#include <filesystem>
#include <fstream>
#include <sstream>

using Phase = PomodoroSnapshot::Phase;

namespace {

SettingsMap defaultSettings()
{
    using V = SettingValue;
    return {
        {"weather.units", V::ofString("metric")},
        {"weather.interval", V::ofInt(15)},
        {"weather.city", V::ofString("Taipei")},
        {"weather.lat", V::ofDouble(25.033)},
        {"weather.lon", V::ofDouble(121.565)},
        {"agent.tokenSet", V::ofBool(false)},
        {"calendar.google", V::ofBool(true)},
        {"calendar.outlook", V::ofBool(false)},
        {"calendar.remind", V::ofInt(10)},
        {"calendar.sound", V::ofBool(true)},
        {"pomodoro.focus", V::ofInt(25)},
        {"pomodoro.short", V::ofInt(5)},
        {"pomodoro.long", V::ofInt(15)},
        {"pomodoro.rounds", V::ofInt(4)},
        {"pomodoro.autoNext", V::ofBool(true)},
        {"pomodoro.sound", V::ofBool(true)},
        {"pc.confirmPower", V::ofBool(true)},
        {"appearance.mode", V::ofString("dark")},
        {"appearance.accent", V::ofString("blue")},
        {"appearance.clockFont", V::ofString("system")},
        {"system.brightness", V::ofInt(80)},
        {"system.nightDim", V::ofBool(true)},
        {"system.nightFrom", V::ofInt(22)},
        {"system.nightTo", V::ofInt(7)},
        {"system.lockAfter", V::ofInt(60)},
        {"system.timezone", V::ofString("Asia/Taipei")},
        {"locale", V::ofString("en")},
        {"system.backend", V::ofString("mock")},
    };
}

}   // namespace

MockBackend::MockBackend() : m_settings(defaultSettings())
{
    applySettings();
}

MockBackend::MockBackend(Durations d) : m_d(d), m_fixedDurations(true), m_settings(defaultSettings())
{
    m_settings["pomodoro.autoNext"] = SettingValue::ofBool(false);
}

void MockBackend::setStorePath(const std::string &path)
{
    m_storePath = path;
    std::ifstream in(path);
    if (in) {
        std::stringstream ss;
        ss << in.rdbuf();
        Json j;
        if (Json::parse(ss.str(), j) && j.isObject())
            for (auto &kv : m_settings) {   // only keys the app knows, typed like their defaults
                const Json &v = j[kv.first];
                SettingValue &s = kv.second;
                if (s.type == SettingValue::Type::Bool && v.isBool()) s.b = v.flag();
                else if (s.type == SettingValue::Type::Int && v.isNumber()) s.i = v.integer();
                else if (s.type == SettingValue::Type::Double && v.isNumber()) s.d = v.num();
                else if (s.type == SettingValue::Type::String && v.isString()) s.s = v.str();
            }
        applySettings();
        publishSettings();
    }
}

void MockBackend::saveSettings() const
{
    if (m_storePath.empty()) return;
    Json j = Json::object();
    for (const auto &kv : m_settings) {
        const SettingValue &s = kv.second;
        j.set(kv.first, s.type == SettingValue::Type::Bool ? Json(s.b) : s.type == SettingValue::Type::Int ? Json(s.i) : s.type == SettingValue::Type::Double ? Json(s.d) : Json(s.s));
    }
    std::error_code ec;
    std::filesystem::create_directories(std::filesystem::path(m_storePath).parent_path(), ec);
    std::ofstream(m_storePath) << j.dump() << "\n";
}

int MockBackend::settingInt(const char *key) const { return m_settings.at(key).i; }
bool MockBackend::settingBool(const char *key) const { return m_settings.at(key).b; }

void MockBackend::applySettings()
{
    if (m_fixedDurations)
        return;
    m_d.focus = settingInt("pomodoro.focus") * 60;
    m_d.shortBreak = settingInt("pomodoro.short") * 60;
    m_d.longBreak = settingInt("pomodoro.long") * 60;
}

void MockBackend::addSettingsListener(std::function<void(const SettingsMap &)> fn)
{
    m_settingsListeners.push_back(std::move(fn));
    m_settingsListeners.back()(m_settings);
}

void MockBackend::publishSettings()
{
    for (auto &l : m_settingsListeners)
        l(m_settings);
}

void MockBackend::setPomodoroListener(std::function<void(const PomodoroSnapshot &)> fn)
{
    m_listener = std::move(fn);
    publish();
}

void MockBackend::publish()
{
    if (m_listener)
        m_listener(m_s);
}

void MockBackend::enter(Phase p, int seconds)
{
    m_s.phase = p;
    m_s.remainingSec = seconds;
    m_s.totalSec = seconds;
}

void MockBackend::command(const std::string &type, const Args &args)
{
    {   // same shape the socket client sends, so the Debug log looks alike
        Json j = Json::object();
        j.set("type", type);
        for (const auto &kv : args) j.set(kv.first, kv.second);
        rb::logIpc("->", j);
    }
    if (type == "config.reset") {
        m_settings = defaultSettings();
        applySettings();
        saveSettings();
        publishSettings();
        return;
    }
    if (type.rfind("network.", 0) == 0) {
        networkCommand(type, args);
        return;
    }
    if (type.rfind("module.", 0) == 0) {
        moduleCommand(type, args);
        return;
    }
    if (type == "settings.set") {
        auto k = args.find("key"), v = args.find("value");
        if (k != args.end() && k->second == "agent.token" && v != args.end()) {   // write-only: only a flag is kept
            m_settings["agent.tokenSet"].b = true;
            saveSettings();
            publishSettings();
            return;
        }
        auto cur = k == args.end() ? m_settings.end() : m_settings.find(k->second);
        if (cur == m_settings.end() || v == args.end())
            return;   // unknown key
        SettingValue &s = cur->second;
        if (s.type == SettingValue::Type::Bool) s.b = v->second == "true";
        else if (s.type == SettingValue::Type::Int) s.i = std::atoi(v->second.c_str());
        else s.s = v->second;
        applySettings();
        saveSettings();
        publishSettings();
        return;
    }
    if (type.rfind("pc.", 0) == 0) {
        pcCommand(type, args);
        return;
    }
    if (type == "pomodoro.start" && m_s.phase == Phase::Idle)
        enter(Phase::Focus, m_d.focus);
    else if (type == "pomodoro.pause" && m_s.phase == Phase::Focus)
        m_s.phase = Phase::Paused;
    else if (type == "pomodoro.resume" && m_s.phase == Phase::Paused)
        m_s.phase = Phase::Focus;
    else if (type == "pomodoro.stop" && m_s.phase != Phase::Idle) {
        m_s.phase = Phase::Idle;
        m_s.remainingSec = m_s.totalSec = 0;
    } else
        return;
    publish();
}

void MockBackend::tick()
{
    if (m_bootTicks > 0 && --m_bootTicks == 0) m_pc.online = true;
    walkPc();
    publishPc();
    if (m_scanTicks > 0 && --m_scanTicks == 0) {
        m_net.scanning = false;
        publishNetwork();
        if (m_netResultListener) m_netResultListener({"scan", "", true, "ok"});
    }
    bool moduleChanged = false;
    for (ModuleInfo &m : m_modules) {
        if (!m.updating) continue;
        moduleChanged = true;
        m.progress += 20;
        if (m.progress >= 100) { m.updating = false; m.progress = 0; m.fwVer = "1.3.0"; }
    }
    if (moduleChanged) publishModules();
    if (m_s.phase == Phase::Idle || m_s.phase == Phase::Paused)
        return;
    if (--m_s.remainingSec > 0) {
        publish();
        return;
    }
    if (m_s.phase == Phase::Focus) {
        ++m_s.todayCount;
        if (m_s.round % settingInt("pomodoro.rounds") == 0)
            enter(Phase::LongBreak, m_d.longBreak);
        else
            enter(Phase::ShortBreak, m_d.shortBreak);
    } else {   // a break ended
        ++m_s.round;
        if (settingBool("pomodoro.autoNext"))
            enter(Phase::Focus, m_d.focus);
        else {
            m_s.phase = Phase::Idle;
            m_s.remainingSec = m_s.totalSec = 0;
        }
    }
    publish();
}

// ---- demo data ----------------------------------------------------------------

void MockBackend::setWeatherListener(std::function<void(const WeatherSnapshot &)> fn)
{
    WeatherSnapshot w;
    w.tempC = 27.4; w.feelsC = 30.1; w.humidity = 72;
    w.condition = "partly"; w.description = "Partly cloudy"; w.city = "Taipei";
    w.updatedAtMs = rb::nowMs();
    static const struct { const char *code; int hi, lo; } days[] = {
        {"partly", 29, 24}, {"rain", 26, 23}, {"storm", 25, 22}, {"cloudy", 27, 23}, {"clear", 30, 24}, {"partly", 29, 25},
    };
    std::int64_t d = w.updatedAtMs;
    for (const auto &x : days) {
        w.forecast.push_back({d, x.code, x.hi, x.lo});
        d += 24LL * 3600 * 1000;
    }
    w.air = {true, 62, 18.4, 31.0};
    w.sun = {(w.updatedAtMs / 86400000) * 86400000 + (5 * 60 + 52) * 60000LL - 8 * 3600000LL, (w.updatedAtMs / 86400000) * 86400000 + (17 * 60 + 31) * 60000LL - 8 * 3600000LL};
    // the next 12 whole hours
    static const struct { const char *code; double temp; int rain; } hours[] = {
        {"partly", 28.0, 10}, {"cloudy", 26.6, 30}, {"rain", 25.2, 70}, {"rain", 24.1, 85}, {"cloudy", 24.6, 40}, {"partly", 25.8, 20},
        {"partly", 27.2, 10}, {"clear", 28.9, 5}, {"clear", 29.4, 0}, {"partly", 28.1, 10}, {"cloudy", 26.7, 35}, {"rain", 25.5, 60}};
    std::int64_t h = (w.updatedAtMs / 3600000 + 1) * 3600000;
    for (const auto &x : hours) {
        w.hourly.push_back({h, x.temp, x.code, x.rain});
        h += 3600000;
    }
    fn(w);
}

void MockBackend::setCalendarListener(std::function<void(const std::vector<CalendarEvent> &)> fn)
{
    const std::int64_t t0 = rb::nowMs(), min = 60 * 1000, day = 24 * 60 * min;
    fn({
        {"Sprint planning", t0 + 20 * min, t0 + 80 * min, "google", false},
        {"1:1 with Alex", t0 + 190 * min, t0 + 220 * min, "outlook", false},
        {"Prototype demo", t0 + day + 90 * min, t0 + day + 150 * min, "google", false},
        {"Supplier call", t0 + day + 300 * min, t0 + day + 390 * min, "outlook", false},
        {"Maker Faire Taipei", t0 + 2 * day, t0 + 3 * day, "google", true},
        {"Dentist", t0 + 4 * day, t0 + 4 * day + 60 * min, "outlook", false},
    });
}

void MockBackend::setTodoListener(std::function<void(const TodoSnapshot &)> fn)
{
    const std::int64_t now = rb::nowMs(), min = 60 * 1000, hour = 60 * min, day = 24 * hour;
    TodoSnapshot t;
    t.received = true;
    t.items = {
        {"Send invoice to client", "urgent", "inProgress", true, now - 2 * hour},   // overdue
        {"Review pull request", "high", "todo", true, now + 3 * hour},              // due today
        {"Order replacement filament for the printer", "normal", "todo", true, now + 2 * day},
        {"Water the plants", "low", "todo", false, 0},                             // no due date
        {"Prepare the quarterly planning document with the budget table, the risk list and the hiring plan", "normal", "todo", false, 0},
    };
    fn(t);
}

void MockBackend::setLauncherListener(std::function<void(const std::vector<LauncherApp> &)> fn)
{
    fn({{"calc", "Calculator", "calc"}, {"steam", "Steam", "gamepad"}, {"discord", "Discord", "chat"},
        {"browser", "Browser", "globe"}, {"notepad", "Notepad", "note"}, {"spotify", "Spotify", "music"}});
}

void MockBackend::setPcListener(std::function<void(const PcSnapshot &)> fn)
{
    m_pcListener = std::move(fn);
    if (m_pc.macros.empty()) {
        m_pc.infoName = "DESKTOP-RISER";
        m_pc.infoCpu = "AMD Ryzen 7 5800X";
        m_pc.infoGpu = "NVIDIA GeForce RTX 3070";
        m_pc.infoOs = "Windows 11 Pro 23H2";
        m_pc.ramTotalGB = 32;
        m_pc.volume = 45; m_pc.brightness = 70; m_pc.mic = 60;
        m_pc.macros = {{"mute", "Mute"}, {"screenshot", "Screenshot"}, {"lock", "Lock"}};
        walkPc();
    }
    publishPc();
}

void MockBackend::publishPc()
{
    if (m_pcListener)
        m_pcListener(m_pc);
}

// Random walk of the load numbers (a small LCG, so runs repeat)
void MockBackend::walkPc()
{
    auto step = [this](double v, double d, double lo, double hi) {
        m_seed = m_seed * 1664525u + 1013904223u;
        const double r = (double(m_seed >> 8) / double(1u << 24)) * 2 - 1;   // -1..1
        const double x = v + r * d;
        return x < lo ? lo : x > hi ? hi : x;
    };
    m_pc.cpu = step(m_pc.cpu ? m_pc.cpu : 30, 8, 3, 95);
    m_pc.gpu = step(m_pc.gpu ? m_pc.gpu : 20, 5, 1, 90);
    m_pc.ramUsedGB = step(m_pc.ramUsedGB ? m_pc.ramUsedGB : 14, 0.3, 8, 28);
    m_pc.cpuMHz = int(step(m_pc.cpuMHz ? m_pc.cpuMHz : 3800, 150, 2200, 4700));
    m_pc.gpuTemp = int(step(m_pc.gpuTemp > 0 ? m_pc.gpuTemp : 55, 2, 35, 85));
    m_pc.netDownMBs = step(m_pc.netDownMBs, 1.5, 0, 25);
    m_pc.netUpMBs = step(m_pc.netUpMBs, 0.5, 0, 6);
}

void MockBackend::pcCommand(const std::string &type, const Args &args)
{
    auto num = [&](const char *key) {
        auto it = args.find(key);
        return it == args.end() ? 0 : std::atoi(it->second.c_str());
    };
    if (type == "pc.volume") { m_pc.volume = num("value"); m_pc.muted = false; }
    else if (type == "pc.mic") { m_pc.mic = num("value"); m_pc.micMuted = false; }
    else if (type == "pc.micMute") { auto it = args.find("muted"); m_pc.micMuted = it != args.end() && it->second == "true"; }
    else if (type == "pc.brightness") m_pc.brightness = num("value");
    else if (type == "pc.shutdown" || type == "pc.reboot" || type == "pc.sleep") {
        m_pc.online = false;
        m_bootTicks = 6;
    } else if (type == "pc.lock" || type == "pc.logout") {
        // nothing to show in the mock
    } else if (type == "pc.macro") {
        auto it = args.find("id");
        if (it != args.end() && it->second == "mute")
            m_pc.muted = !m_pc.muted;
    } else
        return;
    publishPc();
}

// ---- network, modules, link -------------------------------------------------------

void MockBackend::setLinkListener(std::function<void(LinkState)> fn)
{
    fn(LinkState::Mock);
}

void MockBackend::setUpdateListener(std::function<void(const UpdateStatus &)> fn)
{
    m_updateListener = std::move(fn);
    m_updateListener(m_update);
}

void MockBackend::setUpdate(const UpdateStatus &u)
{
    m_update = u;
    if (m_updateListener) m_updateListener(m_update);
}

void MockBackend::setNetworkListener(std::function<void(const NetworkStatus &)> fn)
{
    m_netListener = std::move(fn);
    if (m_net.networks.empty()) {
        m_net.connected = true;
        m_net.ssid = "Home-5G";
        m_net.signal = 72;
        m_net.ip = "192.168.1.42";
        m_net.networks = {
            {"Home-5G", 72, "psk", true, true},
            {"Maker-Space", 55, "psk", true, false},
            {"Cafe", 38, "open", false, false},
            {"Neighbour-2.4", 21, "psk", false, false},
            {"Enterprise", 60, "unsupported", false, false},
        };
    }
    publishNetwork();
}

void MockBackend::setNetworkResultListener(std::function<void(const NetworkResult &)> fn)
{
    m_netResultListener = std::move(fn);
}

void MockBackend::publishNetwork()
{
    if (m_netListener)
        m_netListener(m_net);
}

void MockBackend::networkCommand(const std::string &type, const Args &args)
{
    auto get = [&](const char *k) {
        auto it = args.find(k);
        return it == args.end() ? std::string() : it->second;
    };
    auto result = [this](const char *op, const std::string &ssid, const char *code) {
        if (m_netResultListener)
            m_netResultListener({op, ssid, std::string(code) == "ok", code});
    };
    if (type == "network.scan") {
        m_net.scanning = true;
        m_scanTicks = 2;
        publishNetwork();
    } else if (type == "network.connect") {
        const std::string ssid = get("ssid"), pw = get("password");
        WifiNetwork *n = nullptr;
        for (WifiNetwork &w : m_net.networks) if (w.ssid == ssid) n = &w;
        if (!n) return result("connect", ssid, "not_found");
        if (n->security == "psk" && !n->saved && (pw.empty() || pw == "wrongpass"))
            return result("connect", ssid, "auth_failed");
        for (WifiNetwork &w : m_net.networks) w.active = false;
        n->active = n->saved = true;
        m_net.connected = true;
        m_net.wired = false;
        m_net.ssid = ssid;
        m_net.signal = n->signal;
        publishNetwork();
        result("connect", ssid, "ok");
    } else if (type == "network.forget") {
        const std::string ssid = get("ssid");
        for (WifiNetwork &w : m_net.networks) {
            if (w.ssid != ssid) continue;
            if (w.active) { m_net.connected = false; m_net.ssid.clear(); m_net.signal = 0; }
            w.saved = w.active = false;
        }
        publishNetwork();
        result("forget", ssid, "ok");
    }
}

void MockBackend::setModuleListener(std::function<void(const std::vector<ModuleInfo> &)> fn)
{
    m_moduleListener = std::move(fn);
    if (m_modules.empty())
    {
        m_modules.push_back({"usb-1.1", "Sensor hub", "1.0.3", false, 0});
        m_modules.push_back({"usb-1.2", "Light bar", "1.0.3", false, 0});
        m_modules.push_back({"usb-1.3", "Audio dock", "1.0.3", false, 0});
    }
    publishModules();
}

void MockBackend::publishModules()
{
    if (m_moduleListener)
        m_moduleListener(m_modules);
}

void MockBackend::moduleCommand(const std::string &type, const Args &args)
{
    auto it = args.find("id");
    if (type != "module.update" || it == args.end())
        return;
    for (ModuleInfo &m : m_modules)
        if (m.id == it->second && !m.updating) {
            m.updating = true;
            m.progress = 0;
        }
    publishModules();
}
