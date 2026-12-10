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
    RB_SINGLETON(SettingsViewModel)

    QVariantMap values() const { return m_values; }
    QVariantMap about() const;

    int intValue(const char *key) const { return m_values.value(QString::fromLatin1(key)).toInt(); }
    bool boolValue(const char *key) const { return m_values.value(QString::fromLatin1(key)).toBool(); }

    // "mock" | "online" | "offline"
    QString backendState() const { return m_backendState; }
    void setBackendState(const QString &state);  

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
    void commandRequested(const QString &type, const QVariantMap &args);

private:
    static QVariantMap defaults();
    QString m_backendState = QStringLiteral("mock");
    QVariantMap m_values;
};
