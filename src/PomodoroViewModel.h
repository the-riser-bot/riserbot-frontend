#pragma once
#include <QObject>
#include <QVariantMap>
#include <QtQml/qqmlregistration.h>
#include "Singleton.h"

class PomodoroViewModel : public QObject
{
    Q_OBJECT
    QML_NAMED_ELEMENT(Pomodoro)
    QML_SINGLETON
    Q_PROPERTY(State state READ state NOTIFY changed FINAL)
    Q_PROPERTY(int remainingSec READ remainingSec NOTIFY changed FINAL)
    Q_PROPERTY(int totalSec READ totalSec NOTIFY changed FINAL)
    Q_PROPERTY(int round READ round NOTIFY changed FINAL)
    Q_PROPERTY(int todayCount READ todayCount NOTIFY changed FINAL)

public:
    enum State { Idle, Focus, Paused, ShortBreak, LongBreak };
    Q_ENUM(State)

    explicit PomodoroViewModel(QObject *parent) : QObject(parent) {}
    RB_SINGLETON(PomodoroViewModel)

    State state() const { return m_state; }
    int remainingSec() const { return m_remaining; }
    int totalSec() const { return m_total; }
    int round() const { return m_round; }
    int todayCount() const { return m_today; }

    // Backend -> UI
    void setSnapshot(State s, int remaining, int total, int round, int today)
    {
        m_state = s; m_remaining = remaining; m_total = total;
        m_round = round; m_today = today;
        emit changed();
    }

    // UI -> backend
    Q_INVOKABLE void start()  { emit commandRequested(QStringLiteral("pomodoro.start"), {}); }
    Q_INVOKABLE void pause()  { emit commandRequested(QStringLiteral("pomodoro.pause"), {}); }
    Q_INVOKABLE void resume() { emit commandRequested(QStringLiteral("pomodoro.resume"), {}); }
    Q_INVOKABLE void stop()   { emit commandRequested(QStringLiteral("pomodoro.stop"), {}); }

signals:
    void changed();
    void commandRequested(const QString &type, const QVariantMap &args);

private:
    State m_state = Idle;
    int m_remaining = 0, m_total = 0, m_round = 1, m_today = 0;
};
