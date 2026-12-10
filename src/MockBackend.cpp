// 假後端：啟動時填好所有 ViewModel，之後每秒更新一次模擬值。
//
//   建構 ──> 填入假資料（PC、行事曆、天氣、Wi-Fi 清單…）──> 每秒 tick
//   ViewModel 指令 ──> onCommand ──> 改模擬狀態 ──> 寫回 ViewModel
//   network.* ──> networkCommand：延遲 1.5 秒後回清單與結果（密碼 00000000 = 密碼錯誤）
//
#include "MockBackend.h"
#include "CalendarViewModel.h"
#include "LauncherViewModel.h"
#include "LocaleManager.h"
#include "ModuleListModel.h"
#include "NetworkViewModel.h"
#include "PcViewModel.h"
#include "SettingsViewModel.h"
#include "WeatherViewModel.h"

#include <QDateTime>
#include <QRandomGenerator>
#include <algorithm>

namespace {
constexpr int kHistory = 60;
constexpr int kNetworkDelayMs = 1500;

QVariantMap network(const char *ssid, int signal, const char *security, bool saved, bool active)
{
    return {{"ssid", ssid}, {"signal", signal}, {"security", security}, {"saved", saved}, {"active", active}};
}

double clampd(double v, double lo, double hi) { return std::max(lo, std::min(hi, v)); }
double rnd(double lo, double hi) { return lo + QRandomGenerator::global()->generateDouble() * (hi - lo); }

QVariantList toVariant(const QList<double> &l)
{
    QVariantList out;
    out.reserve(l.size());
    for (double v : l)
        out.append(v);
    return out;
}

void push(QList<double> &l, double v)
{
    l.append(v);
    while (l.size() > kHistory)
        l.removeFirst();
}
} // namespace

MockBackend::MockBackend(QObject *parent) : QObject(parent)
{
    connect(PomodoroViewModel::instance(), &PomodoroViewModel::commandRequested, this, &MockBackend::onCommand);
    connect(PcViewModel::instance(), &PcViewModel::commandRequested, this, &MockBackend::onCommand);
    connect(LauncherViewModel::instance(), &LauncherViewModel::commandRequested, this, &MockBackend::onCommand);
    connect(WeatherViewModel::instance(), &WeatherViewModel::commandRequested, this, &MockBackend::onCommand);
    connect(ModuleListModel::instance(), &ModuleListModel::commandRequested, this, &MockBackend::onCommand);
    connect(SettingsViewModel::instance(), &SettingsViewModel::commandRequested, this, &MockBackend::onCommand);
    connect(LocaleManager::instance(), &LocaleManager::commandRequested, this, &MockBackend::onCommand);
    // Weather description follows the UI language (as OpenWeather would with lang=...)
    connect(LocaleManager::instance(), &LocaleManager::localeChanged, this, &MockBackend::publishWeather);

    m_weatherAt = QDateTime::currentMSecsSinceEpoch();
    for (int i = 0; i < kHistory; ++i) {
        m_cpu = clampd(m_cpu + rnd(-8, 8), 5, 90);
        m_gpu = clampd(m_gpu + rnd(-5, 5), 2, 70);
        push(m_cpuHist, m_cpu);
        push(m_gpuHist, m_gpu);
    }

    auto *pc = PcViewModel::instance();
    pc->setInfo(QStringLiteral("DESKTOP-RISER"), QStringLiteral("AMD Ryzen 7 5800X"),
                QStringLiteral("NVIDIA GeForce RTX 3070"), QStringLiteral("Windows 11 Pro 23H2"));
    pc->setMacros({
        QVariantMap{{"id", "mute"}, {"name", "Mute"}},
        QVariantMap{{"id", "screenshot"}, {"name", "Screenshot"}},
        QVariantMap{{"id", "lock"}, {"name", "Lock"}},
    });
    // Catalog as the desktop agent would publish it (display data only)
    LauncherViewModel::instance()->setApps({
        // icon = name of a monochrome SVG in icons/
        QVariantMap{{"id", "calc"},    {"name", "Calculator"}, {"icon", "calc"}},
        QVariantMap{{"id", "steam"},   {"name", "Steam"},      {"icon", "gamepad"}},
        QVariantMap{{"id", "discord"}, {"name", "Discord"},    {"icon", "chat"}},
        QVariantMap{{"id", "browser"}, {"name", "Browser"},    {"icon", "globe"}},
        QVariantMap{{"id", "notepad"}, {"name", "Notepad"},    {"icon", "note"}},
        QVariantMap{{"id", "spotify"}, {"name", "Spotify"},    {"icon", "music"}},
    });
    pc->setLevels(45, 70, false, 60);
    pc->setHistory(toVariant(m_cpuHist), toVariant(m_gpuHist));
    pc->setConnection(m_online, false);
    tickPc();

    addModule();
    addModule();
    addModule();
    seedCalendar();
    publishWeather();
    publishPomodoro();
    m_ssid = QStringLiteral("Home-5G");
    m_networks = {network("Home-5G", 72, "psk", true, true), network("Office", 60, "psk", true, false),
                  network("Cafe", 48, "psk", false, false), network("Guest", 30, "open", false, false),
                  network("Corp", 25, "unsupported", false, false)};
    connect(NetworkViewModel::instance(), &NetworkViewModel::commandRequested, this, &MockBackend::onCommand);
    publishNetworks();
    tickWifi();

    m_timer.setInterval(1000);
    connect(&m_timer, &QTimer::timeout, this, &MockBackend::tick);
    m_timer.start();

    m_fwTimer.setInterval(250);
    connect(&m_fwTimer, &QTimer::timeout, this, &MockBackend::firmwareStep);
}

