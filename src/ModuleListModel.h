#pragma once
#include <QAbstractListModel>
#include <QList>
#include <QString>
#include <QVariantMap>
#include <QtQml/qqmlregistration.h>
#include "Singleton.h"

// Expansion modules that are plugged in, one row each, in the order they attached.
// A module is named by a string id (see module.schema.json), not by a position.
class ModuleListModel : public QAbstractListModel
{
    Q_OBJECT
    QML_NAMED_ELEMENT(Modules)
    QML_SINGLETON
    Q_PROPERTY(int count READ count NOTIFY countChanged FINAL)

public:
    enum State { Ready, Updating, Error };
    Q_ENUM(State)
    enum Role { IdRole = Qt::UserRole + 1, TypeRole, FwVerRole, FwStateRole, ProgressRole };

    explicit ModuleListModel(QObject *parent) : QAbstractListModel(parent) {}
    RB_SINGLETON(ModuleListModel)

    int rowCount(const QModelIndex &parent = {}) const override;
    QVariant data(const QModelIndex &index, int role) const override;
    QHash<int, QByteArray> roleNames() const override;

    int count() const;

    // Backend -> UI
    void attach(const QString &id, const QString &type, const QString &fwVer);
    void detach(const QString &id);
    void setUpdating(const QString &id, int progress);
    void finishUpdate(const QString &id, const QString &newFwVer);

    // UI -> backend
    Q_INVOKABLE void updateFirmware(const QString &id);

signals:
    void countChanged();
    void commandRequested(const QString &type, const QVariantMap &args);

private:
    struct Module {
        QString id;
        QString type;
        QString fwVer;
        State state = Ready;
        int progress = 0;
    };
    int indexOf(const QString &id) const;

    QList<Module> m_modules;
};
