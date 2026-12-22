// SocketBackend.cpp - see SocketBackend.h.
#include "SocketBackend.h"
#include "DebugLog.h"
#include "LocalIp.h"

#include <algorithm>
#include <cstdlib>

namespace {

SettingValue toSetting(const Json &v)
{
    if (v.isBool()) return SettingValue::ofBool(v.flag());
    if (v.isNumber()) return v.isIntegral() ? SettingValue::ofInt(v.integer()) : SettingValue::ofDouble(v.num());
    return SettingValue::ofString(v.str());
}

// Command arguments are strings in IBackend; the protocol wants numbers and booleans for most of them.
Json typedArg(const std::string &key, const std::string &v)
{
    if (key == "ssid" || key == "password" || key == "id" || key == "key") return Json(v);
    if (v == "true") return Json(true);
    if (v == "false") return Json(false);
    char *end = nullptr;
    const double d = std::strtod(v.c_str(), &end);
    if (!v.empty() && end == v.c_str() + v.size()) return Json(d);
    return Json(v);
}

// Standard base64 (RFC 4648), padding optional. False on any other character.
bool decodeBase64(const std::string &in, std::string &out)
{
    out.clear();
    unsigned acc = 0;
    int bits = 0;
    for (const char c : in) {
        int v;
        if (c >= 'A' && c <= 'Z') v = c - 'A';
        else if (c >= 'a' && c <= 'z') v = c - 'a' + 26;
        else if (c >= '0' && c <= '9') v = c - '0' + 52;
        else if (c == '+') v = 62;
        else if (c == '/') v = 63;
        else if (c == '=') break;
        else return false;
        acc = (acc << 6) | unsigned(v);
        bits += 6;
        if (bits >= 8) {
            bits -= 8;
            out.push_back(char((acc >> bits) & 0xFF));
        }
    }
    return true;
}

}   // namespace

SocketBackend::SocketBackend(std::string path, std::string clientVersion)
    : m_path(std::move(path)), m_version(std::move(clientVersion))
{
    m_pc.online = false;
}

int SocketBackend::backoffMs(int attempt)
{
    static constexpr int steps[] = {500, 1000, 2000, 5000};
    return steps[std::clamp(attempt, 0, 3)];
}

void SocketBackend::setLink(LinkState s)
{
    if (s == m_link && m_linkL) return;
    m_link = s;
    if (m_linkL) m_linkL(s);
}

// ---- connection -----------------------------------------------------------------

void SocketBackend::poll(std::int64_t now)
{
    if (!m_sock.valid()) {
        if (now >= m_nextTry) connectNow(now);
        return;
    }
    char buf[4096];
    for (;;) {
        const int n = m_sock.recvSome(buf, sizeof buf, 0);
        if (n == 0) break;
        if (n < 0) { disconnect(now); return; }
        m_buf.append(buf, size_t(n));
        for (;;) {
            const size_t nl = m_buf.find('\n');
            if (nl == std::string::npos) break;
            std::string line = m_buf.substr(0, nl);
            m_buf.erase(0, nl + 1);
            if (line.size() > kMaxLine) {
                rb::log(rb::LogLevel::Warning, "riserbotd line too long, closing");
                disconnect(now);
                return;
            }
            handleLine(line, now);
            if (!m_sock.valid()) return;
        }
        if (m_buf.size() > kMaxLine) {
            rb::log(rb::LogLevel::Warning, "riserbotd line too long, closing");
            disconnect(now);
            return;
        }
    }
}

void SocketBackend::connectNow(std::int64_t now)
{
    if (!m_sock.connectTo(m_path)) {
        m_nextTry = now + backoffMs(m_attempt++);
        setLink(LinkState::Offline);
        return;
    }
    m_buf.clear();   // the back-off resets on hello.ack, not here: a server that accepts and hangs up must not pin 0.5 s
    Json hello = Json::object();
    hello.set("type", "hello").set("proto", kProto).set("client", "riserbot-frontend").set("version", m_version);
    send(hello);
}

void SocketBackend::disconnect(std::int64_t now)
{
    m_sock.close();
    m_buf.clear();
    m_ready = false;
    m_nextTry = now + backoffMs(m_attempt++);
    m_pc.online = false;
    publishPc();
    m_update = {};   // the update state belongs to the connection: unknown while riserbotd is away
    if (m_updateL) m_updateL(m_update);
    setLink(LinkState::Offline);
}

void SocketBackend::send(const Json &obj)
{
    rb::logIpc("->", obj);
    const std::string line = obj.dump() + "\n";
    if (!m_sock.sendAll(line.data(), line.size()))
        rb::log(rb::LogLevel::Warning, "riserbotd: send failed");
}

