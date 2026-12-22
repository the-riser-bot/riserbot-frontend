// SocketBackend.h - IBackend over the riserbotd Unix socket (NDJSON, ipc.schema.json). No Slint, no Qt.
//
//   poll() every ~50 ms (the owner's timer; no threads)
//     |
//     +-- no socket: wait for the back-off (500/1000/2000/5000 ms), connect, send hello
//     |        failed --> LinkState::Offline, try again later
//     v
//   read bytes --> split at '\n' (a line over 64 KiB closes the link) --> parse --> log "<-" --> dispatch by type
//     hello.ack (proto 1) --> ready, LinkState::Online, back-off resets     disconnect --> Offline, reconnect
//     state messages --> snapshots --> listeners (same ones MockBackend feeds)
//   command(type, args) --> JSON line "->" (dropped while not ready or while a message is being applied)
//
// Commands are the protocol names: pomodoro.start, pc.volume {value}, pc.shutdown, network.connect {ssid,password},
// module.update {id}, app.launch {id}, weather.refresh. "settings.set" {key,value} is sent as config.set {values:{key:..}}.
#pragma once
#include "Backend.h"
#include "Json.h"
#include "UnixSocket.h"

#include <cstdint>
#include <string>

class SocketBackend : public IBackend {
public:
    static constexpr int kProto = 1;
    static constexpr size_t kMaxLine = 64 * 1024;

    explicit SocketBackend(std::string path, std::string clientVersion = "slint");

    void poll(std::int64_t nowMs);   // call regularly; nowMs from any monotonic clock
    bool ready() const { return m_ready; }
    static int backoffMs(int attempt);

    void command(const std::string &type, const Args &args = {}) override;
    std::string backendVersion() const override { return m_backendVersion; }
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

private:
    void connectNow(std::int64_t now);
    void disconnect(std::int64_t now);
    void handleLine(const std::string &line, std::int64_t now);
    void dispatch(const std::string &type, const Json &m, std::int64_t now);
    void send(const Json &obj);
    void setLink(LinkState s);
    void publishWeather();
    void publishPc();
    void publishSettings();
    void publishModules();

    std::string m_path, m_version, m_backendVersion;
    UnixSocket m_sock;
    std::string m_buf;
    bool m_ready = false, m_applying = false;
    int m_attempt = 0;
    std::int64_t m_nextTry = 0;
    LinkState m_link = LinkState::Offline;

    PomodoroSnapshot m_pom;
    WeatherSnapshot m_weather;
    bool m_hasWeather = false;
    std::vector<CalendarEvent> m_events;
    TodoSnapshot m_todo;
    MediaSnapshot m_media;
    std::vector<LauncherApp> m_apps;
    PcSnapshot m_pc;
    SettingsMap m_settings;
    NetworkStatus m_net;
    std::vector<ModuleInfo> m_modules;
    UpdateStatus m_update;

    std::function<void(const PomodoroSnapshot &)> m_pomL;
    std::function<void(const WeatherSnapshot &)> m_weatherL;
    std::function<void(const std::vector<CalendarEvent> &)> m_calL;
    std::function<void(const TodoSnapshot &)> m_todoL;
    std::function<void(const MediaSnapshot &)> m_mediaL;
    std::function<void(const std::vector<LauncherApp> &)> m_appsL;
    std::function<void(const PcSnapshot &)> m_pcL;
    std::vector<std::function<void(const SettingsMap &)>> m_settingsL;
    std::function<void(const NetworkStatus &)> m_netL;
    std::function<void(const NetworkResult &)> m_netResultL;
    std::function<void(const std::vector<ModuleInfo> &)> m_modL;
    std::function<void(LinkState)> m_linkL;
    std::function<void(const UpdateStatus &)> m_updateL;
};
