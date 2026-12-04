// 除錯記錄：用 qInstallMessageHandler 攔截所有 Qt 訊息，存成最多 500 行的 model。
//
//   任何執行緒呼叫 qDebug / console.log ...
//     |
//     v
//   messageHandler：先交給原本的處理函式（終端機照舊有輸出）
//     |
//     v
//   組成「時間 + 等級 + 文字」，排隊（QueuedConnection）回主執行緒
//     |
//     v
//   append：model 新增一行；超過 500 行丟掉最舊的 ──> 除錯記錄畫面更新
//
#include "DebugLog.h"

#include <QCoreApplication>
#include <QDateTime>
#include <QMetaObject>

namespace {

QtMessageHandler g_previous = nullptr;

DebugLog::Level levelOf(QtMsgType type)
{
    switch (type) {
    case QtDebugMsg:    return DebugLog::Debug;
    case QtInfoMsg:     return DebugLog::Info;
    case QtWarningMsg:  return DebugLog::Warning;
    default:            return DebugLog::Error;   // critical 與 fatal
    }
}

void messageHandler(QtMsgType type, const QMessageLogContext &context, const QString &message)
{
    if (g_previous)
        g_previous(type, context, message);

    // 非預設分類（例如 qt.qml.binding）把分類名放前面，才知道訊息從哪來
    QString text = message;
    if (context.category && qstrcmp(context.category, "default") != 0)
        text.prepend(QLatin1Char('[') + QLatin1String(context.category) + QStringLiteral("] "));

    const QString time = QDateTime::currentDateTime().toString(QStringLiteral("HH:mm:ss.zzz"));
    auto *log = DebugLog::instance();
    QMetaObject::invokeMethod(log, [log, level = levelOf(type), time, text] { log->append(level, time, text); },
                              Qt::QueuedConnection);
}

}  // namespace

DebugLog::DebugLog(QObject *parent) : QAbstractListModel(parent) {}

int DebugLog::rowCount(const QModelIndex &parent) const
{
    return parent.isValid() ? 0 : int(m_lines.size());
}

QVariant DebugLog::data(const QModelIndex &index, int role) const
{
    if (!index.isValid() || index.row() >= m_lines.size())
        return {};
    const Line &line = m_lines.at(index.row());
    switch (role) {
    case LevelRole: return int(line.level);
    case TimeRole:  return line.time;
    case TextRole:  return line.text;
    default:        return {};
    }
}

QHash<int, QByteArray> DebugLog::roleNames() const
{
    return {{LevelRole, "level"}, {TimeRole, "time"}, {TextRole, "text"}};
}

int DebugLog::count() const { return int(m_lines.size()); }

void DebugLog::install()
{
    DebugLog::instance();   // 先在主執行緒建好，handler 在別的執行緒才不會同時建出兩個
    g_previous = qInstallMessageHandler(messageHandler);
}

void DebugLog::clear()
{
    if (m_lines.isEmpty())
        return;
    beginResetModel();
    m_lines.clear();
    endResetModel();
    emit countChanged();
}

void DebugLog::append(Level level, const QString &time, const QString &text)
{
    if (m_lines.size() >= kMaxLines) {
        beginRemoveRows({}, 0, 0);
        m_lines.removeFirst();
        endRemoveRows();
    }
    beginInsertRows({}, int(m_lines.size()), int(m_lines.size()));
    m_lines.append({level, time, text});
    endInsertRows();
    emit countChanged();
}
