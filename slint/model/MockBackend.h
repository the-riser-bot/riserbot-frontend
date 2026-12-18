// MockBackend.h - in-process stand-in for riserbotd.
//
//   Pomodoro: start -> Focus --tick x total--> ShortBreak (LongBreak every 4th) --tick--> Idle, round++
//             pause/resume toggle Focus <-> Paused; stop returns to Idle from anywhere
//   Weather, calendar, launcher apps, PC status: fixed demo data, published when a listener is set
//
// No Slint, no Qt: the owner calls tick() once a second.
#pragma once
#include "Backend.h"

class MockBackend : public IBackend {
public:
    struct Durations { int focus = 25 * 60; int shortBreak = 5 * 60; int longBreak = 15 * 60; };

    MockBackend();
    // Fixed phase lengths in seconds (tests); the settings then do not change them. Auto-next is off.
    explicit MockBackend(Durations d);

    void command(const std::string &type, const Args &args = {}) override;
    void setPomodoroListener(std::function<void(const PomodoroSnapshot &)> fn) override;
    void setWeatherListener(std::function<void(const WeatherSnapshot &)> fn) override;
    void setCalendarListener(std::function<void(const std::vector<CalendarEvent> &)> fn) override;
    void setLauncherListener(std::function<void(const std::vector<LauncherApp> &)> fn) override;
    void setPcListener(std::function<void(const PcSnapshot &)> fn) override;
    void addSettingsListener(std::function<void(const SettingsMap &)> fn) override;
    void tick();   // one second passed

private:
    void publish();
    void publishPc();
    void walkPc();
    void pcCommand(const std::string &type, const Args &args);
    void enter(PomodoroSnapshot::Phase p, int seconds);

    void applySettings();
    void publishSettings();
    int settingInt(const char *key) const;
    bool settingBool(const char *key) const;

    Durations m_d;
    bool m_fixedDurations = false;
    SettingsMap m_settings;
    std::vector<std::function<void(const SettingsMap &)>> m_settingsListeners;
    PomodoroSnapshot m_s;
    std::function<void(const PomodoroSnapshot &)> m_listener;
    PcSnapshot m_pc;
    std::function<void(const PcSnapshot &)> m_pcListener;
    unsigned m_seed = 12345;
};
