#pragma once
#include <QAbstractListModel>
#include <QList>
#include <QVariantMap>
#include <QtQml/qqmlregistration.h>
#include "Singleton.h"

// Two fixed expansion-module slots: row 0 = left module, row 1 = right module.
class ModuleListModel : public QAbstractListModel
{
    Q_OBJECT
    QML_NAMED_ELEMENT(Modules)
    QML_SINGLETON
    Q_PROPERTY(int count READ count NOTIFY countChanged FINAL)

public:
    enum State { Ready, Updating, Error };
    Q_ENUM(State)
    enum Role { TypeRole = Qt::UserRole + 1, FwVerRole, StateRole, ProgressRole, PresentRole };
    static constexpr int SlotCount = 2;

    explicit ModuleListModel(QObject *parent) : QAbstractListModel(parent), m_modules(SlotCount) {}
    RB_SINGLETON(ModuleListModel)

    int rowCount(const QModelIndex &parent = {}) const override;
    QVariant data(const QModelIndex &index, int role) const override;
    QHash<int, QByteArray> roleNames() const override;

    int count() const;   // slots with a module plugged in
    Q_INVOKABLE QVariantMap get(int row) const;

    // Backend -> UI
    void attach(int slot, const QString &type, const QString &fwVer);
    void detach(int slot);
    void setUpdating(int row, int progress);
    void finishUpdate(int row, const QString &newFwVer);

    // UI -> backend
    Q_INVOKABLE void updateFirmware(int row);

signals:
    void countChanged();
    void commandRequested(const QString &type, const QVariantMap &args);

private:
    struct Module {
        bool present = false;
        QString type;
        QString fwVer;
        State state = Ready;
        int progress = 0;
    };
    QList<Module> m_modules;
};
