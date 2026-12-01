#pragma once
#include <QByteArray>
#include <QJsonObject>
#include <QLocalServer>
#include <QLocalSocket>
#include <QObject>
#include <QPointer>
#include <QTimer>

// Stand-in for riserbotd on a PC, speaking the UI side of ipc.schema.json over a local socket:
// hello -> hello.ack -> snapshot (snapshot.h) -> sync.done, then answers a few commands.
// It keeps just enough state (pomodoro, PC power, levels) to see the UI react. Not a real
// riserbotd: nothing here is persisted and most commands are answered with error{bad_type}.
class FakeServer : public QObject
{
    Q_OBJECT

public:
    // dropAfterSec > 0: close each connection that many seconds after its hello (tests reconnects)
    FakeServer(const QString &name, int dropAfterSec, QObject *parent = nullptr);
    bool listen();

private:
    void onNewConnection();
    void onReadyRead();
    void handleLine(const QByteArray &line);
    void handleCommand(const QString &type, const QJsonObject &msg);
    void send(const QJsonObject &obj);
    void sendError(const char *code);
    void sendPomodoro();
    void sendLevels();
    void sendNetwork(const QString &op, const QString &ssid);
    void tick();

    QString m_name;
    int m_dropAfterSec;
    QLocalServer m_server;
    QPointer<QLocalSocket> m_peer;
    QByteArray m_buf;
    bool m_helloDone = false;
    QTimer m_tick;

    // pomodoro
    QString m_state = QStringLiteral("idle");
    int m_remaining = 0, m_total = 1500, m_round = 1, m_today = 3;
    // pc
    int m_volume = 45, m_brightness = 70;
    bool m_muted = false;
    int m_mic = 60;
    bool m_micMuted = false;
};
