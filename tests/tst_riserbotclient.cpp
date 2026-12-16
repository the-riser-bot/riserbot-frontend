#include <QJsonDocument>
#include <QJsonObject>
#include <QLocalServer>
#include <QRegularExpression>
#include <QLocalSocket>
#include <QSettings>
#include <QSignalSpy>
#include <QtTest>

#include "CalendarViewModel.h"
#include "DebugLog.h"
#include "LocaleManager.h"
#include "NetworkViewModel.h"
#include "PcViewModel.h"
#include "PomodoroViewModel.h"
#include "RiserbotClient.h"
#include "SettingsViewModel.h"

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

    // Debug log lines currently shown by the filtered view
    static QStringList shownLines()
    {
        const QAbstractItemModel *view = DebugLog::instance()->view();
        QStringList out;
        for (int i = 0; i < view->rowCount(); ++i)
            out << view->index(i, 0).data(DebugLog::TextRole).toString();
        return out;
    }

private slots:
    void initTestCase()
    {
        DebugLog::install();
        QCoreApplication::setOrganizationName(QStringLiteral("RiserBotTest"));
    }

    void init()
    {
        m_name = QStringLiteral("riserbot-test-%1").arg(QCoreApplication::applicationPid());
        QLocalServer::removeServer(m_name);
        QVERIFY(m_server.listen(m_name));
        NetworkViewModel::instance()->resetPending();   // singleton：清掉上一個測試留下的狀態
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
        QCoreApplication::setApplicationVersion(QStringLiteral("9.9.9"));
        m_client->start();
        QVERIFY(accept());
        const QJsonObject o = QJsonDocument::fromJson(readLine()).object();
        QCOMPARE(o["type"].toString(), QStringLiteral("hello"));
        QCOMPARE(o["proto"].toInt(), 1);
        QCOMPARE(o["client"].toString(), QStringLiteral("riserbot-frontend"));
        QCOMPARE(o["version"].toString(), QStringLiteral("9.9.9"));
    }

    void backendVersionFollowsTheConnection()
    {
        auto *s = SettingsViewModel::instance();
        m_client->start();
        QVERIFY(accept());
        QVERIFY(!readLine().isEmpty());
        sendLine(R"({"type":"hello.ack","proto":1,"version":"9.8.7"})");
        QTRY_COMPARE(s->backendVersion(), QStringLiteral("9.8.7"));
        m_peer->disconnectFromServer();   // a stale version must not stay on the About page
        QTRY_COMPARE(s->backendVersion(), QString());
    }

    void aboutVersionCarriesTheCommit()
    {
        const QString v = SettingsViewModel::instance()->about().value(QStringLiteral("version")).toString();
        // X.Y.Z+<commit>[-dirty]; "unknown" when built outside a git checkout
        const QRegularExpression re(QStringLiteral(R"(^\d+\.\d+\.\d+\+([0-9a-f]{7,}(-dirty)?|unknown)$)"));
        QVERIFY2(re.match(v).hasMatch(), qPrintable(v));
    }

    void snapshotUpdatesViewModels()
    {
        handshake();
        sendLine(R"({"type":"network.status","connected":true,"wired":false,"ssid":"Lab","signal":55})");
        QTRY_COMPARE(NetworkViewModel::instance()->ssid(), QStringLiteral("Lab"));
        sendLine(R"({"type":"sync.done"})");
        QTRY_VERIFY(m_client->synced());
    }

    void logsEveryIpcLineBothWays()
    {
        QCoreApplication::processEvents();
        DebugLog::instance()->clear();
        DebugLog::instance()->setFilter(DebugLog::Ipc);
        handshake();
        QTRY_COMPARE(shownLines().size(), 2);
        QVERIFY(shownLines().at(0).startsWith(QStringLiteral("→ {")));
        QVERIFY(shownLines().at(0).contains(QStringLiteral("\"type\":\"hello\"")));
        QCOMPARE(shownLines().at(1), QStringLiteral("← {\"proto\":1,\"type\":\"hello.ack\"}"));
    }

    void ipcLogHidesSecrets()
    {
        handshake();
        QCoreApplication::processEvents();
        DebugLog::instance()->clear();
        DebugLog::instance()->setFilter(DebugLog::Ipc);

        m_client->sendCommand(QStringLiteral("network.connect"),
                              {{"ssid", "Lab"}, {"password", "hunter2hunter2"}});
        m_client->sendCommand(QStringLiteral("config.set"), {{"agent.token", "abcdef123456"}});
        sendLine(R"({"type":"pair.code","code":"123456","expiresMs":1})");

        QTRY_COMPARE(shownLines().size(), 3);
        const QString all = shownLines().join(QLatin1Char('\n'));
        QVERIFY(!all.contains(QStringLiteral("hunter2")));
        QVERIFY(!all.contains(QStringLiteral("abcdef")));
        QVERIFY(!all.contains(QStringLiteral("123456")));
        QVERIFY(all.contains(QStringLiteral("Lab")));
        // only the log is masked, the backend still gets the real value
        QVERIFY(readLine().contains("hunter2hunter2"));
    }

    void debugLogFiltersAndKeepsSeparateLimits()
    {
        auto *log = DebugLog::instance();
        QCoreApplication::processEvents();
        log->clear();
        log->append(DebugLog::Warning, QStringLiteral("t"), QStringLiteral("app line"), false);
        for (int i = 0; i < 600; ++i)
            log->append(DebugLog::Info, QStringLiteral("t"), QString::number(i), true);

        log->setFilter(DebugLog::Other);
        QCOMPARE(shownLines(), QStringList{QStringLiteral("app line")});   // IPC traffic did not push it out
        log->setFilter(DebugLog::Ipc);
        QCOMPARE(shownLines().size(), 500);
        QCOMPARE(shownLines().first(), QStringLiteral("100"));
        log->setFilter(DebugLog::All);
        QCOMPARE(shownLines().size(), 501);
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

    // The singleton is shared between tests: compare deltas, not absolute values.
    void countsIpcTraffic()
    {
        auto *s = SettingsViewModel::instance();
        const int sent = s->ipcSent();
        const int received = s->ipcReceived();
        handshake();   // hello out, hello.ack in
        QCOMPARE(s->ipcSent(), sent + 1);
        QCOMPARE(s->ipcReceived(), received + 1);
        QVERIFY(!s->ipcLastReceived().isEmpty());
        sendLine(R"({"type":"sync.done"})");
        QTRY_COMPARE(s->ipcReceived(), received + 2);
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

    void sendsNetworkCommands()
    {
        handshake();
        auto *net = NetworkViewModel::instance();
        const QString password = QStringLiteral("a\"b\\c 1234");
        net->connectTo(QStringLiteral("Cafe"), password);
        QJsonObject o = QJsonDocument::fromJson(readLine()).object();
        QCOMPARE(o, (QJsonObject{{"type", "network.connect"}, {"ssid", "Cafe"}, {"password", password}}));
        QVERIFY(net->busy());
        QCOMPARE(net->busySsid(), QStringLiteral("Cafe"));
        net->resetPending();
        net->connectTo(QStringLiteral("Guest"));
        o = QJsonDocument::fromJson(readLine()).object();
        QCOMPARE(o, (QJsonObject{{"type", "network.connect"}, {"ssid", "Guest"}}));
        net->resetPending();
        net->forget(QStringLiteral("Guest"));
        o = QJsonDocument::fromJson(readLine()).object();
        QCOMPARE(o, (QJsonObject{{"type", "network.forget"}, {"ssid", "Guest"}}));
        net->resetPending();
        net->scan();
        QCOMPARE(readLine(), QByteArray(R"({"type":"network.scan"})"));
        QVERIFY(net->scanning());
    }

    void appliesNetworkListAndResult()
    {
        handshake();
        auto *net = NetworkViewModel::instance();
        QSignalSpy auth(net, &NetworkViewModel::authFailed);
        net->scan();
        sendLine(R"({"type":"network.result","op":"scan","ok":true,"code":"ok"})");
        sendLine(R"({"type":"network.list","scanning":false,"networks":[{"ssid":"Cafe","signal":48,"security":"psk","saved":false,"active":false}]})");
        QTRY_COMPARE(net->networks().size(), 1);
        QVERIFY(!net->scanning());
        QCOMPARE(net->networks().at(0).toMap().value("ssid").toString(), QStringLiteral("Cafe"));
        // scanning: true 只設旗標，清單保留
        sendLine(R"({"type":"network.list","scanning":true,"networks":[]})");
        QTRY_VERIFY(net->scanning());
        QCOMPARE(net->networks().size(), 1);
        net->resetPending();

        net->connectTo(QStringLiteral("Cafe"), QStringLiteral("wrongpass"));
        sendLine(R"({"type":"network.result","op":"connect","ssid":"Cafe","ok":false,"code":"auth_failed"})");
        QTRY_VERIFY(!net->busy());
        QCOMPARE(net->errorCode(), QStringLiteral("auth_failed"));
        QCOMPARE(net->errorSsid(), QStringLiteral("Cafe"));
        QCOMPARE(auth.size(), 1);
        QCOMPARE(auth.at(0).at(0).toString(), QStringLiteral("Cafe"));
        net->scan();   // 下一個指令清掉錯誤
        QVERIFY(net->errorCode().isEmpty() && net->errorSsid().isEmpty());
    }

    void ignoresCommandsWhileBusy()
    {
        handshake();
        auto *net = NetworkViewModel::instance();
        net->connectTo(QStringLiteral("Cafe"), QStringLiteral("password9"));
        QVERIFY(!readLine().isEmpty());
        net->scan();
        net->connectTo(QStringLiteral("Guest"));
        net->forget(QStringLiteral("Home"));
        QVERIFY(readLine(200).isEmpty());
        QCOMPARE(net->busySsid(), QStringLiteral("Cafe"));
    }

    void clearsPendingOnDisconnect()
    {
        handshake();
        auto *net = NetworkViewModel::instance();
        net->connectTo(QStringLiteral("Cafe"), QStringLiteral("password9"));
        QVERIFY(net->busy());
        m_peer->disconnectFromServer();
        QTRY_VERIFY(!net->busy());
        // 離線時按下的指令送不出去，重新連上後不能卡在「掃描中」
        net->scan();
        QTRY_VERIFY_WITH_TIMEOUT(m_server.hasPendingConnections(), 3000);   // 重連計時器要靠事件迴圈
        QVERIFY(accept());
        QVERIFY(!readLine().isEmpty());
        sendLine(R"({"type":"hello.ack","proto":1})");
        QTRY_VERIFY(!net->scanning());
    }

    void validatesPassword()
    {
        auto *net = NetworkViewModel::instance();
        QVERIFY(!net->validPassword(QString(7, 'a')));
        QVERIFY(net->validPassword(QString(8, 'a')));
        QVERIFY(net->validPassword(QString(63, 'z')));
        QVERIFY(net->validPassword(QString(64, 'F')));
        QVERIFY(!net->validPassword(QString(64, 'z')));
        QVERIFY(!net->validPassword(QString(65, 'a')));
        QVERIFY(!net->validPassword(QStringLiteral("密碼密碼密碼密碼")));
    }

    void netScaleTracksRecentPeak()
    {
        auto *pc = PcViewModel::instance();
        const auto sample = [pc](double down, double up) {
            pc->setStats(0, 0, 0, 0, 0, 0, 0, 0, 0, down, up);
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

    void appliesMicLevels()
    {
        handshake();
        auto *pc = PcViewModel::instance();
        sendLine(R"({"type":"pc.levels","volume":40,"brightness":70,"muted":false,"mic":55,"micMuted":true})");
        QTRY_COMPARE(pc->mic(), 55);
        QVERIFY(pc->micMuted());
    }

    void sendsMicCommands()
    {
        handshake();
        auto *pc = PcViewModel::instance();
        pc->setLevels(40, 70, false, 55, false);
        auto next = [this] { return QJsonDocument::fromJson(readLine()).object(); };

        pc->toggleMicMute();
        QVERIFY(pc->micMuted());
        QCOMPARE(next(), (QJsonObject{{"type", "pc.micMute"}, {"muted", true}}));
        pc->setMic(20);                       // moving the slider unmutes
        QVERIFY(!pc->micMuted());
        QCOMPARE(next(), (QJsonObject{{"type", "pc.mic"}, {"value", 20}}));
        pc->setMic(0);
        QVERIFY(pc->micMuted());              // level 0 counts as muted
        QCOMPARE(next(), (QJsonObject{{"type", "pc.mic"}, {"value", 0}}));
        pc->toggleMicMute();                  // unmute from 0 restores the last level
        QCOMPARE(pc->mic(), 20);
        QVERIFY(!pc->micMuted());
        QCOMPARE(next(), (QJsonObject{{"type", "pc.mic"}, {"value", 20}}));
    }

    void validatesAgentToken()
    {
        auto *s = SettingsViewModel::instance();
        QVERIFY(s->validAgentToken(QStringLiteral("abcd1234")));
        QVERIFY(s->validAgentToken(QString(63, QLatin1Char('~'))));
        QVERIFY(!s->validAgentToken(QString()));
        QVERIFY(!s->validAgentToken(QStringLiteral("abc1234")));            // 7
        QVERIFY(!s->validAgentToken(QString(64, QLatin1Char('a'))));
        QVERIFY(!s->validAgentToken(QStringLiteral("abcd 1234")));          // space
        QVERIFY(!s->validAgentToken(QStringLiteral("abcd1234\u00e9")));     // non-ASCII
    }

    void sendsAgentTokenWithoutStoringOrLoggingIt()
    {
        auto *s = SettingsViewModel::instance();
        s->setBackendState(QStringLiteral("online"));
        handshake();
        QCoreApplication::processEvents();
        DebugLog::instance()->clear();
        DebugLog::instance()->setFilter(DebugLog::Ipc);

        QVERIFY(s->setAgentToken(QStringLiteral("s3cret-token")));
        const QByteArray line = readLine();
        QVERIFY(line.contains("\"config.set\""));
        QVERIFY(line.contains("s3cret-token"));          // the backend gets the real value
        QTRY_COMPARE(shownLines().size(), 1);
        QVERIFY(!shownLines().first().contains(QStringLiteral("s3cret")));
        QCOMPARE(s->values().value("agent.tokenSet").toBool(), true);
        QVERIFY(!s->values().contains("agent.token"));
        QVERIFY(!QSettings().contains("agent.token"));

        // the backend's snapshot wins over the local flag
        sendLine(R"({"type":"config.snapshot","values":{"agent.tokenSet":false}})");
        QTRY_COMPARE(s->values().value("agent.tokenSet").toBool(), false);
    }

    void refusesAgentTokenWhenInvalidOrOffline()
    {
        auto *s = SettingsViewModel::instance();
        s->apply({{"agent.tokenSet", false}});
        QSignalSpy sent(s, &SettingsViewModel::commandRequested);

        s->setBackendState(QStringLiteral("online"));
        QVERIFY(!s->setAgentToken(QStringLiteral("short")));
        s->setBackendState(QStringLiteral("offline"));
        QVERIFY(!s->setAgentToken(QStringLiteral("s3cret-token")));

        QCOMPARE(sent.count(), 0);
        QCOMPARE(s->values().value("agent.tokenSet").toBool(), false);
    }

    void picksTheAddressOfTheActiveLink()
    {
        using Link = NetworkViewModel::Link;
        const QList<Link> both{{false, QStringLiteral("10.0.0.5")}, {true, QStringLiteral("192.168.1.7")}};
        QCOMPARE(NetworkViewModel::pickAddress(both, false), QStringLiteral("192.168.1.7"));   // Wi-Fi in use
        QCOMPARE(NetworkViewModel::pickAddress(both, true), QStringLiteral("10.0.0.5"));       // cable in use
        // no interface of the expected kind (e.g. type unknown): show what there is
        QCOMPARE(NetworkViewModel::pickAddress({{false, QStringLiteral("10.0.0.5")}}, false), QStringLiteral("10.0.0.5"));
        QCOMPARE(NetworkViewModel::pickAddress({}, false), QString());
    }

    void hasNoAddressWhileDisconnected()
    {
        NetworkViewModel::instance()->setStatus(false, false, QString(), 0);
        QCOMPARE(NetworkViewModel::instance()->ip(), QString());
    }

    void listsUpcomingEvents()
    {
        auto *cal = CalendarViewModel::instance();
        cal->setEvents({{"past", 0, 10, "google", false}, {"a", 20, 200, "google", false},
                        {"b", 30, 300, "outlook", false}, {"c", 40, 400, "google", false},
                        {"d", 50, 500, "google", false}});
        const QVariantList list = cal->upcomingEvents(100, 3);
        QCOMPARE(list.size(), 3);
        QCOMPARE(list.first().toMap()["title"].toString(), QStringLiteral("a"));
        QCOMPARE(list.last().toMap()["title"].toString(), QStringLiteral("c"));
        QVERIFY(cal->upcomingEvents(1000, 3).isEmpty());
    }
};

QTEST_GUILESS_MAIN(TstRiserbotClient)
#include "tst_riserbotclient.moc"