void SocketBackend::command(const std::string &type, const Args &args)
{
    if (!m_ready || m_applying) return;   // not connected: dropped, not queued
    Json o = Json::object();
    if (type == "settings.set") {
        auto k = args.find("key"), v = args.find("value");
        if (k == args.end() || v == args.end()) return;
        auto cur = m_settings.find(k->second);
        Json value = Json(v->second);
        if (cur != m_settings.end()) {
            if (cur->second.type == SettingValue::Type::Bool) value = Json(v->second == "true");
            else if (cur->second.type == SettingValue::Type::Int) value = Json(std::atoi(v->second.c_str()));
        }
        o.set("type", "config.set").set("values", Json::object().set(k->second, value));
    } else {
        o.set("type", type);
        for (const auto &kv : args) o.set(kv.first, typedArg(kv.first, kv.second));
    }
    send(o);
}

// ---- incoming ---------------------------------------------------------------------

void SocketBackend::handleLine(const std::string &line, std::int64_t now)
{
    Json m;
    if (!Json::parse(line, m) || !m.isObject()) {
        rb::log(rb::LogLevel::Warning, "riserbotd: bad line ignored: " + line.substr(0, 80));
        return;
    }
    rb::logIpc("<-", m);
    const std::string type = m["type"].str();
    if (type.empty()) {
        rb::log(rb::LogLevel::Warning, "riserbotd: message without type ignored");
        return;
    }
    m_applying = true;
    dispatch(type, m, now);
    m_applying = false;
}

