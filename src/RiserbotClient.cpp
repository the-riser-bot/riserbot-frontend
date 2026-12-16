// riserbotd 的用戶端：Unix socket + NDJSON。
//
//   start ──> 連線 ──失敗或斷線──> 清掉等待中的狀態 ──> 退避後重連
//     |成功
//     v
//   送 hello ──> 收 hello.ack（可以送指令了）──> 快照 ──> sync.done
//     |
//     v
//   收到一行 ──> 依 type 寫進對應的 ViewModel
//   ViewModel 發 commandRequested ──> 包成 JSON 送出
//
//   收發的每一行 JSON 都以 "ipc" 分類記到除錯記錄（密碼、金鑰、配對碼遮成 ***）
//
#include "RiserbotClient.h"
#include "CalendarViewModel.h"
#include "LauncherViewModel.h"
#include "LocaleManager.h"
#include "ModuleListModel.h"
#include "NetworkViewModel.h"
#include "PcViewModel.h"
#include "PomodoroViewModel.h"
#include "SettingsViewModel.h"
#include "WeatherViewModel.h"

#include <QCoreApplication>
#include <QDebug>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QLoggingCategory>
#include <type_traits>

namespace {

// Info, not Debug: some distros (Raspberry Pi OS) switch Qt debug messages off
Q_LOGGING_CATEGORY(lcIpc, "ipc")

// Copy of a message that is safe to show on screen
QJsonObject redacted(QJsonObject o)
{
    const bool pairing = o.value(QStringLiteral("type")).toString().startsWith(QLatin1String("pair."));
    for (auto it = o.begin(); it != o.end(); ++it) {
        const QString key = it.key();
        if (key == QLatin1String("password") || key == QLatin1String("agent.token")
            || (pairing && key == QLatin1String("code")))
            it.value() = QStringLiteral("***");
        else if (it.value().isObject())
            it.value() = redacted(it.value().toObject());
    }
    return o;
}

void logIpc(const char *direction, const QJsonObject &o)
{
    qCInfo(lcIpc).noquote() << direction
                            << QString::fromUtf8(QJsonDocument(redacted(o)).toJson(QJsonDocument::Compact));
}

QVariantList numbers(const QJsonArray &a)
{
    QVariantList out;
    out.reserve(a.size());
    for (const QJsonValue &v : a)
        out.append(v.toDouble());
    return out;
}

} // namespace

RiserbotClient::RiserbotClient(const QString &serverName, QObject *parent)
    : QObject(parent), m_name(serverName)
{
    m_retry.setSingleShot(true);
    connect(&m_retry, &QTimer::timeout, this, [this] { m_socket.connectToServer(m_name); });
    connect(&m_socket, &QLocalSocket::connected, this, &RiserbotClient::onConnected);
    connect(&m_socket, &QLocalSocket::readyRead, this, &RiserbotClient::onReadyRead);
    connect(&m_socket, &QLocalSocket::disconnected, this, &RiserbotClient::onDisconnected);
    // A failed connect reports its error while the state is still ConnectingState, so don't test for
    // UnconnectedState here. PeerClosedError on an open link is followed by disconnected(), which reconnects.
    connect(&m_socket, &QLocalSocket::errorOccurred, this, [this](QLocalSocket::LocalSocketError e) {
        if (e != QLocalSocket::PeerClosedError && m_socket.state() != QLocalSocket::ConnectedState)
            scheduleReconnect();
    });

    // Same ViewModel command signals MockBackend listens to
    auto wire = [this](auto *vm) {
        connect(vm, &std::remove_pointer_t<decltype(vm)>::commandRequested, this, &RiserbotClient::sendCommand);
    };
    wire(PomodoroViewModel::instance());
    wire(PcViewModel::instance());
    wire(NetworkViewModel::instance());
    wire(LauncherViewModel::instance());
    wire(WeatherViewModel::instance());
    wire(ModuleListModel::instance());
    wire(SettingsViewModel::instance());
    wire(LocaleManager::instance());
}

// m_retry is destroyed before m_socket; closing the socket would emit disconnected() and
// restart the dead timer. Cut the signals first.
RiserbotClient::~RiserbotClient()
{
    m_retry.stop();
    m_socket.disconnect(this);
    m_socket.abort();
}

int RiserbotClient::backoffMs(int attempt)
{
    static constexpr int steps[] = {500, 1000, 2000, 5000};
    return steps[qBound(0, attempt, 3)];
}

void RiserbotClient::start()
{
    m_socket.connectToServer(m_name);
}

void RiserbotClient::onConnected()
{
    m_buf.clear();   // back-off resets on hello.ack, not here: a server that accepts and hangs up must not pin 0.5 s
    write({{"type", "hello"}, {"proto", kProto}, {"client", "riserbot-frontend"},
           {"version", QCoreApplication::applicationVersion()}});
}

