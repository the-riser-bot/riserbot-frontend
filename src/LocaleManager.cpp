#include "LocaleManager.h"
#include <QDate>
#include <QDateTime>
#include <QQmlEngine>
#include <QVariantMap>

LocaleManager::LocaleManager(QObject *parent) : QObject(parent) {}

void LocaleManager::setLocale(const QString &locale)
{
    const QString l = (locale == QLatin1String("en")) ? QStringLiteral("en") : QStringLiteral("zh_TW");
    if (l == m_locale)
        return;

    QCoreApplication::removeTranslator(&m_translator);
    if (l == QLatin1String("zh_TW")) {
        if (m_translator.load(QStringLiteral(":/i18n/riserbot_zh_TW.qm")))
            QCoreApplication::installTranslator(&m_translator);
        else
            qWarning("riserbot_zh_TW.qm not found; UI stays English");
        m_qloc = QLocale(QStringLiteral("zh_TW"));
    } else {
        m_qloc = QLocale(QLocale::English, QLocale::UnitedStates);
    }

    m_locale = l;
    emit localeChanged();
    if (m_engine)
        m_engine->retranslate();
    emit commandRequested(QStringLiteral("config.set"), {{QStringLiteral("locale"), l}});
}

QString LocaleManager::timeText(qint64 ms) const
{
    return m_qloc.toString(QDateTime::fromMSecsSinceEpoch(ms).time(), QStringLiteral("HH:mm"));
}

QString LocaleManager::dateText(qint64 ms) const
{
    return dateTextIso(QDateTime::fromMSecsSinceEpoch(ms).date().toString(Qt::ISODate));
}

QString LocaleManager::weekdayText(qint64 ms) const
{
    return m_qloc.toString(QDateTime::fromMSecsSinceEpoch(ms).date(), QStringLiteral("ddd"));
}

QString LocaleManager::dateTextIso(const QString &iso) const
{
    const QDate d = QDate::fromString(iso, Qt::ISODate);
    return m_locale == QLatin1String("en")
        ? m_qloc.toString(d, QStringLiteral("ddd, MMM d"))
        : m_qloc.toString(d, QStringLiteral("M'月'd'日' ddd"));
}

int LocaleManager::daysFromToday(const QString &iso) const
{
    return int(QDate::currentDate().daysTo(QDate::fromString(iso, Qt::ISODate)));
}
