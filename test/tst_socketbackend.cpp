// tst_socketbackend.cpp - SocketBackend against a small in-test riserbotd (real Unix socket, no Slint).
//
//   server: accept -> read hello -> hello.ack + snapshot lines + sync.done
//   checks: handshake, snapshots reach the listeners, commands become JSON lines (settings.set -> config.set),
//           commands dropped when offline, secrets redacted in the log, 64 KiB cap, reconnect with back-off
#include "DebugLog.h"
#include "SocketBackend.h"

#include <chrono>
#include <cstdio>
#include <cstdlib>
#include <thread>

#define CHECK(c) do { if (!(c)) { std::printf("FAIL line %d: %s\n", __LINE__, #c); std::exit(1); } } while (0)

namespace {

std::int64_t g_now = 1000;

// Poll the backend and read what the server got until `pred` is true (virtual time + tiny real sleeps)
template <class F> bool until(SocketBackend &b, F pred, int steps = 200)
{
    for (int i = 0; i < steps; ++i) {
        g_now += 100;
        b.poll(g_now);
        if (pred()) return true;
        std::this_thread::sleep_for(std::chrono::milliseconds(2));
    }
    return false;
}

std::string readLine(UnixSocket &s)
{
    std::string line;
    char c;
    for (int i = 0; i < 200000; ++i) {
        if (s.recvSome(&c, 1, 200) <= 0) break;
        if (c == '\n') break;
        line += c;
    }
    return line;
}

void sendLine(UnixSocket &s, const std::string &l) { const std::string x = l + "\n"; CHECK(s.sendAll(x.data(), x.size())); }

}   // namespace

