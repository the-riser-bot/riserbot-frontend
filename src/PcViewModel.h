#pragma once
#include <QList>
#include <QObject>
#include <QString>
#include <QVariantList>
#include <QVariantMap>
#include <QtQml/qqmlregistration.h>
#include <algorithm>
#include "Singleton.h"

class PcViewModel : public QObject
{
    Q_OBJECT
    QML_NAMED_ELEMENT(Pc)
    QML_SINGLETON
    Q_PROPERTY(bool online READ online NOTIFY changed FINAL)
    Q_PROPERTY(bool waking READ waking NOTIFY changed FINAL)
    Q_PROPERTY(double cpu READ cpu NOTIFY changed FINAL)
    Q_PROPERTY(double gpu READ gpu NOTIFY changed FINAL)
    Q_PROPERTY(double ram READ ram NOTIFY changed FINAL)
    Q_PROPERTY(QString ramText READ ramText NOTIFY changed FINAL)
    Q_PROPERTY(QString diskText READ diskText NOTIFY changed FINAL)
    Q_PROPERTY(double disk READ disk NOTIFY changed FINAL)
    Q_PROPERTY(int cpuTemp READ cpuTemp NOTIFY changed FINAL)
    Q_PROPERTY(int gpuTemp READ gpuTemp NOTIFY changed FINAL)
    Q_PROPERTY(QString infoName READ infoName NOTIFY changed FINAL)
    Q_PROPERTY(QString infoCpu READ infoCpu NOTIFY changed FINAL)
    Q_PROPERTY(QString infoGpu READ infoGpu NOTIFY changed FINAL)
    Q_PROPERTY(QString infoOs READ infoOs NOTIFY changed FINAL)
    Q_PROPERTY(double ramUsedGB READ ramUsedGB NOTIFY changed FINAL)
    Q_PROPERTY(double ramTotalGB READ ramTotalGB NOTIFY changed FINAL)
    Q_PROPERTY(int cpuMHz READ cpuMHz NOTIFY changed FINAL)   // 0 = unknown
    Q_PROPERTY(double netDownMBs READ netDownMBs NOTIFY changed FINAL)
    Q_PROPERTY(double netUpMBs READ netUpMBs NOTIFY changed FINAL)
    Q_PROPERTY(double netScaleMBs READ netScaleMBs NOTIFY changed FINAL)
    Q_PROPERTY(int volume READ volume NOTIFY changed FINAL)
    Q_PROPERTY(int brightness READ brightness NOTIFY changed FINAL)
    Q_PROPERTY(bool muted READ muted NOTIFY changed FINAL)
    Q_PROPERTY(int mic READ mic NOTIFY changed FINAL)
    Q_PROPERTY(bool micMuted READ micMuted NOTIFY changed FINAL)
    Q_PROPERTY(QVariantList cpuHistory READ cpuHistory NOTIFY changed FINAL)
    Q_PROPERTY(QVariantList gpuHistory READ gpuHistory NOTIFY changed FINAL)
    Q_PROPERTY(QVariantList macros READ macros NOTIFY changed FINAL)

public:
    explicit PcViewModel(QObject *parent) : QObject(parent) {}
    RB_SINGLETON(PcViewModel)

    bool online() const { return m_online; }
    bool waking() const { return m_waking; }
    double cpu() const { return m_cpu; }
    double gpu() const { return m_gpu; }
    double ram() const { return m_ram; }
    QString ramText() const { return capacityText(m_ramUsedGB, m_ramTotalGB); }
    double disk() const { return m_disk; }
    QString diskText() const { return capacityText(m_diskUsedGB, m_diskTotalGB); }
    int cpuTemp() const { return m_cpuTemp; }
    int gpuTemp() const { return m_gpuTemp; }
    QString infoName() const { return m_infoName; }
    QString infoCpu() const { return m_infoCpu; }
    QString infoGpu() const { return m_infoGpu; }
    QString infoOs() const { return m_infoOs; }
    double ramUsedGB() const { return m_ramUsedGB; }
    double ramTotalGB() const { return m_ramTotalGB; }
    int cpuMHz() const { return m_cpuMHz; }
    double netDownMBs() const { return m_down; }
    double netUpMBs() const { return m_up; }
    // 網速進度條的滿格值：最近樣本中 Rx / Tx 的最大值，最小 1 MB/s
    double netScaleMBs() const
    { return m_netPeaks.isEmpty() ? 1.0 : std::max(1.0, *std::max_element(m_netPeaks.cbegin(), m_netPeaks.cend())); }
    int volume() const { return m_volume; }
    int brightness() const { return m_brightness; }
    bool muted() const { return m_muted || m_volume == 0; }   // volume 0 counts as muted
    int mic() const { return m_mic; }
    bool micMuted() const { return m_micMuted || m_mic == 0; }   // level 0 counts as muted
    QVariantList cpuHistory() const { return m_cpuHist; }
    QVariantList gpuHistory() const { return m_gpuHist; }
    QVariantList macros() const { return m_macros; }

