// MockBackend.cpp - see MockBackend.h for the state flow and the demo data.
#include "MockBackend.h"
#include "TimeFormat.h"

#include <cstdlib>

using Phase = PomodoroSnapshot::Phase;

namespace {

SettingsMap defaultSettings()
{
    using V = SettingValue;
    return {
        {"weather.units", V::ofString("metric")},
        {"weather.interval", V::ofInt(15)},
        {"weather.city", V::ofString("Taipei")},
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
        {"system.nightFrom", V::ofInt(22)},
        {"system.nightTo", V::ofInt(7)},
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
    if (type == "settings.set") {
        auto k = args.find("key"), v = args.find("value");
        auto cur = k == args.end() ? m_settings.end() : m_settings.find(k->second);
        if (cur == m_settings.end() || v == args.end())
            return;   // unknown key
        SettingValue &s = cur->second;
        if (s.type == SettingValue::Type::Bool) s.b = v->second == "true";
        else if (s.type == SettingValue::Type::Int) s.i = std::atoi(v->second.c_str());
        else s.s = v->second;
        applySettings();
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
    walkPc();
    publishPc();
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
    else if (type == "pc.macro") {
        auto it = args.find("id");
        if (it != args.end() && it->second == "mute")
            m_pc.muted = !m_pc.muted;
    } else
        return;
    publishPc();
}
