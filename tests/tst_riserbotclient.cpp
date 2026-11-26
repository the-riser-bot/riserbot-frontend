#include <QJsonDocument>
#include <QJsonObject>
#include <QLocalServer>
#include <QLocalSocket>
#include <QSignalSpy>
#include <QtTest>

#include "LocaleManager.h"
#include "NetworkViewModel.h"
#include "PcViewModel.h"
#include "PomodoroViewModel.h"
#include "RiserbotClient.h"

// RiserbotClient against a QLocalServer playing riserbotd.
class TstRiserbotClient : public QObject
{
    Q_OBJECT

private:
    QString m_name;
    QLocalServer m_server;
    QLocalSocket *m_peer = nullptr;   // server side of the client's connection
    RiserbotClient *m_client = nullptr;
    QByteArray m_in;

    // Waits for the client to connect; returns false on timeout.
    bool accept(int ms = 3000)
    {
        if (!m_server.hasPendingConnections() && !m_server.waitForNewConnection(ms))
            return false;
        delete m_peer;
        m_peer = m_server.nextPendingConnection();
        m_in.clear();
        return true;
    }

    void sendRaw(const QByteArray &bytes)
    {
        m_peer->write(bytes);
        m_peer->flush();
    }
    void sendLine(const QByteArray &json) { sendRaw(json + '\n'); }

    // Next complete line the client sent ("" on timeout).
    QByteArray readLine(int ms = 1000)
    {
        QElapsedTimer t;
        t.start();
        while (!m_in.contains('\n') && t.elapsed() < ms) {
            // client and fake peer share this thread: let the client flush its writes
            QCoreApplication::processEvents(QEventLoop::AllEvents, 20);
            m_peer->waitForReadyRead(10);
            m_in += m_peer->readAll();
        }
        const int i = m_in.indexOf('\n');
        if (i < 0)
            return {};
        const QByteArray line = m_in.left(i);
        m_in.remove(0, i + 1);
        return line;
    }

    // Connect + hello + hello.ack; leaves the client ready.
    void handshake()
    {
        m_client->start();
        QVERIFY(accept());
        QVERIFY(!readLine().isEmpty());
        sendLine(R"({"type":"hello.ack","proto":1})");
        QTRY_VERIFY(m_client->connected());
    }

private slots:
    void init()
    {
        m_name = QStringLiteral("riserbot-test-%1").arg(QCoreApplication::applicationPid());
        QLocalServer::removeServer(m_name);
        QVERIFY(m_server.listen(m_name));
        m_client = new RiserbotClient(m_name, this);
    }

    void cleanup()
    {
        delete m_client;
        m_client = nullptr;
        delete m_peer;
        m_peer = nullptr;
        m_server.close();
    }

    void sendsHelloOnConnect()
    {
        m_client->start();
        QVERIFY(accept());
        const QJsonObject o = QJsonDocument::fromJson(readLine()).object();
        QCOMPARE(o["type"].toString(), QStringLiteral("hello"));
        QCOMPARE(o["proto"].toInt(), 1);
        QCOMPARE(o["client"].toString(), QStringLiteral("riserbot-frontend"));
    }

    void snapshotUpdatesViewModels()
    {
        handshake();
        sendLine(R"({"type":"network.status","connected":true,"wired":false,"ssid":"Lab","signal":55})");
        QTRY_COMPARE(NetworkViewModel::instance()->ssid(), QStringLiteral("Lab"));
        sendLine(R"({"type":"sync.done"})");
        QTRY_VERIFY(m_client->synced());
    }

    void splitsLinesAcrossReads()
    {
        handshake();
        const QByteArray line = R"({"type":"pomodoro.state","state":"focus","remaining":600,"total":1500,"round":2,"today":4})";
        sendRaw(line.left(30));
        QTest::qWait(100);
        QCOMPARE(PomodoroViewModel::instance()->state(), PomodoroViewModel::Idle);
        sendRaw(line.mid(30) + '\n');
        QTRY_COMPARE(PomodoroViewModel::instance()->state(), PomodoroViewModel::Focus);
        QCOMPARE(PomodoroViewModel::instance()->remainingSec(), 600);
    }

    void handlesTwoLinesInOneRead()
    {
        handshake();
        sendRaw(R"({"type":"network.status","connected":true,"wired":true,"ssid":null,"signal":100})"
                "\n"
                R"({"type":"pomodoro.state","state":"short_break","remaining":300,"total":300,"round":2,"today":5})"
                "\n");
        QTRY_COMPARE(PomodoroViewModel::instance()->state(), PomodoroViewModel::ShortBreak);
        QVERIFY(NetworkViewModel::instance()->wired());
    }

    void ignoresBadJsonAndUnknownType()
    {
        handshake();
        sendRaw("not json\n[1,2]\n{\"type\":\"nope\"}\n");
        sendLine(R"({"type":"network.status","connected":true,"wired":false,"ssid":"After","signal":80})");
        QTRY_COMPARE(NetworkViewModel::instance()->ssid(), QStringLiteral("After"));
        QVERIFY(m_client->connected());
    }

