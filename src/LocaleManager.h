#pragma once
#include <QLocale>
#include <QObject>
#include <QString>
#include <QTranslator>
#include <QVariantMap>
#include <QtQml/qqmlregistration.h>
#include "Singleton.h"

class QQmlEngine;

// Language switching (zh_TW / en) and locale-aware date/time formatting.
// Source strings in QML are English; zh_TW comes from riserbot_zh_TW.qm.
class LocaleManager : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON
    Q_PROPERTY(QString locale READ locale WRITE setLocale NOTIFY localeChanged FINAL)

public:
    explicit LocaleManager(QObject *parent);
    RB_SINGLETON(LocaleManager)

    void attach(QQmlEngine *engine) { m_engine = engine; }

    QString locale() const { return m_locale; }
    void setLocale(const QString &locale);

    Q_INVOKABLE QString timeText(qint64 ms) const;        // 14:05
    Q_INVOKABLE QString dateText(qint64 ms) const;        // 11月23日 週一 / Mon, Nov 23
    Q_INVOKABLE QString weekdayText(qint64 ms) const;     // 週一 / Mon
    Q_INVOKABLE QString dateTextIso(const QString &iso) const;
    Q_INVOKABLE int daysFromToday(const QString &iso) const;

signals:
    void localeChanged();
    void commandRequested(const QString &type, const QVariantMap &args);

private:
    QString m_locale;
    QLocale m_qloc{QLocale::English};
    QTranslator m_translator;
    QQmlEngine *m_engine = nullptr;
};
