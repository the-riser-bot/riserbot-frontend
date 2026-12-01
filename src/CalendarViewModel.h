#pragma once
#include <QAbstractListModel>
#include <QList>
#include <QVariantList>
#include <QVariantMap>
#include <QtQml/qqmlregistration.h>
#include "Singleton.h"

class CalendarViewModel : public QAbstractListModel
{
    Q_OBJECT
    QML_NAMED_ELEMENT(Calendar)
    QML_SINGLETON

public:
    struct Event {
        QString title;
        qint64 startMs = 0;
        qint64 endMs = 0;
        QString source;   // "google" | "outlook"
        bool allDay = false;
    };
    enum Role { TitleRole = Qt::UserRole + 1, StartRole, EndRole, SourceRole, AllDayRole, DayKeyRole };

    explicit CalendarViewModel(QObject *parent) : QAbstractListModel(parent) {}
    RB_SINGLETON(CalendarViewModel)

    int rowCount(const QModelIndex &parent = {}) const override;
    QVariant data(const QModelIndex &index, int role) const override;
    QHash<int, QByteArray> roleNames() const override;

    // Backend -> UI (events sorted by start time)
    void setEvents(const QList<Event> &events);

    // First event that has not ended at nowMs: {valid, title, startMs, endMs, source, allDay}
    Q_INVOKABLE QVariantMap nextEvent(qint64 nowMs) const;
    // Up to `max` events that have not ended at nowMs, same keys as nextEvent without `valid`
    Q_INVOKABLE QVariantList upcomingEvents(qint64 nowMs, int max) const;

private:
    QList<Event> m_events;
};
