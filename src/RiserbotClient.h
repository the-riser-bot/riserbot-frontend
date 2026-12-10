#pragma once
#include <QByteArray>
#include <QLocalSocket>
#include <QObject>
#include <QString>
#include <QTimer>
#include <QVariantMap>

// UI side of the riserbotd link (plan.md §3.2/§3.3, external/contracts/ipc.schema.json):
// QLocalSocket + NDJSON. Sends `hello`, takes the snapshot and the pushed changes and feeds
// them to the ViewModels through the same setters MockBackend uses; ViewModel
// `commandRequested(type, args)` signals are sent as commands. Reconnects with back-off.
class RiserbotClient : public QObject
{
    Q_OBJECT

public:
    static constexpr int kProto = 1;
    static constexpr int kMaxLine = 64 * 1024;   // longer lines close the connection

    // `serverName` is a QLocalSocket name: a socket path on Linux (/run/riserbot/frontend.sock)
    explicit RiserbotClient(const QString &serverName, QObject *parent = nullptr);

    ~RiserbotClient() override;

    void start();
    bool connected() const { return m_ready; }   // hello.ack received
    bool synced() const { return m_synced; }     // sync.done received on this connection

    // Delay before reconnect attempt number `attempt` (0-based): 0.5, 1, 2, then 5 s.
    static int backoffMs(int attempt);

    // Sends one command; dropped (not queued) unless connected(), and while applying backend state.
    void sendCommand(const QString &type, const QVariantMap &args);

signals:
    void connectionChanged(bool connected);

private:
    void onConnected();
    void onReadyRead();
    void onDisconnected();
    void scheduleReconnect();
    void dropConnection();
    void handleLine(const QByteArray &line);
    void dispatch(const QString &type, const QJsonObject &msg);
    void write(const QJsonObject &obj);

    QString m_name;
    QLocalSocket m_socket;
    QTimer m_retry;
    QByteArray m_buf;
    int m_attempt = 0;
    bool m_ready = false;
    bool m_synced = false;
    bool m_applying = false;   // true while backend state is pushed into ViewModels
};
