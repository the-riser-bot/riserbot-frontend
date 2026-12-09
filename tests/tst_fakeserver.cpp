#include <QJsonDocument>
#include <QJsonObject>
#include <QLocalSocket>
#include <QtTest>

#include "FakeServer.h"
#include "snapshot.h"

// FakeServer driven by a bare QLocalSocket (no RiserbotClient involved).
class TstFakeServer : public QObject
{
    Q_OBJECT

    QString m_name;
    FakeServer *m_server = nullptr;
    QLocalSocket m_sock;
    QByteArray m_in;

    QByteArray readLine(int ms = 1000)
    {
        QElapsedTimer t;
        t.start();
        while (!m_in.contains('\n') && t.elapsed() < ms) {
            QCoreApplication::processEvents(QEventLoop::AllEvents, 20);
            m_sock.waitForReadyRead(10);
            m_in += m_sock.readAll();
        }
        const int i = m_in.indexOf('\n');
        if (i < 0)
            return {};
        const QByteArray l = m_in.left(i);
        m_in.remove(0, i + 1);
        return l;
    }
    static QJsonObject obj(const QByteArray &l) { return QJsonDocument::fromJson(l).object(); }
    static QString typeOf(const QByteArray &l) { return QJsonDocument::fromJson(l).object()["type"].toString(); }
    void send(const QByteArray &json)
    {
        m_sock.write(json + '\n');
        m_sock.flush();
    }
    void helloAndSync()
    {
        send(R"({"type":"hello","proto":1,"client":"riserbot-frontend"})");
        QCOMPARE(typeOf(readLine()), QStringLiteral("hello.ack"));
        for (;;) {
            const QByteArray l = readLine();
            QVERIFY(!l.isEmpty());
            if (typeOf(l) == QLatin1String("sync.done"))
                break;
        }
    }

private slots:
    void init()
    {
        m_name = QStringLiteral("riserbot-fake-test-%1").arg(QCoreApplication::applicationPid());
        m_server = new FakeServer(m_name, 0, this);
        QVERIFY(m_server->listen());
        m_sock.connectToServer(m_name);
        QVERIFY(m_sock.waitForConnected(2000));
        m_in.clear();
    }
    void cleanup()
    {
        m_sock.abort();
        delete m_server;
        m_server = nullptr;
    }

    void handshakeOrder()
    {
        send(R"({"type":"hello","proto":1,"client":"riserbot-frontend"})");
        QCOMPARE(typeOf(readLine()), QStringLiteral("hello.ack"));
        const auto snapshot = fakeSnapshotLines();
        for (const QByteArray &expected : snapshot)
            QCOMPARE(readLine(), expected);
        QCOMPARE(typeOf(readLine()), QStringLiteral("sync.done"));
    }

    void rejectsWrongProto()
    {
        send(R"({"type":"hello","proto":99,"client":"riserbot-frontend"})");
        QCOMPARE(obj(readLine()), QJsonObject({{"type", "error"}, {"code", "proto_mismatch"}}));
    }

    void pomodoroStartAnswersWithState()
    {
        helloAndSync();
        send(R"({"type":"pomodoro.start"})");
        const QJsonObject o = QJsonDocument::fromJson(readLine()).object();
        QCOMPARE(o["type"].toString(), QStringLiteral("pomodoro.state"));
        QCOMPARE(o["state"].toString(), QStringLiteral("focus"));
        send(R"({"type":"pomodoro.stop"})");
        // ticks may arrive first; look for the idle state
        for (int i = 0; i < 5; ++i) {
            const QJsonObject s = QJsonDocument::fromJson(readLine()).object();
            if (s["state"].toString() == QLatin1String("idle"))
                return;
        }
        QFAIL("no idle state after pomodoro.stop");
    }

    void configSetIsEchoedAsChanged()
    {
        helloAndSync();
        send(R"({"type":"config.set","values":{"pomodoro.focus":30}})");
        const QJsonObject o = QJsonDocument::fromJson(readLine()).object();
        QCOMPARE(o["type"].toString(), QStringLiteral("config.changed"));
        QCOMPARE(o["values"].toObject()["pomodoro.focus"].toInt(), 30);
    }

    void pcShutdownAndWake()
    {
        helloAndSync();
        send(R"({"type":"pc.shutdown"})");
        QCOMPARE(obj(readLine()), (QJsonObject{{"type", "pc.connection"}, {"online", false}, {"waking", false}}));
        send(R"({"type":"pc.wake"})");
        QCOMPARE(obj(readLine()), (QJsonObject{{"type", "pc.connection"}, {"online", true}, {"waking", false}}));
    }

    void micCommandsAnswerLevels()
    {
        helloAndSync();
        send(R"({"type":"pc.mic","value":35})");
        QJsonObject o = obj(readLine());
        QCOMPARE(o["type"].toString(), QStringLiteral("pc.levels"));
        QCOMPARE(o["mic"].toInt(), 35);
        QCOMPARE(o["micMuted"].toBool(), false);
        send(R"({"type":"pc.micMute","muted":true})");
        o = obj(readLine());
        QCOMPARE(o["mic"].toInt(), 35);
        QCOMPARE(o["micMuted"].toBool(), true);
    }

    void networkCommandsAnswerResultAndList()
    {
        helloAndSync();
        send(R"({"type":"network.scan"})");
        QCOMPARE(obj(readLine()), (QJsonObject{{"type", "network.result"}, {"op", "scan"}, {"ok", true}, {"code", "ok"}}));
        QCOMPARE(typeOf(readLine()), QStringLiteral("network.list"));
        send(R"({"type":"network.connect","ssid":"Cafe","password":"password9"})");
        QCOMPARE(obj(readLine()), (QJsonObject{{"type", "network.result"}, {"op", "connect"}, {"ssid", "Cafe"},
                                               {"ok", true}, {"code", "ok"}}));
        QCOMPARE(typeOf(readLine()), QStringLiteral("network.list"));
        send(R"({"type":"network.forget","ssid":"Cafe"})");
        QCOMPARE(obj(readLine())["op"].toString(), QStringLiteral("forget"));
        QCOMPARE(typeOf(readLine()), QStringLiteral("network.list"));
    }

    void badJsonGetsBadJsonError()
    {
        send("garbage");
        QCOMPARE(obj(readLine()), QJsonObject({{"type", "error"}, {"code", "bad_json"}}));
    }

    void commandBeforeHelloIsNotReady()
    {
        send(R"({"type":"pomodoro.start"})");
        QCOMPARE(obj(readLine()), QJsonObject({{"type", "error"}, {"code", "not_ready"}}));
    }
};

QTEST_GUILESS_MAIN(TstFakeServer)
#include "tst_fakeserver.moc"