int MockBackend::minutes(const char *key) const
{
    auto *s = SettingsViewModel::instance();
    const QByteArray k(key);
    if (k == "focus") return s->intValue("pomodoro.focus");
    if (k == "short") return s->intValue("pomodoro.short");
    return s->intValue("pomodoro.long");
}

// ---- commands ---------------------------------------------------------------

void MockBackend::onCommand(const QString &type, const QVariantMap &args)
{
    auto *pc = PcViewModel::instance();

    if (type.startsWith(QLatin1String("network."))) {   // 要在下面的 qInfo 之前：不能把密碼寫進 log
        networkCommand(type, args);
    } else if (type == QLatin1String("pomodoro.start") && m_state == PomodoroViewModel::Idle) {
        m_state = PomodoroViewModel::Focus;
        m_total = m_remaining = minutes("focus") * 60;
        publishPomodoro();
    } else if (type == QLatin1String("pomodoro.pause") && m_state == PomodoroViewModel::Focus) {
        m_state = PomodoroViewModel::Paused;
        publishPomodoro();
    } else if (type == QLatin1String("pomodoro.resume") && m_state == PomodoroViewModel::Paused) {
        m_state = PomodoroViewModel::Focus;
        publishPomodoro();
    } else if (type == QLatin1String("pomodoro.stop")) {
        m_state = PomodoroViewModel::Idle;
        m_remaining = m_total = 0;
        m_round = 1;
        publishPomodoro();
    } else if (type == QLatin1String("pc.wake")) {
        if (!m_online && !m_waking) {
            m_waking = true;
            pc->setConnection(false, true);
            QTimer::singleShot(3000, this, [this] {
                m_waking = false;
                m_online = true;
                PcViewModel::instance()->setConnection(true, false);
            });
        }
    } else if (type == QLatin1String("pc.shutdown") || type == QLatin1String("pc.sleep")) {
        m_online = false;
        pc->setConnection(false, false);
        tickPc();
    } else if (type == QLatin1String("pc.reboot")) {
        m_online = false;
        pc->setConnection(false, false);
        tickPc();
        QTimer::singleShot(4000, this, [this] {
            m_online = true;
            PcViewModel::instance()->setConnection(true, false);
        });
    } else if (type == QLatin1String("weather.refresh")) {
        if (m_networkUp)
            m_weatherAt = QDateTime::currentMSecsSinceEpoch();
        publishWeather();
    } else if (type == QLatin1String("module.update")) {
        if (m_fwId.isEmpty()) {
            m_fwId = args.value("id").toString();
            m_fwProgress = 0;
            m_fwTimer.start();
            ModuleListModel::instance()->setUpdating(m_fwId, 0);
        }
    } else if (type == QLatin1String("config.set") && args.contains(QLatin1String("agent.token"))) {   // 不能把 token 寫進 log
        qInfo().noquote() << "[mock] command config.set agent.token ***";
    } else {
        qInfo().noquote() << "[mock] command" << type << args;
    }
}

// ---- simulation ---------------------------------------------------------------

void MockBackend::tick()
{
    tickWifi();
    tickPc();
    tickPomodoro();
}

void MockBackend::tickWifi()
{
    auto *net = NetworkViewModel::instance();
    if (m_wired) {                       // cable plugged in: LAN takes over
        net->setStatus(true, true, QString(), 100);
        return;
    }
    if (!m_networkUp || m_ssid.isEmpty()) {
        net->setStatus(false, false, QString(), 0);
        return;
    }
    m_wifi = clampd(m_wifi + rnd(-5, 5), 30, 95);
    net->setStatus(true, false, m_ssid, int(m_wifi));
}

void MockBackend::publishNetworks()
{
    NetworkViewModel::instance()->setList(false, m_networks);
}