void SocketBackend::dispatch(const std::string &type, const Json &m, std::int64_t now)
{
    using Phase = PomodoroSnapshot::Phase;
    if (type == "hello.ack") {
        if (m["proto"].integer() != kProto) {
            rb::log(rb::LogLevel::Warning, "riserbotd proto mismatch");
            disconnect(now);
            return;
        }
        m_ready = true;
        m_attempt = 0;
        m_backendVersion = m["version"].str();
        setLink(LinkState::Online);
    } else if (type == "sync.done") {
        // nothing to do: every message is applied as it arrives
    } else if (type == "error") {
        rb::log(rb::LogLevel::Warning, "riserbotd error: " + m["code"].str());
    } else if (type == "config.snapshot" || type == "config.changed") {
        if (type == "config.snapshot") m_settings.clear();
        for (const auto &kv : m["values"].members()) m_settings[kv.first] = toSetting(kv.second);
        if (m_settings.count("weather.city")) m_weather.city = m_settings["weather.city"].s;
        publishSettings();
        if (m_hasWeather) publishWeather();
    } else if (type == "network.status") {
        m_net.connected = m["connected"].flag();
        m_net.wired = m["wired"].flag();
        m_net.ssid = m["ssid"].str();
        m_net.signal = m["signal"].integer();
        m_net.ip = (m_net.connected || m_net.wired) ? rb::localIp() : std::string();   // the protocol carries no IP; read the NIC like the Qt UI
        if (m_netL) m_netL(m_net);
    } else if (type == "network.list") {
        m_net.scanning = m["scanning"].flag();
        if (!m_net.scanning || !m["networks"].items().empty()) {   // while scanning keep the old list
            m_net.networks.clear();
            for (const Json &n : m["networks"].items())
                m_net.networks.push_back({n["ssid"].str(), n["signal"].integer(), n["security"].str(),
                                          n["saved"].flag(), n["active"].flag()});
        }
        if (m_netL) m_netL(m_net);
    } else if (type == "network.result") {
        if (m_netResultL) m_netResultL({m["op"].str(), m["ssid"].str(), m["ok"].flag(), m["code"].str()});
    } else if (type == "pc.connection") {
        m_pc.online = m["online"].flag();
        publishPc();
    } else if (type == "pc.stats") {
        m_pc.cpu = m["cpu"].num();
        m_pc.gpu = m["gpu"].num();
        m_pc.ramUsedGB = m["ramUsedGB"].num();
        m_pc.ramTotalGB = m["ramTotalGB"].num();
        m_pc.cpuMHz = m["cpuMHz"].integer(0);
        m_pc.gpuTemp = m["gpuTemp"].integer(-1);   // null -> -1 (unknown)
        m_pc.netDownMBs = m["down"].num();
        m_pc.netUpMBs = m["up"].num();
        publishPc();
    } else if (type == "pc.info") {
        m_pc.infoName = m["name"].str();
        m_pc.infoCpu = m["cpu"].str();
        m_pc.infoGpu = m["gpu"].str();
        m_pc.infoOs = m["os"].str();
        publishPc();
    } else if (type == "pc.levels") {
        m_pc.volume = m["volume"].integer();
        m_pc.brightness = m["brightness"].integer();
        m_pc.muted = m["muted"].flag();
        m_pc.mic = m["mic"].integer();
        m_pc.micMuted = m["micMuted"].flag();
        publishPc();
    } else if (type == "pc.macros") {
        m_pc.macros.clear();
        for (const Json &x : m["macros"].items()) m_pc.macros.push_back({x["id"].str(), x["name"].str()});
        publishPc();
    } else if (type == "pc.history") {
        // not shown by the Slint UI yet
    } else if (type == "pomodoro.state") {
        const std::string s = m["state"].str();
        if (s == "idle") m_pom.phase = Phase::Idle;
        else if (s == "focus") m_pom.phase = Phase::Focus;
        else if (s == "paused") m_pom.phase = Phase::Paused;
        else if (s == "short_break") m_pom.phase = Phase::ShortBreak;
        else if (s == "long_break") m_pom.phase = Phase::LongBreak;
        else {
            rb::log(rb::LogLevel::Warning, "riserbotd: unknown pomodoro state ignored: " + s);
            return;
        }
        m_pom.remainingSec = m["remaining"].integer();
        m_pom.totalSec = m["total"].integer();
        m_pom.round = m["round"].integer(1);
        m_pom.todayCount = m["today"].integer();
        if (m_pomL) m_pomL(m_pom);
    } else if (type == "weather.current") {
        m_weather.tempC = m["temp"].num();
        m_weather.feelsC = m["feels"].num();
        m_weather.humidity = m["humidity"].integer();
        m_weather.condition = m["condition"].str();
        m_weather.description = m["description"].str();
        publishWeather();
    } else if (type == "weather.forecast") {
        m_weather.forecast.clear();
        for (const Json &d : m["days"].items())
            m_weather.forecast.push_back({d["dayMs"].int64(), d["code"].str(), d["hi"].integer(), d["lo"].integer()});
        publishWeather();
    } else if (type == "weather.updated") {
        m_weather.updatedAtMs = m["updatedMs"].int64();
        m_weather.stale = m["stale"].flag();
        publishWeather();
    } else if (type == "weather.hourly") {
        m_weather.hourly.clear();
        for (const Json &h : m["hours"].items()) m_weather.hourly.push_back({h["tMs"].int64(), h["temp"].num(), h["code"].str(), h["rain"].isNumber() ? h["rain"].integer() : -1});
        publishWeather();
    } else if (type == "weather.sun") {
        m_weather.sun = {m["sunriseMs"].isNumber() ? m["sunriseMs"].int64() : 0, m["sunsetMs"].isNumber() ? m["sunsetMs"].int64() : 0};
        publishWeather();
    } else if (type == "weather.air") {
        m_weather.air = {true, m["aqi"].integer(), m["pm25"].isNumber() ? m["pm25"].num() : -1, m["pm10"].isNumber() ? m["pm10"].num() : -1};
        publishWeather();
    } else if (type == "system.update") {
        const std::string s = m["state"].str();
        using St = UpdateStatus::State;
        if (s == "idle") m_update.state = St::Idle;
        else if (s == "updating") m_update.state = St::Updating;
        else if (s == "done") m_update.state = St::Done;
        else if (s == "failed") m_update.state = St::Failed;
        else {
            rb::log(rb::LogLevel::Warning, "riserbotd: unknown update state ignored: " + s);
            return;
        }
        m_update.percent = std::clamp(m["percent"].integer(), 0, 100);
        if (m_updateL) m_updateL(m_update);
    } else if (type == "calendar.events") {
        m_events.clear();
        for (const Json &e : m["events"].items())
            m_events.push_back({e["title"].str(), e["startMs"].int64(), e["endMs"].int64(), e["source"].str(), e["allDay"].flag()});
        if (m_calL) m_calL(m_events);
    } else if (type == "todo.list") {
        // whole list, replaces the previous one; an empty list is valid and clears it
        m_todo.received = true;
        m_todo.items.clear();
        for (const Json &t : m["todos"].items()) {
            TodoItem item{t["title"].str(), t["priority"].str(), t["status"].str()};
            if (t["dueMs"].isNumber()) {   // dueMs is optional (contract: integer when present): absent = no due date
                item.hasDue = true;
                item.dueMs = t["dueMs"].int64();
            }
            m_todo.items.push_back(std::move(item));
        }
        if (m_todoL) m_todoL(m_todo);
    } else if (type == "media.state") {
        // whole state, replaces the previous one; active:false clears it (the cover goes with it)
        m_media = MediaSnapshot{};
        m_media.received = true;
        m_media.active = m["active"].flag();
        if (m_media.active) {
            m_media.stale = m["stale"].flag();
            m_media.app = m["app"].str();
            m_media.title = m["title"].str();
            m_media.artist = m["artist"].str();
            m_media.album = m["album"].str();
            m_media.playing = m["playing"].flag();
            m_media.durationMs = std::max<std::int64_t>(0, m["durationMs"].int64());
            m_media.positionMs = std::clamp<std::int64_t>(m["positionMs"].int64(), 0, m_media.durationMs > 0 ? m_media.durationMs : INT64_MAX);
            if (m["art"].isString() && !decodeBase64(m["art"].str(), m_media.artJpeg)) m_media.artJpeg.clear();   // bad cover: show the default
        }
        if (m_mediaL) m_mediaL(m_media);
    } else if (type == "launcher.catalog") {
        m_apps.clear();
        for (const Json &a : m["apps"].items()) m_apps.push_back({a["id"].str(), a["name"].str(), a["icon"].str()});
        if (m_appsL) m_appsL(m_apps);
    } else if (type == "module.attached") {
        m_modules.erase(std::remove_if(m_modules.begin(), m_modules.end(), [&](const ModuleInfo &x) { return x.id == m["id"].str(); }), m_modules.end());
        m_modules.push_back({m["id"].str(), m["moduleType"].str(), m["fwVer"].str(), false, 0});
        publishModules();
    } else if (type == "module.detached") {
        m_modules.erase(std::remove_if(m_modules.begin(), m_modules.end(), [&](const ModuleInfo &x) { return x.id == m["id"].str(); }), m_modules.end());
        publishModules();
    } else if (type == "module.update.progress") {
        for (ModuleInfo &x : m_modules) if (x.id == m["id"].str()) { x.updating = true; x.progress = m["progress"].integer(); }
        publishModules();
    } else if (type == "module.update.result") {
        for (ModuleInfo &x : m_modules) {
            if (x.id != m["id"].str()) continue;
            x.updating = false;
            x.progress = 0;
            if (m["ok"].flag()) x.fwVer = m["fwVer"].str();
            else rb::log(rb::LogLevel::Warning, "riserbotd: module update failed: " + m["error"].str());
        }
        publishModules();
    } else if (type == "app.launch.result") {
        if (!m["ok"].flag()) rb::log(rb::LogLevel::Warning, "app launch failed: " + m["id"].str());
    } else {
        rb::log(rb::LogLevel::Warning, "riserbotd: unknown message type ignored: " + type);
    }
}

