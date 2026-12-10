// 除錯記錄 ViewModel：收下程式裡所有 Qt 訊息（qDebug/qInfo/qWarning/qCritical 與 QML 的 console.log），
// 給「其他 > 除錯記錄」畫面顯示。分類 "ipc" 的訊息（和 riserbotd 往來的 JSON）另外計算行數，可以單獨篩選。
// QML 讀 view、設 filter、呼叫 clear；install() 在 main() 啟動時呼叫一次。
#ifndef RISERBOT_FRONTEND_DEBUGLOG_H_
#define RISERBOT_FRONTEND_DEBUGLOG_H_

#include <QAbstractListModel>
#include <QList>
#include <QSortFilterProxyModel>
#include <QString>
#include <QtQml/qqmlregistration.h>

#include "Singleton.h"

class DebugLog : public QAbstractListModel
{
    Q_OBJECT
    QML_NAMED_ELEMENT(DebugLog)
    QML_SINGLETON
    Q_PROPERTY(int count READ count NOTIFY countChanged FINAL)
    Q_PROPERTY(QAbstractItemModel *view READ view CONSTANT FINAL)
    Q_PROPERTY(Filter filter READ filter WRITE setFilter NOTIFY filterChanged FINAL)

public:
    enum Level { Debug, Info, Warning, Error };
    Q_ENUM(Level)
    enum Filter { All, Ipc, Other };
    Q_ENUM(Filter)
    enum Role { LevelRole = Qt::UserRole + 1, TimeRole, TextRole, KindRole };

    explicit DebugLog(QObject *parent);
    RB_SINGLETON(DebugLog)

    int rowCount(const QModelIndex &parent = {}) const override;
    QVariant data(const QModelIndex &index, int role) const override;
    QHash<int, QByteArray> roleNames() const override;

    int count() const;

    // 畫面用的 model：只含目前 filter 選到的行。
    QAbstractItemModel *view() { return &m_view; }
    Filter filter() const { return m_filter; }
    void setFilter(Filter filter);

    // 裝上 Qt 訊息處理函式；原本的輸出（終端機）照舊。任何執行緒的訊息都會排隊回主執行緒再寫入 model。
    static void install();

    // UI：清空畫面上的記錄。
    Q_INVOKABLE void clear();

    // 新增一行，只能在主執行緒呼叫（訊息處理函式用 QueuedConnection 轉過來）。
    // IPC 與其他訊息各保留 kMaxLines 行，超過就丟掉同一類最舊的。
    void append(Level level, const QString &time, const QString &text, bool ipc);

signals:
    void countChanged();
    void filterChanged();

private:
    struct Line {
        Level level;
        QString time;
        QString text;
        bool ipc;
    };

    static constexpr int kMaxLines = 500;
    QList<Line> m_lines;
    int m_ipcCount = 0;   // m_lines 裡 ipc 的行數
    Filter m_filter = All;
    QSortFilterProxyModel m_view;
};

#endif  // RISERBOT_FRONTEND_DEBUGLOG_H_