void MockBackend::networkCommand(const QString &type, const QVariantMap &args)
{
    const QString op = type.mid(type.indexOf(QLatin1Char('.')) + 1);
    const QString ssid = args.value(QStringLiteral("ssid")).toString();
    const QString password = args.value(QStringLiteral("password")).toString();
    QTimer::singleShot(kNetworkDelayMs, this, [this, op, ssid, password] {
        QString code = m_networkUp || op != QLatin1String("connect") ? QStringLiteral("ok")
                                                                     : QStringLiteral("timeout");
        if (op != QLatin1String("scan") && code == QLatin1String("ok")) {
            int found = -1;
            for (int i = 0; i < m_networks.size(); ++i)
                if (m_networks.at(i).toMap().value(QStringLiteral("ssid")).toString() == ssid)
                    found = i;
            QVariantMap entry = m_networks.value(found).toMap();
            if (found < 0) {
                code = QStringLiteral("not_found");
            } else if (op == QLatin1String("forget")) {
                entry[QStringLiteral("saved")] = false;
                entry[QStringLiteral("active")] = false;
                m_networks[found] = entry;
                if (m_ssid == ssid)
                    m_ssid.clear();
            } else if (password == QLatin1String("00000000")
                       || (password.isEmpty() && !entry.value(QStringLiteral("saved")).toBool()
                           && entry.value(QStringLiteral("security")).toString() == QLatin1String("psk"))) {
                code = QStringLiteral("auth_failed");
                if (!password.isEmpty()) {   // 同 riserbotd：帶新密碼失敗，舊設定已刪掉
                    entry[QStringLiteral("saved")] = false;
                    m_networks[found] = entry;
                }
            } else {
                for (QVariant &v : m_networks) {
                    QVariantMap other = v.toMap();
                    other[QStringLiteral("active")] = false;
                    v = other;
                }
                entry[QStringLiteral("saved")] = true;
                entry[QStringLiteral("active")] = true;
                m_networks[found] = entry;
                m_ssid = ssid;
                m_wifi = entry.value(QStringLiteral("signal")).toDouble();
            }
        }
        NetworkViewModel::instance()->setResult(op, ssid, code == QLatin1String("ok"), code);
        publishNetworks();
        tickWifi();
    });
}

void MockBackend::tickPc()
{
    auto *pc = PcViewModel::instance();
    if (!m_online) {
        pc->setStats(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0);
        return;
    }
    m_cpu = clampd(m_cpu + rnd(-9, 9), 4, 96);
    m_gpu = clampd(m_gpu + rnd(-6, 6), 2, 90);
    m_ram = clampd(m_ram + rnd(-1, 1), 40, 85);
    push(m_cpuHist, m_cpu);
    push(m_gpuHist, m_gpu);
    pc->setStats(m_cpu, m_gpu, m_ram * kMockRamTotalGB / 100.0, kMockRamTotalGB,
                 71.0 * kMockDiskTotalGB / 100.0, kMockDiskTotalGB,
                 int(38 + m_cpu * 0.45), int(34 + m_gpu * 0.5), int(2400 + m_cpu * 15),
                 rnd(0.2, 14), rnd(0.02, 1.6));
    pc->setHistory(toVariant(m_cpuHist), toVariant(m_gpuHist));
}

void MockBackend::tickPomodoro()
{
    using S = PomodoroViewModel;
    if (m_state != S::Focus && m_state != S::ShortBreak && m_state != S::LongBreak)
        return;
    if (--m_remaining > 0) {
        publishPomodoro();
        return;
    }
    switch (m_state) {
    case S::Focus:
        ++m_today;
        if (m_round < SettingsViewModel::instance()->intValue("pomodoro.rounds"))
            { m_state = S::ShortBreak; m_total = minutes("short") * 60; }
        else
            { m_state = S::LongBreak;  m_total = minutes("long") * 60; }
        m_remaining = m_total;
        break;
    case S::ShortBreak:
        ++m_round;
        if (SettingsViewModel::instance()->boolValue("pomodoro.autoNext")) {
            m_state = S::Focus;
            m_total = m_remaining = minutes("focus") * 60;
        } else {
            m_state = S::Idle;
            m_total = m_remaining = 0;
        }
        break;
    default: // LongBreak
        m_state = S::Idle;
        m_round = 1;
        m_total = m_remaining = 0;
        break;
    }
    publishPomodoro();
}

void MockBackend::publishPomodoro()
{
    PomodoroViewModel::instance()->setSnapshot(m_state, m_remaining, m_total, m_round, m_today);
}

void MockBackend::firmwareStep()
{
    m_fwProgress += 8;
    auto *mods = ModuleListModel::instance();
    if (m_fwProgress >= 100) {
        m_fwTimer.stop();
        mods->finishUpdate(m_fwId, QStringLiteral("1.1.0"));
        m_fwId.clear();
    } else {
        mods->setUpdating(m_fwId, m_fwProgress);
    }
}

