#pragma once
#include <QAbstractListModel>
#include <QList>
#include <QVariantMap>
#include <QtQml/qqmlregistration.h>
#include "Singleton.h"

class ModuleListModel : public QAbstractListModel
{
    Q_OBJECT
    QML_NAMED_ELEMENT(Modules)
    QML_SINGLETON
    Q_PROPERTY(int count READ rowCount NOTIFY countChanged FINAL)

public:
    enum State { Ready, Updating, Error };
    Q_ENUM(State)
    enum Role { TypeRole = Qt::UserRole + 1, FwVerRole, StateRole, ProgressRole };

    explicit ModuleListModel(QObject *parent) : QAbstractListModel(parent) {}
    RB_SINGLETON(ModuleListModel)

    int rowCount(const QModelIndex &parent = {}) const override;
    QVariant data(const QModelIndex &index, int role) const override;
    QHash<int, QByteArray> roleNames() const override;

    // Backend -> UI
    void attach(const QString &type, const QString &fwVer);
    void detachLast();
    void setUpdating(int row, int progress);
    void finishUpdate(int row, const QString &newFwVer);

    // UI -> backend
    Q_INVOKABLE void updateFirmware(int row);

signals:
    void countChanged();
    void commandRequested(const QString &type, const QVariantMap &args);

private:
    struct Module {
        QString type;
        QString fwVer;
        State state = Ready;
        int progress = 0;
    };
    QList<Module> m_modules;
};