// ---- listeners --------------------------------------------------------------------

void SocketBackend::publishWeather() { m_hasWeather = true; if (m_weatherL) m_weatherL(m_weather); }
void SocketBackend::publishPc() { if (m_pcL) m_pcL(m_pc); }
void SocketBackend::publishModules() { if (m_modL) m_modL(m_modules); }
void SocketBackend::publishSettings() { for (auto &l : m_settingsL) l(m_settings); }

void SocketBackend::setPomodoroListener(std::function<void(const PomodoroSnapshot &)> fn) { m_pomL = std::move(fn); m_pomL(m_pom); }
void SocketBackend::setWeatherListener(std::function<void(const WeatherSnapshot &)> fn) { m_weatherL = std::move(fn); if (m_hasWeather) m_weatherL(m_weather); }
void SocketBackend::setCalendarListener(std::function<void(const std::vector<CalendarEvent> &)> fn) { m_calL = std::move(fn); m_calL(m_events); }
void SocketBackend::setTodoListener(std::function<void(const TodoSnapshot &)> fn) { m_todoL = std::move(fn); m_todoL(m_todo); }
void SocketBackend::setMediaListener(std::function<void(const MediaSnapshot &)> fn) { m_mediaL = std::move(fn); m_mediaL(m_media); }
void SocketBackend::setLauncherListener(std::function<void(const std::vector<LauncherApp> &)> fn) { m_appsL = std::move(fn); m_appsL(m_apps); }
void SocketBackend::setPcListener(std::function<void(const PcSnapshot &)> fn) { m_pcL = std::move(fn); m_pcL(m_pc); }
void SocketBackend::addSettingsListener(std::function<void(const SettingsMap &)> fn) { m_settingsL.push_back(std::move(fn)); m_settingsL.back()(m_settings); }
void SocketBackend::setNetworkListener(std::function<void(const NetworkStatus &)> fn) { m_netL = std::move(fn); m_netL(m_net); }
void SocketBackend::setNetworkResultListener(std::function<void(const NetworkResult &)> fn) { m_netResultL = std::move(fn); }
void SocketBackend::setModuleListener(std::function<void(const std::vector<ModuleInfo> &)> fn) { m_modL = std::move(fn); m_modL(m_modules); }
void SocketBackend::setUpdateListener(std::function<void(const UpdateStatus &)> fn) { m_updateL = std::move(fn); m_updateL(m_update); }
void SocketBackend::setLinkListener(std::function<void(LinkState)> fn) { m_linkL = std::move(fn); m_linkL(m_link); }
