// SettingsViewModel.cpp - see SettingsViewModel.h.
#include "SettingsViewModel.h"
#include "app.h"
#include "I18n.h"
#include "SysInfo.h"

#include <chrono>
#include <cstdio>
#include <cstdlib>
#include <ctime>

namespace {

const SettingValue kNone;

const SettingValue &get(const SettingsMap &m, const char *k)
{
    auto it = m.find(k);
    return it == m.end() ? kNone : it->second;
}

slint::SharedString str(const SettingsMap &m, const char *k) { return slint::SharedString(get(m, k).s); }

}   // namespace

SettingsViewModel::SettingsViewModel(MainWindow &ui, IBackend &backend) : m_ui(ui), m_backend(backend)
{
    auto &g = ui.global<SettingsVM>();
    g.on_set_bool([this](slint::SharedString key, bool v) {
        auto it = m_s.find(std::string(key));
        if (it == m_s.end()) return;
        it->second.b = v;   // optimistic; the backend value overwrites
        apply();
        m_backend.command("settings.set", {{"key", std::string(key)}, {"value", v ? "true" : "false"}});
    });
    g.on_set_choice([this](slint::SharedString key, slint::SharedString value) {
        auto it = m_s.find(std::string(key));
        if (it == m_s.end()) return;
        if (it->second.type == SettingValue::Type::Int) it->second.i = std::atoi(std::string(value).c_str());
        else it->second.s = std::string(value);
        apply();
        m_backend.command("settings.set", {{"key", std::string(key)}, {"value", std::string(value)}});
    });

    g.on_set_int([this](slint::SharedString key, int v) {
        auto it = m_s.find(std::string(key));
        if (it == m_s.end()) return;
        it->second.i = v;
        apply();
        m_backend.command("settings.set", {{"key", std::string(key)}, {"value", std::to_string(v)}});
    });
    // write-only: the token goes to the backend and is never kept here; only the backend's "set" flag comes back
    g.on_set_agent_token([this](slint::SharedString token) {
        m_backend.command("settings.set", {{"key", "agent.token"}, {"value", std::string(token)}});
    });
    g.on_reset_defaults([this] { m_backend.command("config.reset"); });

    {
        const rb::SysInfo si = rb::readSysInfo();
        g.set_about_system(slint::SharedString(si.osVersion));
        g.set_about_version(RB_VERSION);
        g.set_about_backend("-");   // LinkViewModel fills it: "Mock" or the riserbotd version
        g.set_about_build(slint::SharedString(std::string(__DATE__) + " " + __TIME__));   // when this file was last compiled
        g.set_about_board(slint::SharedString(si.board));
        g.set_about_cpu(slint::SharedString(si.cpu));
        g.set_about_memory(slint::SharedString(si.memory));
        g.set_about_host(slint::SharedString(si.host));
        g.set_about_os(slint::SharedString(si.osName));
    }

    backend.addSettingsListener([this](const SettingsMap &m) {
        m_s = m;
        apply();
    });
    m_timer.start(slint::TimerMode::Repeated, std::chrono::minutes(1), [this] { applyTheme(); });
}

void SettingsViewModel::apply()
{
    auto &g = m_ui.global<SettingsVM>();
    {
        const std::string loc = get(m_s, "locale").s;
        if (!loc.empty()) rb::setLocale(loc);   // the UI language follows the setting (Translator and ViewModels re-render)
    }
    g.set_weather_units(str(m_s, "weather.units"));
    g.set_weather_interval(get(m_s, "weather.interval").i);
    g.set_weather_city(str(m_s, "weather.city"));
    {
        auto num = [this](const char *k) -> std::string {
            const SettingValue &v = get(m_s, k);
            if (v.type != SettingValue::Type::Double) return {};
            char b[32];
            std::snprintf(b, sizeof b, "%.3f", v.d);
            return b;
        };
        const std::string lat = num("weather.lat"), lon = num("weather.lon");
        g.set_weather_coords(lat.empty() || lon.empty() ? slint::SharedString() : slint::SharedString(lat + ", " + lon));
    }
    g.set_pc_token_set(get(m_s, "agent.tokenSet").b);
    g.set_calendar_google(get(m_s, "calendar.google").b);
    g.set_calendar_outlook(get(m_s, "calendar.outlook").b);
    g.set_calendar_remind(get(m_s, "calendar.remind").i);
    g.set_calendar_sound(get(m_s, "calendar.sound").b);
    g.set_pomodoro_focus(get(m_s, "pomodoro.focus").i);
    g.set_pomodoro_short(get(m_s, "pomodoro.short").i);
    g.set_pomodoro_long(get(m_s, "pomodoro.long").i);
    g.set_pomodoro_rounds(get(m_s, "pomodoro.rounds").i);
    g.set_pomodoro_auto_next(get(m_s, "pomodoro.autoNext").b);
    g.set_pomodoro_sound(get(m_s, "pomodoro.sound").b);
    g.set_pc_confirm_power(get(m_s, "pc.confirmPower").b);
    g.set_appearance_mode(str(m_s, "appearance.mode"));
    g.set_appearance_accent(str(m_s, "appearance.accent"));
    g.set_locale(str(m_s, "locale"));
    g.set_appearance_clock_font(str(m_s, "appearance.clockFont"));
    g.set_system_brightness(get(m_s, "system.brightness").i);
    g.set_system_lock_after(get(m_s, "system.lockAfter").i);
    g.set_system_night_dim(get(m_s, "system.nightDim").b);
    g.set_system_night_from(get(m_s, "system.nightFrom").i);
    g.set_system_night_to(get(m_s, "system.nightTo").i);
    g.set_system_timezone(str(m_s, "system.timezone"));
#ifndef _WIN32
    {
        // localtime_r() in the clock and calendar follows TZ; riserbotd sets /etc/localtime for the rest of the system
        const std::string tz = get(m_s, "system.timezone").s;
        if (!tz.empty()) {
            setenv("TZ", tz.c_str(), 1);
            tzset();
        }
    }
#endif
    g.set_system_backend(str(m_s, "system.backend"));
    applyTheme();
}

void SettingsViewModel::applyTheme()
{
    const std::string mode = get(m_s, "appearance.mode").s;
    bool dark = mode != "light";
    if (mode == "auto") {
        const std::time_t t = std::time(nullptr);
        std::tm tm{};
#ifdef _WIN32
        localtime_s(&tm, &t);
#else
        localtime_r(&t, &tm);
#endif
        const int from = get(m_s, "system.nightFrom").i, to = get(m_s, "system.nightTo").i, h = tm.tm_hour;
        dark = from > to ? (h >= from || h < to) : (h >= from && h < to);
    }
    auto &p = m_ui.global<Palette>();
    p.set_dark(dark);
    p.set_accent(str(m_s, "appearance.accent"));
}
