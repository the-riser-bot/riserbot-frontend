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
    case TypeRole:     return m.type;
    case FwVerRole:    return m.fwVer;
    case StateRole:    return int(m.state);
    case ProgressRole: return m.progress;
    }
    return {};
}

QHash<int, QByteArray> ModuleListModel::roleNames() const
{
    return {
        {TypeRole, "type"}, {FwVerRole, "fwVer"},
        {StateRole, "state"}, {ProgressRole, "progress"},
    };
}

void ModuleListModel::attach(const QString &type, const QString &fwVer)
{
    beginInsertRows({}, int(m_modules.size()), int(m_modules.size()));
    m_modules.append({type, fwVer, Ready, 0});
    endInsertRows();
    emit countChanged();
}

void ModuleListModel::detachLast()
{
    if (m_modules.isEmpty())
        return;
    const int row = int(m_modules.size()) - 1;
    beginRemoveRows({}, row, row);
    m_modules.removeLast();
    endRemoveRows();
    emit countChanged();
}

void ModuleListModel::setUpdating(int row, int progress)
{
    if (row < 0 || row >= m_modules.size())
        return;
    m_modules[row].state = Updating;
    m_modules[row].progress = progress;
    emit dataChanged(index(row), index(row), {StateRole, ProgressRole});
}

void ModuleListModel::finishUpdate(int row, const QString &newFwVer)
{
    if (row < 0 || row >= m_modules.size())
        return;
    m_modules[row].state = Ready;
    m_modules[row].progress = 0;
    m_modules[row].fwVer = newFwVer;
    emit dataChanged(index(row), index(row), {FwVerRole, StateRole, ProgressRole});
}

void ModuleListModel::updateFirmware(int row)
{
    emit commandRequested(QStringLiteral("module.update"), {{QStringLiteral("row"), row}});
}