void RiserbotClient::onDisconnected()
{
    m_buf.clear();
    m_synced = false;
    SettingsViewModel::instance()->setBackendVersion({});
    NetworkViewModel::instance()->resetPending();   // 進行中的掃描／連線不會再有回應
    if (m_ready) {
        m_ready = false;
        emit connectionChanged(false);
    }
    scheduleReconnect();
}

void RiserbotClient::scheduleReconnect()
{
    if (m_retry.isActive())
        return;
    m_retry.start(backoffMs(m_attempt++));
}

// Protocol violation (oversized line): close; onDisconnected() reconnects.
void RiserbotClient::dropConnection()
{
    m_socket.abort();
    onDisconnected();
}

void RiserbotClient::onReadyRead()
{
    m_buf += m_socket.readAll();
    for (;;) {
        const int nl = m_buf.indexOf('\n');
        if (nl < 0)
            break;
        const QByteArray line = m_buf.left(nl);
        m_buf.remove(0, nl + 1);
        if (line.size() > kMaxLine) {
            qWarning() << "riserbotd line too long, closing";
            return dropConnection();
        }
        handleLine(line);
        if (m_socket.state() != QLocalSocket::ConnectedState)
            return;
    }
    if (m_buf.size() > kMaxLine) {
        qWarning() << "riserbotd line too long, closing";
        dropConnection();
    }
}

void RiserbotClient::write(const QJsonObject &obj)
{
    logIpc("→", obj);
    m_socket.write(QJsonDocument(obj).toJson(QJsonDocument::Compact) + '\n');
    SettingsViewModel::instance()->countIpcSent();
}

void RiserbotClient::sendCommand(const QString &type, const QVariantMap &args)
{
    if (!m_ready || m_applying)
        return;   // not connected: commands are dropped, not queued
    QJsonObject o;
    if (type == QLatin1String("config.set"))
        o = {{"type", type}, {"values", QJsonObject::fromVariantMap(args)}};
    else {
        o = QJsonObject::fromVariantMap(args);
        o.insert(QStringLiteral("type"), type);
    }
    write(o);
}

void RiserbotClient::handleLine(const QByteArray &line)
{
    QJsonParseError err;
    const QJsonDocument doc = QJsonDocument::fromJson(line, &err);
    if (err.error != QJsonParseError::NoError || !doc.isObject()) {
        qWarning() << "riserbotd: bad line ignored:" << line.left(80);
        return;
    }
    const QJsonObject msg = doc.object();
    logIpc("←", msg);
    SettingsViewModel::instance()->countIpcReceived();
    const QString type = msg.value(QStringLiteral("type")).toString();
    if (type.isEmpty()) {
        qWarning() << "riserbotd: message without type ignored";
        return;
    }
    m_applying = true;   // setters below may emit commandRequested (e.g. LocaleManager): don't echo
    dispatch(type, msg);
    m_applying = false;
}

