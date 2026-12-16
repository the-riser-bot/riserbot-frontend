#include "SettingsViewModel.h"

#include "riserbot_version.h"

#include <QDate>
#include <QTime>
#include <QFile>
#include <QSettings>
#include <QSysInfo>
#include <QtGlobal>
#include <algorithm>
#include <cmath>

SettingsViewModel::SettingsViewModel(QObject *parent) : QObject(parent), m_values(defaults())
{
    // PC dev build: keep user changes between runs (the Pi gets them from riserbotd).
    QSettings qs;
    for (auto it = m_values.begin(); it != m_values.end(); ++it) {
        if (!qs.contains(it.key()))
            continue;
        QVariant v = qs.value(it.key());
        if (v.convert(it.value().metaType()))
            it.value() = v;
    }
}

QVariantMap SettingsViewModel::defaults()
{
    return {
        {"weather.units", "metric"},          // metric | imperial
        {"weather.interval", 15},             // minutes
        {"weather.city", "Taipei"},
        {"weather.lat", 25.033},
        {"weather.lon", 121.565},

        {"calendar.google", true},
        {"calendar.outlook", false},
        {"calendar.remind", 10},              // minutes before; 0 = off
        {"calendar.sound", true},
        {"calendar.sync", 5},                 // minutes

        {"pomodoro.focus", 25},
        {"pomodoro.short", 5},
        {"pomodoro.long", 15},
        {"pomodoro.rounds", 4},
        {"pomodoro.autoNext", true},
        {"pomodoro.sound", true},

        {"pc.mac", "AA:BB:CC:DD:EE:FF"},
        {"pc.confirmPower", true},
        {"pc.wakeRetries", 3},
        {"pc.wakeTimeout", 90},                     // seconds

        {"appearance.mode", "light"},               // dark | light | auto (auto follows the night hours)
        {"appearance.accent", "blue"},              // red orange yellow green blue indigo violet white black
        {"appearance.clockFont", "system"},         // system | lcd | pixel | aldrich | bungee (Theme.clockFonts)
        
        {"system.brightness", 80},
        {"system.nightDim", true},
        {"system.nightFrom", 22},             // hour of day
        {"system.nightTo", 7},
        {"system.backend", "/run/riserbot/frontend.sock"},
    };
}

QVariantMap SettingsViewModel::about() const
{
    return {
        {"version", QStringLiteral(RISERBOT_VERSION)},
        {"device", "RiserBot"},
        {"host", QSysInfo::machineHostName()},
        {"os", QSysInfo::prettyProductName()},
        {"qt", QString::fromLatin1(qVersion())},
        {"build", QString::fromLatin1(__DATE__)}
    };
}

QString SettingsViewModel::licenseText(const QString &file) const
{
    QFile f(QStringLiteral(":/qt/qml/RiserBot/") + file);
    if (!f.open(QIODevice::ReadOnly | QIODevice::Text))
        return tr("Licence text not found: %1").arg(file);
    return QString::fromUtf8(f.readAll());
}

void SettingsViewModel::apply(const QVariantMap &values)
{
    for (auto it = values.cbegin(); it != values.cend(); ++it)
        m_values.insert(it.key(), it.value());
    emit changed();
}

void SettingsViewModel::setBackendState(const QString &state)
{
    if (m_backendState == state)
        return; // 避免QML重新算

    m_backendState = state; // 切換狀態
    emit backendStateChanged();
}

void SettingsViewModel::setBackendVersion(const QString &version)
{
    if (m_backendVersion == version)
        return;
    m_backendVersion = version;
    emit backendVersionChanged();
}

void SettingsViewModel::countIpcSent()
{
    ++m_ipcSent;
    emit ipcStatsChanged();
}

void SettingsViewModel::countIpcReceived()
{
    ++m_ipcReceived;
    m_ipcLastReceived = QTime::currentTime().toString(QStringLiteral("HH:mm:ss"));
    emit ipcStatsChanged();
}

void SettingsViewModel::set(const QString &key, const QVariant &value)
{
    if (m_values.contains(key) && m_values.value(key) == value)
        return;
    m_values.insert(key, value);
    QSettings().setValue(key, value);
    emit changed();
    emit commandRequested(QStringLiteral("config.set"), {{key, value}});
}

bool SettingsViewModel::validAgentToken(const QString &token) const
{
    return token.size() >= 8 && token.size() <= 63
           && std::all_of(token.cbegin(), token.cend(),
                          [](QChar ch) { return ch >= QLatin1Char('!') && ch <= QLatin1Char('~'); });
}

bool SettingsViewModel::setAgentToken(const QString &token)
{
    if (!validAgentToken(token) || m_backendState == QLatin1String("offline"))
        return false;
    // Not stored in QSettings or m_values: only the backend keeps the token
    emit commandRequested(QStringLiteral("config.set"), {{QStringLiteral("agent.token"), token}});
    m_values.insert(QStringLiteral("agent.tokenSet"), true);
    emit changed();
    return true;
}

void SettingsViewModel::resetDefaults()
{
    const QVariantMap d = defaults();
    // Read-only facts stay as the backend reported them
    for (auto it = d.cbegin(); it != d.cend(); ++it) {
        if (it.key().startsWith(QLatin1String("system.backend")) || it.key() == QLatin1String("pc.mac")
            || it.key().startsWith(QLatin1String("weather.lat")) || it.key().startsWith(QLatin1String("weather.lon"))
            || it.key() == QLatin1String("weather.city"))
            continue;
        m_values.insert(it.key(), it.value());
        QSettings().remove(it.key());
    }
    emit changed();
    emit commandRequested(QStringLiteral("config.reset"), {});
}

QString SettingsViewModel::tempText(double celsius) const
{
    if (m_values.value("weather.units").toString() == QLatin1String("imperial"))
        return QString::number(int(std::lround(celsius * 9.0 / 5.0 + 32.0))) + QStringLiteral("°F");
    return QString::number(int(std::lround(celsius))) + QStringLiteral("°C");
}
