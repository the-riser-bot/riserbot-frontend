#include "ModuleListModel.h"

int ModuleListModel::rowCount(const QModelIndex &parent) const
{
    return parent.isValid() ? 0 : int(m_modules.size());   // always SlotCount rows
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
    case PresentRole:  return m.present;
    }
    return {};
}

QHash<int, QByteArray> ModuleListModel::roleNames() const
{
    return {
        {TypeRole, "type"}, {FwVerRole, "fwVer"},
        {StateRole, "state"}, {ProgressRole, "progress"}, {PresentRole, "present"},
    };
}

int ModuleListModel::count() const
{
    int n = 0;
    for (const Module &m : m_modules)
        n += m.present;
    return n;
}

QVariantMap ModuleListModel::get(int row) const
{
    if (row < 0 || row >= m_modules.size())
        return {};
    const Module &m = m_modules.at(row);
    return {{"present", m.present}, {"type", m.type}, {"fwVer", m.fwVer},
            {"state", int(m.state)}, {"progress", m.progress}};
}

void ModuleListModel::attach(int slot, const QString &type, const QString &fwVer)
{
    if (slot < 0 || slot >= m_modules.size())
        return;
    m_modules[slot] = {true, type, fwVer, Ready, 0};
    emit dataChanged(index(slot), index(slot));
    emit countChanged();
}

void ModuleListModel::detach(int slot)
{
    if (slot < 0 || slot >= m_modules.size() || !m_modules[slot].present)
        return;
    m_modules[slot] = {};
    emit dataChanged(index(slot), index(slot));
    emit countChanged();
}

void ModuleListModel::setUpdating(int row, int progress)
{
    if (row < 0 || row >= m_modules.size() || !m_modules[row].present)
        return;
    m_modules[row].state = Updating;
    m_modules[row].progress = progress;
    emit dataChanged(index(row), index(row), {StateRole, ProgressRole});
}

void ModuleListModel::finishUpdate(int row, const QString &newFwVer)
{
    if (row < 0 || row >= m_modules.size() || !m_modules[row].present)
        return;
    m_modules[row].state = Ready;
    m_modules[row].progress = 0;
    m_modules[row].fwVer = newFwVer;
    emit dataChanged(index(row), index(row), {FwVerRole, StateRole, ProgressRole});
}

void ModuleListModel::updateFirmware(int row)
{
    emit commandRequested(QStringLiteral("module.update"), {{QStringLiteral("slot"), row}});
}