void RiserbotClient::dispatch(const QString &type, const QJsonObject &m)
{
    auto str = [&](const char *k) { return m.value(QLatin1String(k)).toString(); };
    auto num = [&](const char *k) { return m.value(QLatin1String(k)).toDouble(); };
    auto integer = [&](const char *k) { return m.value(QLatin1String(k)).toInt(); };
    auto flag = [&](const char *k) { return m.value(QLatin1String(k)).toBool(); };

    if (type == QLatin1String("hello.ack")) {
        if (integer("proto") != kProto) {
            qWarning() << "riserbotd proto mismatch";
            return dropConnection();
        }
        m_ready = true;
        m_attempt = 0;
        SettingsViewModel::instance()->setBackendVersion(str("version"));
        NetworkViewModel::instance()->resetPending();   // 離線時按的指令沒送出去
        emit connectionChanged(true);
    } else if (type == QLatin1String("sync.done")) {
        m_synced = true;
    } else if (type == QLatin1String("error")) {
        qWarning() << "riserbotd error:" << str("code");
    } else if (type == QLatin1String("config.snapshot") || type == QLatin1String("config.changed")) {
        const QVariantMap values = m.value(QStringLiteral("values")).toObject().toVariantMap();
        SettingsViewModel::instance()->apply(values);
        if (values.contains(QStringLiteral("locale")))
            LocaleManager::instance()->setLocale(values.value(QStringLiteral("locale")).toString());
    } else if (type == QLatin1String("network.status")) {
        NetworkViewModel::instance()->setStatus(flag("connected"), flag("wired"), str("ssid"), integer("signal"));
    } else if (type == QLatin1String("network.list")) {
        NetworkViewModel::instance()->setList(flag("scanning"),
                                              m.value(QStringLiteral("networks")).toArray().toVariantList());
    } else if (type == QLatin1String("network.result")) {
        NetworkViewModel::instance()->setResult(str("op"), str("ssid"), flag("ok"), str("code"));
    } else if (type == QLatin1String("pc.connection")) {
        PcViewModel::instance()->setConnection(flag("online"), flag("waking"));
    } else if (type == QLatin1String("pc.stats")) {
        // cpuTemp/gpuTemp may be null (plan.md §4); null becomes -1 here and PcDial.qml shows it as "--"
        PcViewModel::instance()->setStats(num("cpu"), num("gpu"), num("ramUsedGB"), num("ramTotalGB"),
                                          num("diskUsedGB"), num("diskTotalGB"),
                                          m.value(QStringLiteral("cpuTemp")).toInt(-1),
                                          m.value(QStringLiteral("gpuTemp")).toInt(-1),
                                          m.value(QStringLiteral("cpuMHz")).toInt(0), num("down"), num("up"));
    } else if (type == QLatin1String("pc.info")) {
        PcViewModel::instance()->setInfo(str("name"), str("cpu"), str("gpu"), str("os"));
    } else if (type == QLatin1String("pc.history")) {
        PcViewModel::instance()->setHistory(numbers(m.value(QStringLiteral("cpu")).toArray()),
                                            numbers(m.value(QStringLiteral("gpu")).toArray()));
    } else if (type == QLatin1String("pc.levels")) {
        PcViewModel::instance()->setLevels(integer("volume"), integer("brightness"), flag("muted"),
                                           integer("mic"), flag("micMuted"));
    } else if (type == QLatin1String("pc.macros")) {
        PcViewModel::instance()->setMacros(m.value(QStringLiteral("macros")).toArray().toVariantList());
    } else if (type == QLatin1String("pomodoro.state")) {
        static const QHash<QString, PomodoroViewModel::State> states{
            {QStringLiteral("idle"), PomodoroViewModel::Idle},
            {QStringLiteral("focus"), PomodoroViewModel::Focus},
            {QStringLiteral("paused"), PomodoroViewModel::Paused},
            {QStringLiteral("short_break"), PomodoroViewModel::ShortBreak},
            {QStringLiteral("long_break"), PomodoroViewModel::LongBreak},
        };
        const auto it = states.constFind(str("state"));
        if (it == states.cend()) {
            qWarning() << "riserbotd: unknown pomodoro state ignored:" << str("state");
            return;
        }
        PomodoroViewModel::instance()->setSnapshot(*it, integer("remaining"), integer("total"), integer("round"),
                                                   integer("today"));
    } else if (type == QLatin1String("weather.current")) {
        WeatherViewModel::instance()->setCurrent(num("temp"), num("feels"), integer("humidity"), str("condition"),
                                                 str("description"));
    } else if (type == QLatin1String("weather.forecast")) {
        WeatherViewModel::instance()->setForecast(m.value(QStringLiteral("days")).toArray().toVariantList());
    } else if (type == QLatin1String("weather.updated")) {
        WeatherViewModel::instance()->setUpdated(qint64(num("updatedMs")), flag("stale"));
    } else if (type == QLatin1String("calendar.events")) {
        QList<CalendarViewModel::Event> events;
        for (const QJsonValue &v : m.value(QStringLiteral("events")).toArray()) {
            const QJsonObject o = v.toObject();
            CalendarViewModel::Event e;
            e.title = o.value(QStringLiteral("title")).toString();
            e.startMs = qint64(o.value(QStringLiteral("startMs")).toDouble());
            e.endMs = qint64(o.value(QStringLiteral("endMs")).toDouble());
            e.source = o.value(QStringLiteral("source")).toString();
            e.allDay = o.value(QStringLiteral("allDay")).toBool();
            events.append(e);
        }
        CalendarViewModel::instance()->setEvents(events);
    } else if (type == QLatin1String("launcher.catalog")) {
        LauncherViewModel::instance()->setApps(m.value(QStringLiteral("apps")).toArray().toVariantList());
    } else if (type == QLatin1String("module.attached")) {
        ModuleListModel::instance()->attach(str("id"), str("moduleType"), str("fwVer"));
    } else if (type == QLatin1String("module.detached")) {
        ModuleListModel::instance()->detach(str("id"));
    } else if (type == QLatin1String("module.update.progress")) {
        ModuleListModel::instance()->setUpdating(str("id"), integer("progress"));
    } else if (type == QLatin1String("module.update.result")) {
        if (flag("ok"))
            ModuleListModel::instance()->finishUpdate(str("id"), str("fwVer"));
        else   // ModuleListModel has no error state setter yet
            qWarning() << "riserbotd: module update failed:" << str("error");
    } else {
        qWarning() << "riserbotd: unknown message type ignored:" << type;
    }
}
