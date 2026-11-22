#pragma once
#include <QObject>
#include <QVariantList>
#include <QVariantMap>
#include <QtQml/qqmlregistration.h>
#include "Singleton.h"

// One-tap app launcher for the PC. The catalog (id, name, icon) is owned by the
// desktop agent, which keeps the real executable path/URI locally and publishes
// only the display data. The UI therefore sends just an id: a compromised Pi
// cannot make the PC run an arbitrary command.
class LauncherViewModel : public QObject
{
    Q_OBJECT
    QML_NAMED_ELEMENT(Launcher)
    QML_SINGLETON
    // [{ id, name, icon }]  icon = name of a monochrome SVG in icons/ (e.g. "globe")
    Q_PROPERTY(QVariantList apps READ apps NOTIFY changed FINAL)
    Q_PROPERTY(int count READ count NOTIFY changed FINAL)

public:
    explicit LauncherViewModel(QObject *parent) : QObject(parent) {}
    RB_SINGLETON(LauncherViewModel)

    QVariantList apps() const { return m_apps; }
    int count() const { return m_apps.size(); }

    // Backend -> UI
    void setApps(const QVariantList &apps) { m_apps = apps; emit changed(); }

    // UI -> backend
    Q_INVOKABLE void launch(const QString &id)
    { emit commandRequested(QStringLiteral("app.launch"), {{QStringLiteral("id"), id}}); }

signals:
    void changed();
    void commandRequested(const QString &type, const QVariantMap &args);

private:
    QVariantList m_apps;
};
