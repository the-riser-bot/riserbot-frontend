#include "CalendarViewModel.h"
#include <QDateTime>

int CalendarViewModel::rowCount(const QModelIndex &parent) const
{
    return parent.isValid() ? 0 : int(m_events.size());
}

QVariant CalendarViewModel::data(const QModelIndex &index, int role) const
{
    if (!index.isValid() || index.row() >= m_events.size())
        return {};
    const Event &e = m_events.at(index.row());
    switch (role) {
    case TitleRole:  return e.title;
    case StartRole:  return e.startMs;
    case EndRole:    return e.endMs;
    case SourceRole: return e.source;
    case AllDayRole: return e.allDay;
    case DayKeyRole:
        return QDateTime::fromMSecsSinceEpoch(e.startMs).date().toString(Qt::ISODate);
    }
    return {};
}

QHash<int, QByteArray> CalendarViewModel::roleNames() const
{
    return {
        {TitleRole, "title"},   {StartRole, "startMs"}, {EndRole, "endMs"},
        {SourceRole, "source"}, {AllDayRole, "allDay"}, {DayKeyRole, "dayKey"},
    };
}

void CalendarViewModel::setEvents(const QList<Event> &events)
{
    beginResetModel();
    m_events = events;
    endResetModel();
}

QVariantMap CalendarViewModel::nextEvent(qint64 nowMs) const
{
    for (const Event &e : m_events) {
        if (e.endMs > nowMs) {
            return {{"valid", true},       {"title", e.title},   {"startMs", e.startMs},
                    {"endMs", e.endMs},    {"source", e.source}, {"allDay", e.allDay}};
        }
    }
    return {{"valid", false}};
}

QVariantList CalendarViewModel::upcomingEvents(qint64 nowMs, int max) const
{
    QVariantList out;
    for (const Event &e : m_events) {
        if (out.size() >= max)
            break;
        if (e.endMs > nowMs) {
            out.append(QVariantMap{{"title", e.title},   {"startMs", e.startMs}, {"endMs", e.endMs},
                                   {"source", e.source}, {"allDay", e.allDay}});
        }
    }
    return out;
}
