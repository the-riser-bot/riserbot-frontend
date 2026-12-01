#include "FakeServer.h"
#include "snapshot.h"

#include <QJsonArray>
#include <QJsonDocument>

FakeServer::FakeServer(const QString &name, int dropAfterSec, QObject *parent)
    : QObject(parent), m_name(name), m_dropAfterSec(dropAfterSec)
{
    connect(&m_server, &QLocalServer::newConnection, this, &FakeServer::onNewConnection);
    m_tick.setInterval(1000);
    connect(&m_tick, &QTimer::timeout, this, &FakeServer::tick);
}

bool FakeServer::listen()
{
    QLocalServer::removeServer(m_name);   // stale socket file from a crashed run
    return m_server.listen(m_name);
}

void FakeServer::onNewConnection()
{
    QLocalSocket *s = m_server.nextPendingConnection();
    if (m_peer) {   // one UI at a time: the new connection replaces the old one
        m_peer->disconnect(this);
        m_peer->deleteLater();
    }
    m_peer = s;
    m_buf.clear();
    m_helloDone = false;
    connect(s, &QLocalSocket::readyRead, this, &FakeServer::onReadyRead);
    connect(s, &QLocalSocket::disconnected, this, [this, s] {
        if (m_peer == s)
            m_helloDone = false;
    });
}

void FakeServer::onReadyRead()
{
    if (!m_peer)
        return;
    m_buf += m_peer->readAll();
    int nl;
    while ((nl = m_buf.indexOf('\n')) >= 0) {
        const QByteArray line = m_buf.left(nl);
        m_buf.remove(0, nl + 1);
        handleLine(line);
        if (!m_peer)
            return;
    }
}

void FakeServer::send(const QJsonObject &obj)
{
    if (m_peer)
        m_peer->write(QJsonDocument(obj).toJson(QJsonDocument::Compact) + '\n');
}

void FakeServer::sendError(const char *code)
{
    send({{"type", "error"}, {"code", code}});
}

void FakeServer::handleLine(const QByteArray &line)
{
    const QJsonDocument doc = QJsonDocument::fromJson(line);
    if (!doc.isObject())
        return sendError("bad_json");
    const QJsonObject msg = doc.object();
    const QString type = msg.value(QStringLiteral("type")).toString();

    if (type == QLatin1String("hello")) {
        if (msg.value(QStringLiteral("proto")).toInt() != 1) {
            sendError("proto_mismatch");
            m_peer->disconnectFromServer();
            return;
        }
        m_helloDone = true;
        send({{"type", "hello.ack"}, {"proto", 1}, {"version", "fake"}});
        for (const QByteArray &l : fakeSnapshotLines())
            m_peer->write(l + '\n');   // already NDJSON-shaped, sent as written
        send({{"type", "sync.done"}});
        if (m_dropAfterSec > 0) {
            QPointer<QLocalSocket> p = m_peer;
            QTimer::singleShot(m_dropAfterSec * 1000, this, [p] {
                if (p)
                    p->disconnectFromServer();
            });
        }
        return;
    }
    if (!m_helloDone)
        return sendError("not_ready");
    handleCommand(type, msg);
}

void FakeServer::handleCommand(const QString &type, const QJsonObject &msg)
{
    if (type == QLatin1String("pomodoro.start") && m_state == QLatin1String("idle")) {
        m_state = QStringLiteral("focus");
        m_remaining = m_total;
        m_tick.start();
        sendPomodoro();
    } else if (type == QLatin1String("pomodoro.pause") && m_state == QLatin1String("focus")) {
        m_state = QStringLiteral("paused");
        sendPomodoro();
    } else if (type == QLatin1String("pomodoro.resume") && m_state == QLatin1String("paused")) {
        m_state = QStringLiteral("focus");
        sendPomodoro();
    } else if (type == QLatin1String("pomodoro.stop")) {
        m_state = QStringLiteral("idle");
        m_remaining = 0;
        m_tick.stop();
        sendPomodoro();
    } else if (type.startsWith(QLatin1String("pomodoro."))) {
        sendPomodoro();   // not valid in this state: just restate the truth
    } else if (type == QLatin1String("pc.wake")) {
        send({{"type", "pc.connection"}, {"online", true}, {"waking", false}});
    } else if (type == QLatin1String("pc.shutdown")) {
        send({{"type", "pc.connection"}, {"online", false}, {"waking", false}});
    } else if (type == QLatin1String("pc.volume")) {
        m_volume = qBound(0, msg.value(QStringLiteral("value")).toInt(), 100);
        sendLevels();
    } else if (type == QLatin1String("pc.mic")) {
        m_mic = qBound(0, msg.value(QStringLiteral("value")).toInt(), 100);
        if (m_mic > 0)
            m_micMuted = false;
        sendLevels();
    } else if (type == QLatin1String("pc.micMute")) {
        m_micMuted = msg.value(QStringLiteral("muted")).toBool();
        sendLevels();
    } else if (type == QLatin1String("pc.brightness")) {
        m_brightness = qBound(0, msg.value(QStringLiteral("value")).toInt(), 100);
        sendLevels();
    } else if (type == QLatin1String("network.scan") || type == QLatin1String("network.connect")
               || type == QLatin1String("network.forget")) {
        sendNetwork(type.mid(type.indexOf(QLatin1Char('.')) + 1), msg.value(QStringLiteral("ssid")).toString());
    } else if (type == QLatin1String("config.set")) {
        send({{"type", "config.changed"}, {"values", msg.value(QStringLiteral("values"))}});
    } else {
        sendError("bad_type");
    }
}

void FakeServer::sendPomodoro()
{
    send({{"type", "pomodoro.state"}, {"state", m_state}, {"remaining", m_remaining}, {"total", m_total},
          {"round", m_round}, {"today", m_today}});
}

// 固定回覆：一律成功，清單只有兩筆。
void FakeServer::sendNetwork(const QString &op, const QString &ssid)
{
    QJsonObject result{{"type", "network.result"}, {"op", op}, {"ok", true}, {"code", "ok"}};
    if (op != QLatin1String("scan"))
        result.insert(QStringLiteral("ssid"), ssid);
    send(result);
    const QJsonArray networks{
        QJsonObject{{"ssid", "Home-5G"}, {"signal", 72}, {"security", "psk"}, {"saved", true}, {"active", true}},
        QJsonObject{{"ssid", "Cafe"}, {"signal", 48}, {"security", "psk"}, {"saved", false}, {"active", false}}};
    send({{"type", "network.list"}, {"scanning", false}, {"networks", networks}});
}

void FakeServer::sendLevels()
{
    send({{"type", "pc.levels"}, {"volume", m_volume}, {"brightness", m_brightness}, {"muted", m_muted},
          {"mic", m_mic}, {"micMuted", m_micMuted}});
}

void FakeServer::tick()
{
    if (m_state != QLatin1String("focus"))
        return;
    if (--m_remaining <= 0) {
        m_state = QStringLiteral("idle");
        m_remaining = 0;
        ++m_today;
        m_tick.stop();
    }
    sendPomodoro();
}