    // Backend -> UI
    void setConnection(bool online, bool waking)
    {
        m_online = online; m_waking = waking;
        if (!online) m_netPeaks.clear();   // 重新上線不沿用舊峰值
        emit changed();
    }
    void setInfo(const QString &name, const QString &cpu, const QString &gpu, const QString &os)
    {
        m_infoName = name; m_infoCpu = cpu; m_infoGpu = gpu; m_infoOs = os;
        emit changed();
    }
    void setStats(double cpu, double gpu, double ramUsedGB, double ramTotalGB,
                  double diskUsedGB, double diskTotalGB,
                  int cpuTemp, int gpuTemp, int cpuMHz, double down, double up)
    {
        m_cpu = cpu; m_gpu = gpu;
        m_ramUsedGB = ramUsedGB; m_ramTotalGB = ramTotalGB;
        m_ram = ramTotalGB > 0 ? ramUsedGB * 100.0 / ramTotalGB : 0;
        m_diskUsedGB = diskUsedGB; m_diskTotalGB = diskTotalGB;   // all disks summed
        m_disk = diskTotalGB > 0 ? diskUsedGB * 100.0 / diskTotalGB : 0;
        m_cpuTemp = cpuTemp; m_gpuTemp = gpuTemp; m_cpuMHz = cpuMHz; m_down = down; m_up = up;
        m_netPeaks.append(std::max(down, up));
        if (m_netPeaks.size() > kNetSamples) m_netPeaks.removeFirst();
        emit changed();
    }
    void setHistory(const QVariantList &cpu, const QVariantList &gpu)
    { m_cpuHist = cpu; m_gpuHist = gpu; emit changed(); }
    void setLevels(int volume, int brightness, bool muted = false, int mic = 0, bool micMuted = false)
    {
        m_volume = volume; m_brightness = brightness; m_muted = muted;
        m_mic = mic; m_micMuted = micMuted;
        if (volume > 0) m_lastVolume = volume;
        if (mic > 0) m_lastMic = mic;
        emit changed();
    }
    void setMacros(const QVariantList &m) { m_macros = m; emit changed(); }

    // UI -> backend
    Q_INVOKABLE void wake()     { emit commandRequested(QStringLiteral("pc.wake"), {}); }
    Q_INVOKABLE void shutdown() { emit commandRequested(QStringLiteral("pc.shutdown"), {}); }
    Q_INVOKABLE void sleep()    { emit commandRequested(QStringLiteral("pc.sleep"), {}); }
    Q_INVOKABLE void reboot()   { emit commandRequested(QStringLiteral("pc.reboot"), {}); }
    Q_INVOKABLE void logout()   { emit commandRequested(QStringLiteral("pc.logout"), {}); }
    Q_INVOKABLE void lock()     { emit commandRequested(QStringLiteral("pc.lock"), {}); }
    Q_INVOKABLE void setVolume(int v)
    {
        m_volume = v;                   // optimistic; backend value overwrites
        if (v > 0) { m_muted = false; m_lastVolume = v; }   // moving the slider unmutes
        emit changed();
        emit commandRequested(QStringLiteral("pc.volume"), {{QStringLiteral("value"), v}});
    }
    Q_INVOKABLE void setMic(int v)
    {
        m_mic = v;                      // optimistic; backend value overwrites
        if (v > 0) { m_micMuted = false; m_lastMic = v; }   // moving the slider unmutes
        emit changed();
        emit commandRequested(QStringLiteral("pc.mic"), {{QStringLiteral("value"), v}});
    }
    Q_INVOKABLE void toggleMicMute()
    {
        if (m_mic == 0) { setMic(m_lastMic); return; }   // "unmute" from 0: restore last level
        m_micMuted = !m_micMuted;                          // optimistic; backend value overwrites
        emit changed();
        emit commandRequested(QStringLiteral("pc.micMute"), {{QStringLiteral("muted"), m_micMuted}});
    }
    Q_INVOKABLE void setBrightness(int v)
    {
        m_brightness = v; emit changed();
        emit commandRequested(QStringLiteral("pc.brightness"), {{QStringLiteral("value"), v}});
    }
    Q_INVOKABLE void runMacro(const QString &id)
    {
        if (id == QLatin1String("mute")) {
            if (m_volume == 0) { setVolume(m_lastVolume); return; }   // "Unmute" from 0: restore last level
            m_muted = !m_muted;                                        // optimistic; backend value overwrites
            emit changed();
        }
        emit commandRequested(QStringLiteral("pc.macro"), {{QStringLiteral("id"), id}});
    }

signals:
    void changed();
    void commandRequested(const QString &type, const QVariantMap &args);

private:
    // "used / total" in a shared unit: GB, or TB when the total is above 128 GB.
    static QString capacityText(double usedGB, double totalGB)
    {
        const bool tb = totalGB > 128.0;
        const double div = tb ? 1024.0 : 1.0;
        const int prec = tb ? 2 : 1;
        return QStringLiteral("%1 / %2 %3")
            .arg(usedGB / div, 0, 'f', prec)
            .arg(totalGB / div, 0, 'f', prec)
            .arg(tb ? QStringLiteral("TB") : QStringLiteral("GB"));
    }
    QString m_infoName, m_infoCpu, m_infoGpu, m_infoOs;
    bool m_online = false, m_waking = false, m_muted = false;
    int m_lastVolume = 30;
    int m_lastMic = 30;
    int m_mic = 0;
    bool m_micMuted = false;
    static constexpr int kNetSamples = 60;   // 約 60 秒（pc.stats 每秒一次）
    QList<double> m_netPeaks;                // 每筆樣本的 max(down, up)
    double m_cpu = 0, m_gpu = 0, m_ram = 0, m_ramUsedGB = 0, m_ramTotalGB = 0, m_diskUsedGB = 0, m_diskTotalGB = 0, m_disk = 0, m_down = 0, m_up = 0;
    int m_cpuTemp = 0, m_gpuTemp = 0, m_cpuMHz = 0, m_volume = 0, m_brightness = 0;
    QVariantList m_cpuHist, m_gpuHist, m_macros;
};