// ---- developer shortcuts -----------------------------------------------------

void MockBackend::toggleOnline()
{
    onCommand(m_online ? QStringLiteral("pc.shutdown") : QStringLiteral("pc.wake"), {});
}

void MockBackend::toggleNetwork()
{
    m_networkUp = !m_networkUp;
    if (m_networkUp)
        m_weatherAt = QDateTime::currentMSecsSinceEpoch();
    else
        m_weatherAt = QDateTime::currentMSecsSinceEpoch() - 17 * 60 * 1000;
    publishWeather();
    tickWifi();
}

void MockBackend::toggleWired()
{
    m_wired = !m_wired;
    tickWifi();
}

void MockBackend::addModule()
{
    static const char *const kTypes[] = {"Sensor hub", "Light bar", "Audio dock", "Fan hub", "Key pad", "Display dock"};
    const int n = m_modSeq++;
    m_modIds.append(QStringLiteral("usb-1.%1").arg(n + 1));
    ModuleListModel::instance()->attach(m_modIds.last(), QString::fromLatin1(kTypes[n % 6]),
                                        QStringLiteral("1.0.3"));
}

void MockBackend::removeModule()
{
    if (!m_modIds.isEmpty())
        ModuleListModel::instance()->detach(m_modIds.takeLast());
}

// ---- weather / calendar -------------------------------------------------------

void MockBackend::publishWeather()
{
    struct Desc { const char *code; const char *zh; const char *en; };
    static const Desc descs[] = {
        {"clear", "晴朗", "Clear sky"},
        {"partly", "多雲時晴", "Partly cloudy"},
        {"cloudy", "多雲", "Cloudy"},
        {"rain", "陣雨", "Light rain"},
        {"storm", "雷陣雨", "Thunderstorm"},
    };
    const bool zh = LocaleManager::instance()->locale() != QLatin1String("en");
    auto describe = [&](const char *code) {
        for (const Desc &d : descs)
            if (qstrcmp(d.code, code) == 0)
                return QString::fromUtf8(zh ? d.zh : d.en);
        return QString();
    };

    auto *w = WeatherViewModel::instance();
    w->setCurrent(27.4, 30.1, 72, QStringLiteral("partly"), describe("partly"));

    static const struct { const char *code; int hi, lo; } days[] = {
        {"partly", 29, 24}, {"rain", 26, 23}, {"storm", 25, 22}, {"cloudy", 27, 23}, {"clear", 30, 24}, {"partly", 29, 25},
    };
    QVariantList f;
    QDateTime day = QDateTime::currentDateTime();
    day.setTime(QTime(12, 0));
    for (const auto &d : days) {
        f.append(QVariantMap{{"dayMs", day.toMSecsSinceEpoch()}, {"code", d.code},
                             {"hi", d.hi}, {"lo", d.lo}});
        day = day.addDays(1);
    }
    w->setForecast(f);
    w->setUpdated(m_weatherAt, !m_networkUp);
}

void MockBackend::seedCalendar(int firstInMin)
{
    using E = CalendarViewModel::Event;
    const QDateTime now = QDateTime::currentDateTime();
    const QDate today = now.date();
    auto at = [](const QDate &d, int h, int m) { return QDateTime(d, QTime(h, m)).toMSecsSinceEpoch(); };
    const qint64 min = 60 * 1000;
    const qint64 t0 = now.toMSecsSinceEpoch();

    QList<E> ev;
    ev.append({QStringLiteral("Sprint planning"), t0 + firstInMin * min, t0 + (firstInMin + 60) * min, QStringLiteral("google"), false});
    ev.append({QStringLiteral("1:1 with Alex"), t0 + 190 * min, t0 + 220 * min, QStringLiteral("outlook"), false});
    ev.append({QStringLiteral("Prototype demo"), at(today.addDays(1), 9, 30), at(today.addDays(1), 10, 30), QStringLiteral("google"), false});
    ev.append({QStringLiteral("Supplier call"), at(today.addDays(1), 14, 0), at(today.addDays(1), 15, 30), QStringLiteral("outlook"), false});
    ev.append({QStringLiteral("Maker Faire Taipei"), at(today.addDays(2), 0, 0), at(today.addDays(3), 0, 0), QStringLiteral("google"), true});
    ev.append({QStringLiteral("Dentist"), at(today.addDays(4), 10, 0), at(today.addDays(4), 11, 0), QStringLiteral("outlook"), false});
    std::sort(ev.begin(), ev.end(), [](const E &a, const E &b) { return a.startMs < b.startMs; });
    CalendarViewModel::instance()->setEvents(ev);
}
