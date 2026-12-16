#pragma once
#include <QObject>
#include <QString>
#include <QVariantList>
#include <QVariantMap>
#include <QtQml/qqmlregistration.h>
#include "Singleton.h"

// condition codes: clear, partly, cloudy, rain, storm, snow, fog
class WeatherViewModel : public QObject
{
    Q_OBJECT
    QML_NAMED_ELEMENT(Weather)
    QML_SINGLETON
    Q_PROPERTY(double tempC READ tempC NOTIFY changed FINAL)
    Q_PROPERTY(double feelsC READ feelsC NOTIFY changed FINAL)
    Q_PROPERTY(int humidity READ humidity NOTIFY changed FINAL)
    Q_PROPERTY(QString condition READ condition NOTIFY changed FINAL)
    Q_PROPERTY(QString description READ description NOTIFY changed FINAL)
    Q_PROPERTY(QVariantList forecast READ forecast NOTIFY changed FINAL)
    Q_PROPERTY(qint64 updatedAtMs READ updatedAtMs NOTIFY changed FINAL)
    Q_PROPERTY(bool stale READ stale NOTIFY changed FINAL)

public:
    explicit WeatherViewModel(QObject *parent) : QObject(parent) {}
    RB_SINGLETON(WeatherViewModel)

    double tempC() const { return m_temp; }
    double feelsC() const { return m_feels; }
    int humidity() const { return m_humidity; }
    QString condition() const { return m_condition; }
    QString description() const { return m_description; }
    QVariantList forecast() const { return m_forecast; }
    qint64 updatedAtMs() const { return m_updatedAt; }
    bool stale() const { return m_stale; }

    // Backend -> UI. `description` is the one display string the backend
    // supplies (from the WMO weather code, already in the active language).
    void setCurrent(double temp, double feels, int humidity,
                    const QString &condition, const QString &description)
    {
        m_temp = temp; m_feels = feels; m_humidity = humidity;
        m_condition = condition; m_description = description;
        emit changed();
    }
    void setForecast(const QVariantList &f) { m_forecast = f; emit changed(); }
    void setUpdated(qint64 ms, bool stale) { m_updatedAt = ms; m_stale = stale; emit changed(); }

    Q_INVOKABLE void refresh() { emit commandRequested(QStringLiteral("weather.refresh"), {}); }

signals:
    void changed();
    void commandRequested(const QString &type, const QVariantMap &args);

private:
    double m_temp = 0, m_feels = 0;
    int m_humidity = 0;
    QString m_condition = QStringLiteral("cloudy"), m_description;
    QVariantList m_forecast;
    qint64 m_updatedAt = 0;
    bool m_stale = false;
};