int main()
{
    const std::string path = "rb_test.sock";
    UnixSocket server;
    CHECK(server.listenOn(path));

    SocketBackend b(path, "test");
    int pomPhase = -1, pcVolume = -1;
    bool online = false, weatherSeen = false;
    LinkState link = LinkState::Mock;
    SettingsMap settings;
    NetworkResult netRes;
    std::vector<ModuleInfo> mods;
    b.setLinkListener([&](LinkState s) { link = s; });
    b.setPomodoroListener([&](const PomodoroSnapshot &p) { pomPhase = int(p.phase); });
    b.setPcListener([&](const PcSnapshot &p) { pcVolume = p.volume; online = p.online; });
    WeatherSnapshot lastWeather;
    UpdateStatus upd;
    b.setWeatherListener([&](const WeatherSnapshot &w) { lastWeather = w; weatherSeen = w.forecast.size() == 1 && w.tempC > 26; });
    b.setUpdateListener([&](const UpdateStatus &u) { upd = u; });
    b.addSettingsListener([&](const SettingsMap &m) { settings = m; });
    b.setNetworkResultListener([&](const NetworkResult &r) { netRes = r; });
    b.setModuleListener([&](const std::vector<ModuleInfo> &m) { mods = m; });
    // todo: the first call (no connection yet) must say "not received", not an empty list
    TodoSnapshot firstTodo, lastTodo;
    bool firstTodoSeen = false;
    b.setTodoListener([&](const TodoSnapshot &t) {
        if (!firstTodoSeen) { firstTodo = t; firstTodoSeen = true; }
        lastTodo = t;
    });
    CHECK(firstTodoSeen && !firstTodo.received && firstTodo.items.empty());
    // media: same rule, "not received" until the first media.state
    MediaSnapshot firstMedia, lastMedia;
    bool firstMediaSeen = false;
    b.setMediaListener([&](const MediaSnapshot &m) {
        if (!firstMediaSeen) { firstMedia = m; firstMediaSeen = true; }
        lastMedia = m;
    });
    CHECK(firstMediaSeen && !firstMedia.received && !firstMedia.active);

    // commands are dropped while not connected
    b.command("pomodoro.start");

    UnixSocket peer;
    CHECK(until(b, [&] { peer = server.accept(0); return peer.valid(); }));
    CHECK(link == LinkState::Offline);   // connected, but no hello.ack yet
    const std::string hello = readLine(peer);
    Json h;
    CHECK(Json::parse(hello, h) && h["type"].str() == "hello" && h["proto"].integer() == 1 && h["client"].str() == "riserbot-frontend");

    sendLine(peer, R"({"type":"hello.ack","proto":1,"version":"0.1"})");
    sendLine(peer, R"({"type":"config.snapshot","values":{"pomodoro.focus":25,"pomodoro.autoNext":true,"appearance.mode":"dark"}})");
    sendLine(peer, R"({"type":"pc.connection","online":true})");
    sendLine(peer, R"({"type":"pc.levels","volume":40,"brightness":70,"muted":false,"mic":60,"micMuted":false})");
    sendLine(peer, R"({"type":"pc.stats","cpu":35,"gpu":20,"ramUsedGB":24.5,"ramTotalGB":64,"diskUsedGB":1,"diskTotalGB":2,"cpuMHz":3600,"cpuTemp":null,"gpuTemp":null,"down":1.5,"up":0.3})");
    sendLine(peer, R"({"type":"pomodoro.state","state":"short_break","remaining":10,"total":300,"round":2,"today":3})");
    sendLine(peer, R"({"type":"weather.current","temp":26.5,"feels":28,"humidity":65,"condition":"partly","description":"x"})");
    sendLine(peer, R"({"type":"weather.forecast","days":[{"dayMs":1,"code":"rain","hi":25,"lo":20}]})");
    sendLine(peer, R"({"type":"weather.hourly","hours":[{"tMs":1000,"temp":24.5,"code":"rain","rain":70},{"tMs":2000,"temp":23,"code":"clear","rain":null}]})");
    sendLine(peer, R"({"type":"weather.sun","sunriseMs":111,"sunsetMs":null})");
    sendLine(peer, R"({"type":"weather.air","aqi":62,"pm25":18.4,"pm10":null})");
    sendLine(peer, R"({"type":"system.update","state":"updating","percent":42})");
    sendLine(peer, R"({"type":"module.attached","id":"s1","moduleType":"Relay","fwVer":"1.0"})");
    sendLine(peer, R"({"type":"network.result","op":"connect","ssid":"Cafe","ok":false,"code":"auth_failed"})");
    sendLine(peer, R"({"type":"todo.list","todos":[{"title":"Write report","priority":"urgent","status":"inProgress","dueMs":1800000000000},{"title":"Buy milk","priority":"low","status":"todo"},{"title":"Odd","priority":"weird","status":"todo"}]})");
    // "AQID" = bytes 01 02 03; positionMs beyond durationMs is clamped
    sendLine(peer, R"({"type":"media.state","active":true,"app":"Spotify","title":"Song","artist":"Kumachan","playing":true,"durationMs":200000,"positionMs":900000,"art":"AQID"})");
    sendLine(peer, R"({"type":"mystery.thing"})");
    sendLine(peer, "not json");
    sendLine(peer, R"({"type":"sync.done"})");
    CHECK(until(b, [&] { return netRes.code == "auth_failed"; }));
    CHECK(b.ready() && link == LinkState::Online);
    CHECK(settings["pomodoro.focus"].i == 25 && settings["pomodoro.autoNext"].b && settings["appearance.mode"].s == "dark");
    CHECK(online && pcVolume == 40);
    CHECK(pomPhase == int(PomodoroSnapshot::Phase::ShortBreak));
    CHECK(weatherSeen);
    CHECK(lastWeather.hourly.size() == 2 && lastWeather.hourly[0].rain == 70 && lastWeather.hourly[1].rain == -1);
    CHECK(lastWeather.sun.sunriseMs == 111 && lastWeather.sun.sunsetMs <= 0);
    CHECK(lastWeather.air.has && lastWeather.air.aqi == 62 && lastWeather.air.pm10 < 0);
    CHECK(upd.state == UpdateStatus::State::Updating && upd.percent == 42);
    CHECK(mods.size() == 1 && mods[0].type == "Relay");
    CHECK(lastTodo.received && lastTodo.items.size() == 3);
    CHECK(lastTodo.items[0].title == "Write report" && lastTodo.items[0].priority == "urgent" &&
          lastTodo.items[0].status == "inProgress" && lastTodo.items[0].hasDue && lastTodo.items[0].dueMs == 1800000000000LL);
    CHECK(lastTodo.items[1].title == "Buy milk" && lastTodo.items[1].priority == "low" && !lastTodo.items[1].hasDue);
    CHECK(lastTodo.items[2].priority == "weird");   // unknown priority is passed through, not dropped
    sendLine(peer, R"({"type":"todo.list","todos":[]})");
    CHECK(until(b, [&] { return lastTodo.received && lastTodo.items.empty(); }));
    CHECK(until(b, [&] { return lastMedia.received; }));
    CHECK(lastMedia.active && lastMedia.playing && !lastMedia.stale && lastMedia.title == "Song" && lastMedia.artist == "Kumachan" && lastMedia.album.empty());
    CHECK(lastMedia.app == "Spotify" && lastMedia.durationMs == 200000 && lastMedia.positionMs == 200000);
    CHECK(lastMedia.artJpeg == std::string("\x01\x02\x03", 3));
    // stale + paused, no cover, no duration (live): fields come through as sent
    sendLine(peer, R"({"type":"media.state","active":true,"stale":true,"title":"-","playing":false})");
    CHECK(until(b, [&] { return lastMedia.stale; }));
    CHECK(lastMedia.title == "-" && !lastMedia.playing && lastMedia.durationMs == 0 && lastMedia.artJpeg.empty());
    // a cover that is not base64 is dropped, the text stays
    sendLine(peer, R"({"type":"media.state","active":true,"title":"Bad cover","playing":true,"art":"@@@@"})");
    CHECK(until(b, [&] { return lastMedia.title == "Bad cover"; }));
    CHECK(lastMedia.artJpeg.empty());
    // active:false clears everything but keeps "received"
    sendLine(peer, R"({"type":"media.state","active":false})");
    CHECK(until(b, [&] { return !lastMedia.active; }));
    CHECK(lastMedia.received && lastMedia.title.empty() && lastMedia.artJpeg.empty());

    // commands -> protocol JSON
    b.command("pc.volume", {{"value", "55"}});
    Json c;
    CHECK(Json::parse(readLine(peer), c) && c["type"].str() == "pc.volume" && c["value"].isNumber() && c["value"].integer() == 55);
    b.command("settings.set", {{"key", "pomodoro.focus"}, {"value", "50"}});
    CHECK(Json::parse(readLine(peer), c) && c["type"].str() == "config.set" && c["values"]["pomodoro.focus"].integer() == 50);
    b.command("settings.set", {{"key", "pomodoro.autoNext"}, {"value", "false"}});
    CHECK(Json::parse(readLine(peer), c) && c["values"]["pomodoro.autoNext"].isBool() && !c["values"]["pomodoro.autoNext"].flag());
    b.command("network.connect", {{"ssid", "12345678"}, {"password", "hunter2hunter2"}});
    CHECK(Json::parse(readLine(peer), c) && c["ssid"].isString() && c["password"].str() == "hunter2hunter2");
    b.command("settings.set", {{"key", "agent.token"}, {"value", "tok3n-s3cret"}});
    CHECK(Json::parse(readLine(peer), c) && c["type"].str() == "config.set" && c["values"]["agent.token"].str() == "tok3n-s3cret");
    b.command("pc.shutdown");
    CHECK(Json::parse(readLine(peer), c) && c["type"].str() == "pc.shutdown");
    b.command("ui.lock", {{"locked", "true"}});
    CHECK(Json::parse(readLine(peer), c) && c["type"].str() == "ui.lock" && c["locked"].isBool() && c["locked"].flag());

    // the password must not appear in the log
    bool leaked = false, redacted = false;
    for (const auto &l : rb::DebugLog::instance().lines()) {
        if (l.text.find("hunter2") != std::string::npos || l.text.find("s3cret") != std::string::npos) leaked = true;
        if (l.text.find("\"password\":\"***\"") != std::string::npos) redacted = true;
    }
    CHECK(!leaked && redacted);

    // a line over 64 KiB closes the link; the backend goes offline, then reconnects after the back-off
    sendLine(peer, std::string(SocketBackend::kMaxLine + 10, 'x'));
    CHECK(until(b, [&] { return !b.ready() && link == LinkState::Offline; }));
    CHECK(!online);
    peer.close();
    UnixSocket peer2;
    CHECK(until(b, [&] { peer2 = server.accept(0); return peer2.valid(); }, 400));
    CHECK(Json::parse(readLine(peer2), h) && h["type"].str() == "hello");

    // wrong protocol version: dropped
    sendLine(peer2, R"({"type":"hello.ack","proto":2})");
    CHECK(until(b, [&] { return link == LinkState::Offline; }));
    CHECK(!b.ready());

    CHECK(SocketBackend::backoffMs(0) == 500 && SocketBackend::backoffMs(1) == 1000 && SocketBackend::backoffMs(2) == 2000 &&
          SocketBackend::backoffMs(3) == 5000 && SocketBackend::backoffMs(9) == 5000);

    std::remove(path.c_str());
    std::printf("ok\n");
    return 0;
}
