// MockBackend.h - in-process stand-in for riserbotd.
//
//   Pomodoro: start -> Focus --tick x total--> ShortBreak (LongBreak every 4th) --tick--> Idle, round++
//             pause/resume toggle Focus <-> Paused; stop returns to Idle from anywhere
//   Weather, calendar, todo, launcher apps, PC status: fixed demo data, published when a listener is set
//   Network: a scan takes 2 ticks; connect works with any password except "wrongpass"; saved networks reconnect
//   Modules: one demo module; module.update runs 5 ticks. PC power commands switch the PC off for 6 ticks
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
    void setTodoListener(std::function<void(const TodoSnapshot &)> fn) override;
    void setMediaListener(std::function<void(const MediaSnapshot &)> fn) override;
    void setLauncherListener(std::function<void(const std::vector<LauncherApp> &)> fn) override;
    void setPcListener(std::function<void(const PcSnapshot &)> fn) override;
    void addSettingsListener(std::function<void(const SettingsMap &)> fn) override;
    void setNetworkListener(std::function<void(const NetworkStatus &)> fn) override;
    void setNetworkResultListener(std::function<void(const NetworkResult &)> fn) override;
    void setModuleListener(std::function<void(const std::vector<ModuleInfo> &)> fn) override;
    void setLinkListener(std::function<void(LinkState)> fn) override;
    void setUpdateListener(std::function<void(const UpdateStatus &)> fn) override;
    // Demo / screenshots: pretend riserbotd reported this update state (main.cpp --update)
    void setUpdate(const UpdateStatus &u);
    void tick();   // one second passed
    // Keep the settings in this JSON file: loaded now (known keys only), saved after every change. "" = off.
    void setStorePath(const std::string &path);

private:
    void publish();
    void publishPc();
    void walkPc();
    void pcCommand(const std::string &type, const Args &args);
    void networkCommand(const std::string &type, const Args &args);
    void moduleCommand(const std::string &type, const Args &args);
    void publishNetwork();
    void publishModules();
    void enter(PomodoroSnapshot::Phase p, int seconds);

    void applySettings();
    void saveSettings() const;
    void publishSettings();
    int settingInt(const char *key) const;
    bool settingBool(const char *key) const;

    Durations m_d;
    bool m_fixedDurations = false;
    SettingsMap m_settings;
    std::string m_storePath;
    std::vector<std::function<void(const SettingsMap &)>> m_settingsListeners;
    PomodoroSnapshot m_s;
    std::function<void(const PomodoroSnapshot &)> m_listener;
    MediaSnapshot m_media;
    std::function<void(const MediaSnapshot &)> m_mediaListener;
    PcSnapshot m_pc;
    std::function<void(const PcSnapshot &)> m_pcListener;
    NetworkStatus m_net;
    std::function<void(const NetworkStatus &)> m_netListener;
    std::function<void(const NetworkResult &)> m_netResultListener;
    int m_scanTicks = 0;
    std::vector<ModuleInfo> m_modules;
    std::function<void(const std::vector<ModuleInfo> &)> m_moduleListener;
    UpdateStatus m_update;
    std::function<void(const UpdateStatus &)> m_updateListener;
    int m_bootTicks = 0;   // PC comes back this many ticks after a power command
    unsigned m_seed = 12345;
};