    void unknownPomodoroStateIsIgnored()
    {
        handshake();
        sendLine(R"({"type":"pomodoro.state","state":"long_break","remaining":900,"total":900,"round":4,"today":6})");
        QTRY_COMPARE(PomodoroViewModel::instance()->state(), PomodoroViewModel::LongBreak);
        sendLine(R"({"type":"pomodoro.state","state":"bogus","remaining":1,"total":1,"round":1,"today":0})");
        QTest::qWait(150);
        QCOMPARE(PomodoroViewModel::instance()->state(), PomodoroViewModel::LongBreak);
    }

    void dropsOversizedLineAndReconnects()
    {
        handshake();
        QLocalSocket *first = m_peer;
        QSignalSpy gone(first, &QLocalSocket::disconnected);
        sendRaw(QByteArray(70000, 'a'));
        QTRY_VERIFY(!gone.isEmpty());
        QVERIFY(!m_client->connected());
        // client reconnects after the first back-off step
        // (single thread: the retry timer needs the event loop, so poll through it)
        QTRY_VERIFY_WITH_TIMEOUT(m_server.hasPendingConnections(), 3000);
    }

    // Regression: a refused connect keeps retrying until the server is back (the server went away, e.g. Ctrl+C).
    void keepsRetryingWhileServerIsDown()
    {
        m_server.close();
        m_client->start();
        QTest::qWait(1800);   // several failed attempts: 0.5 s, 1 s, ...
        QVERIFY(m_server.listen(m_name));
        QTRY_VERIFY_WITH_TIMEOUT(m_server.hasPendingConnections(), 6000);   // single thread: poll through the event loop
        QVERIFY(accept());
        QVERIFY(!readLine().isEmpty());   // hello
        sendLine(R"({"type":"hello.ack","proto":1})");
        QTRY_VERIFY(m_client->connected());
    }

    void dropsCommandsWhileDisconnected()
    {
        PomodoroViewModel::instance()->start();   // not connected yet
        m_client->start();
        QVERIFY(accept());
        QVERIFY(!readLine().isEmpty());           // hello
        PomodoroViewModel::instance()->start();   // connected but no hello.ack yet
        sendLine(R"({"type":"hello.ack","proto":1})");
        QTRY_VERIFY(m_client->connected());
        QVERIFY(readLine(200).isEmpty());         // nothing was queued
    }

    void sendsCommandsWhenReady()
    {
        handshake();
        PomodoroViewModel::instance()->start();
        QCOMPARE(readLine(), QByteArray(R"({"type":"pomodoro.start"})"));
    }

    void wrapsConfigSetInValues()
    {
        handshake();
        m_client->sendCommand(QStringLiteral("config.set"), {{QStringLiteral("pomodoro.focus"), 30}});
        const QJsonObject o = QJsonDocument::fromJson(readLine()).object();
        QCOMPARE(o["type"].toString(), QStringLiteral("config.set"));
        QCOMPARE(o["values"].toObject()["pomodoro.focus"].toInt(), 30);
    }

    void doesNotEchoBackendConfig()
    {
        handshake();
        sendLine(R"({"type":"config.snapshot","values":{"locale":"en","pomodoro.focus":20}})");
        QTRY_COMPARE(LocaleManager::instance()->locale(), QStringLiteral("en"));
        QVERIFY(readLine(200).isEmpty());   // applying backend state must not send config.set back
    }

    void backoffSequence()
    {
        QCOMPARE(RiserbotClient::backoffMs(0), 500);
        QCOMPARE(RiserbotClient::backoffMs(1), 1000);
        QCOMPARE(RiserbotClient::backoffMs(2), 2000);
        QCOMPARE(RiserbotClient::backoffMs(3), 5000);
        QCOMPARE(RiserbotClient::backoffMs(9), 5000);
    }

    void netScaleTracksRecentPeak()
    {
        auto *pc = PcViewModel::instance();
        const auto sample = [pc](double down, double up) {
            pc->setStats(0, 0, 0, 0, 0, 0, 0, 0, down, up);
        };
        pc->setConnection(false, false);
        pc->setConnection(true, false);
        QCOMPARE(pc->netScaleMBs(), 1.0);
        sample(0.2, 0.1);
        QCOMPARE(pc->netScaleMBs(), 1.0);          // floor
        sample(2.0, 8.0);
        QCOMPARE(pc->netScaleMBs(), 8.0);          // shared by down and up
        for (int i = 0; i < 59; ++i)
            sample(3.0, 0.0);
        QCOMPARE(pc->netScaleMBs(), 8.0);          // still inside the 60 samples
        sample(3.0, 0.0);
        QCOMPARE(pc->netScaleMBs(), 3.0);          // peak dropped out
        pc->setConnection(false, false);
        QCOMPARE(pc->netScaleMBs(), 1.0);          // cleared when offline
        pc->setConnection(true, false);
        QCOMPARE(pc->netScaleMBs(), 1.0);
    }
};

QTEST_GUILESS_MAIN(TstRiserbotClient)
#include "tst_riserbotclient.moc"
