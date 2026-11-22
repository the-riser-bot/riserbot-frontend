#pragma once
#include <QObject>
#include <QVariantList>
#include <QVariantMap>
#include <QtQml/qqmlregistration.h>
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
    Q_PROPERTY(double disk READ disk NOTIFY changed FINAL)
    Q_PROPERTY(int cpuTemp READ cpuTemp NOTIFY changed FINAL)
    Q_PROPERTY(int gpuTemp READ gpuTemp NOTIFY changed FINAL)
    Q_PROPERTY(double netDownMBs READ netDownMBs NOTIFY changed FINAL)
    Q_PROPERTY(double netUpMBs READ netUpMBs NOTIFY changed FINAL)
    Q_PROPERTY(int volume READ volume NOTIFY changed FINAL)
    Q_PROPERTY(int brightness READ brightness NOTIFY changed FINAL)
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
    double disk() const { return m_disk; }
    int cpuTemp() const { return m_cpuTemp; }
    int gpuTemp() const { return m_gpuTemp; }
    double netDownMBs() const { return m_down; }
    double netUpMBs() const { return m_up; }
    int volume() const { return m_volume; }
    int brightness() const { return m_brightness; }
    QVariantList cpuHistory() const { return m_cpuHist; }
    QVariantList gpuHistory() const { return m_gpuHist; }
    QVariantList macros() const { return m_macros; }

    // Backend -> UI
    void setConnection(bool online, bool waking) { m_online = online; m_waking = waking; emit changed(); }
    void setStats(double cpu, double gpu, double ram, double disk,
                  int cpuTemp, int gpuTemp, double down, double up)
    {
        m_cpu = cpu; m_gpu = gpu; m_ram = ram; m_disk = disk;
        m_cpuTemp = cpuTemp; m_gpuTemp = gpuTemp; m_down = down; m_up = up;
        emit changed();
    }
    void setHistory(const QVariantList &cpu, const QVariantList &gpu)
    { m_cpuHist = cpu; m_gpuHist = gpu; emit changed(); }
    void setLevels(int volume, int brightness) { m_volume = volume; m_brightness = brightness; emit changed(); }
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
        m_volume = v; emit changed();   // optimistic; backend value overwrites
        emit commandRequested(QStringLiteral("pc.volume"), {{QStringLiteral("value"), v}});
    }
    Q_INVOKABLE void setBrightness(int v)
    {
        m_brightness = v; emit changed();
        emit commandRequested(QStringLiteral("pc.brightness"), {{QStringLiteral("value"), v}});
    }
    Q_INVOKABLE void runMacro(const QString &id)
    { emit commandRequested(QStringLiteral("pc.macro"), {{QStringLiteral("id"), id}}); }

signals:
    void changed();
    void commandRequested(const QString &type, const QVariantMap &args);

private:
    bool m_online = false, m_waking = false;
    double m_cpu = 0, m_gpu = 0, m_ram = 0, m_disk = 0, m_down = 0, m_up = 0;
    int m_cpuTemp = 0, m_gpuTemp = 0, m_volume = 0, m_brightness = 0;
    QVariantList m_cpuHist, m_gpuHist, m_macros;
};
