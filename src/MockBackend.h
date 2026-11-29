// PC 開發用的假後端：用模擬資料餵 ViewModel，並回應它們的指令。
#ifndef RISERBOT_FRONTEND_MOCKBACKEND_H_
#define RISERBOT_FRONTEND_MOCKBACKEND_H_

#include <QList>
#include <QObject>
#include <QStringList>
#include <QTimer>
#include <QVariantMap>
#include <QtQml/qqmlregistration.h>
#include "PomodoroViewModel.h"
#include "Singleton.h"

// Stand-in for riserbotd on a PC: feeds the ViewModels with simulated data and
// answers their commands. The Pi build replaces this with RiserbotClient
// (QLocalSocket + NDJSON) that calls the same ViewModel setters.
class MockBackend : public QObject
{
    Q_OBJECT
    QML_NAMED_ELEMENT(Dev)
    QML_SINGLETON

public:
    explicit MockBackend(QObject *parent);
    RB_SINGLETON(MockBackend)

    // Developer shortcuts (bound in Main.qml)
    Q_INVOKABLE void seedCalendar(int firstInMin = 40);
    Q_INVOKABLE void toggleOnline();
    Q_INVOKABLE void toggleNetwork();
    Q_INVOKABLE void addModule();
    Q_INVOKABLE void removeModule();
    Q_INVOKABLE void toggleWired();

private slots:
    void onCommand(const QString &type, const QVariantMap &args);
    void tick();
    void firmwareStep();

private:
    void publishWeather();
    void publishPomodoro();
    void tickPomodoro();
    void tickPc();
    void tickWifi();
    void networkCommand(const QString &type, const QVariantMap &args);
    void publishNetworks();
    int minutes(const char *key) const;

    QTimer m_timer;
    QTimer m_fwTimer;

    // pc
    bool m_online = true, m_waking = false;
    static constexpr double kMockRamTotalGB = 64;   // try 192 to see the TB format
    static constexpr double kMockDiskTotalGB = 1862;   // all disks summed (~2 TB)
    double m_cpu = 28, m_gpu = 12, m_ram = 58;   // m_ram in %
    QList<double> m_cpuHist, m_gpuHist;

    // pomodoro
    PomodoroViewModel::State m_state = PomodoroViewModel::Idle;
    int m_remaining = 0, m_total = 0, m_round = 1, m_today = 3;

    // weather
    bool m_networkUp = true;
    double m_wifi = 72;
    QString m_ssid;                  // 目前連上的 Wi-Fi，空字串 = 沒連
    QVariantList m_networks;         // 假的掃描清單（鍵同 network.list）
    bool m_wired = false;
    qint64 m_weatherAt = 0;

    // modules
    QString m_fwId;
    int m_fwProgress = 0;
    int m_modSeq = 0;
    QStringList m_modIds;   // mock modules in attach order, for removeModule()
};

#endif  // RISERBOT_FRONTEND_MOCKBACKEND_H_
