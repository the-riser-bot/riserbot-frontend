#pragma once
#include <QObject>
#include <QString>
#include <QVariantMap>
#include <QtQml/qqmlregistration.h>
#include "Singleton.h"

// Device configuration mirror of riserbotd's config.json. Keys are dotted
// ("pomodoro.focus"); QML reads Settings.values["pomodoro.focus"] and writes
// Settings.set(key, value). Language lives in LocaleManager.
// agent.token is write-only: setAgentToken() sends it to riserbotd and keeps
// only the agent.tokenSet flag here; it is never stored, logged or read back.
class SettingsViewModel : public QObject
{
    Q_OBJECT
    QML_NAMED_ELEMENT(Settings)
    QML_SINGLETON
    Q_PROPERTY(QVariantMap values READ values NOTIFY changed FINAL)
    Q_PROPERTY(QVariantMap about READ about CONSTANT FINAL)

public:
    explicit SettingsViewModel(QObject *parent);
    Q_PROPERTY(QString backendState READ backendState NOTIFY backendStateChanged FINAL)
    // riserbotd version from hello.ack; empty while not connected
    Q_PROPERTY(QString backendVersion READ backendVersion NOTIFY backendVersionChanged FINAL)
    // Socket traffic counters for the quick panel: messages sent / received (JSON objects only)
    Q_PROPERTY(int ipcSent READ ipcSent NOTIFY ipcStatsChanged FINAL)
    Q_PROPERTY(int ipcReceived READ ipcReceived NOTIFY ipcStatsChanged FINAL)
    // HH:mm:ss of the last received message; empty = never
    Q_PROPERTY(QString ipcLastReceived READ ipcLastReceived NOTIFY ipcStatsChanged FINAL)
    RB_SINGLETON(SettingsViewModel)

    QVariantMap values() const { return m_values; }
    QVariantMap about() const;

    int intValue(const char *key) const { return m_values.value(QString::fromLatin1(key)).toInt(); }
    bool boolValue(const char *key) const { return m_values.value(QString::fromLatin1(key)).toBool(); }

    // "mock" | "online" | "offline"
    QString backendState() const { return m_backendState; }
    void setBackendState(const QString &state);

    QString backendVersion() const { return m_backendVersion; }
    void setBackendVersion(const QString &version);

    int ipcSent() const { return m_ipcSent; }
    int ipcReceived() const { return m_ipcReceived; }
    QString ipcLastReceived() const { return m_ipcLastReceived; }
    // Called by RiserbotClient for every JSON object it writes / reads
    void countIpcSent();
    void countIpcReceived();   // also stamps ipcLastReceived with the current time

    // Backend -> UI (config pushed by riserbotd)
    void apply(const QVariantMap &values);

    Q_INVOKABLE void set(const QString &key, const QVariant &value);
    // Token for the desktop agent: 8-63 printable ASCII, no spaces. False (and nothing sent) when invalid or offline.
    Q_INVOKABLE bool validAgentToken(const QString &token) const;
    Q_INVOKABLE bool setAgentToken(const QString &token);
    Q_INVOKABLE void resetDefaults();
    // Full text of a bundled file, path relative to the QML module root (licences; the About logo)
    Q_INVOKABLE QString licenseText(const QString &file) const;
    // 27.4 -> "27°C" or "81°F" depending on weather.units (bind together with `Settings.values`)
    Q_INVOKABLE QString tempText(double celsius) const;

signals:
    void changed();
    void backendStateChanged();
    void backendVersionChanged();
    void ipcStatsChanged();
    void commandRequested(const QString &type, const QVariantMap &args);

private:
    static QVariantMap defaults();
    QString m_backendState = QStringLiteral("mock");
    QString m_backendVersion;
    int m_ipcSent = 0;
    int m_ipcReceived = 0;
    QString m_ipcLastReceived;
    QVariantMap m_values;
};
