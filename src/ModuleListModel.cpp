#include "ModuleListModel.h"

int ModuleListModel::rowCount(const QModelIndex &parent) const
{
    return parent.isValid() ? 0 : int(m_modules.size());
}

QVariant ModuleListModel::data(const QModelIndex &index, int role) const
{
    if (!index.isValid() || index.row() >= m_modules.size())
        return {};
    const Module &m = m_modules.at(index.row());
    switch (role) {
    case IdRole:       return m.id;
    case TypeRole:     return m.type;
    case FwVerRole:    return m.fwVer;
    case FwStateRole:  return int(m.state);
    case ProgressRole: return m.progress;
    }
    return {};
}

QHash<int, QByteArray> ModuleListModel::roleNames() const
{
    return {
        {IdRole, "moduleId"}, {TypeRole, "type"}, {FwVerRole, "fwVer"},
        {FwStateRole, "fwState"}, {ProgressRole, "progress"},
    };
}

int ModuleListModel::count() const
{
    return int(m_modules.size());
}

int ModuleListModel::indexOf(const QString &id) const
{
    for (int i = 0; i < m_modules.size(); ++i)
        if (m_modules.at(i).id == id)
            return i;
    return -1;
}

void ModuleListModel::attach(const QString &id, const QString &type, const QString &fwVer)
{
    if (id.isEmpty())
        return;
    const Module m{id, type, fwVer, Ready, 0};
    const int row = indexOf(id);
    if (row >= 0) {   // snapshot resent: replace in place
        m_modules[row] = m;
        emit dataChanged(index(row), index(row));
        return;
    }
    beginInsertRows({}, int(m_modules.size()), int(m_modules.size()));
    m_modules.append(m);
    endInsertRows();
    emit countChanged();
}

void ModuleListModel::detach(const QString &id)
{
    const int row = indexOf(id);
    if (row < 0)
        return;
    beginRemoveRows({}, row, row);
    m_modules.removeAt(row);
    endRemoveRows();
    emit countChanged();
}

void ModuleListModel::setUpdating(const QString &id, int progress)
{
    const int row = indexOf(id);
    if (row < 0)
        return;
    m_modules[row].state = Updating;
    m_modules[row].progress = progress;
    emit dataChanged(index(row), index(row), {FwStateRole, ProgressRole});
}

void ModuleListModel::finishUpdate(const QString &id, const QString &newFwVer)
{
    const int row = indexOf(id);
    if (row < 0)
        return;
    m_modules[row].state = Ready;
    m_modules[row].progress = 0;
    m_modules[row].fwVer = newFwVer;
    emit dataChanged(index(row), index(row), {FwVerRole, FwStateRole, ProgressRole});
}

void ModuleListModel::updateFirmware(const QString &id)
{
    emit commandRequested(QStringLiteral("module.update"), {{QStringLiteral("id"), id}});
}
