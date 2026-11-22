#pragma once
#include <QObject>
#include <QString>
#include <QtQml/qqmlregistration.h>
#include "Singleton.h"

// Current Wi-Fi link of the RiserBot itself.
class NetworkViewModel : public QObject
{
    Q_OBJECT
    QML_NAMED_ELEMENT(Network)
    QML_SINGLETON
    Q_PROPERTY(bool connected READ connected NOTIFY changed FINAL)
    Q_PROPERTY(bool wired READ wired NOTIFY changed FINAL)     // Ethernet (LAN) is the active link
    Q_PROPERTY(QString ssid READ ssid NOTIFY changed FINAL)
    Q_PROPERTY(int signal READ signal NOTIFY changed FINAL)   // 0-100 %
    Q_PROPERTY(int level READ level NOTIFY changed FINAL)     // 0 = off, 1-3 bars

public:
    explicit NetworkViewModel(QObject *parent) : QObject(parent) {}
    RB_SINGLETON(NetworkViewModel)

    bool connected() const { return m_connected; }
    bool wired() const { return m_wired; }
    QString ssid() const { return m_ssid; }
    int signal() const { return m_signal; }
    int level() const { return !m_connected ? 0 : m_signal >= 67 ? 3 : m_signal >= 34 ? 2 : 1; }

    // Backend -> UI
    void setStatus(bool connected, bool wired, const QString &ssid, int signalPercent)
    {
        if (m_connected == connected && m_wired == wired && m_ssid == ssid && m_signal == signalPercent)
            return;
        m_connected = connected; m_wired = wired; m_ssid = ssid; m_signal = signalPercent;
        emit changed();
    }

signals:
    void changed();

private:
    bool m_connected = false;
    bool m_wired = false;
    QString m_ssid;
    int m_signal = 0;
};
