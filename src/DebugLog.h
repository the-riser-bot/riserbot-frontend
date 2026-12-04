// 除錯記錄 ViewModel：收下程式裡所有 Qt 訊息（qDebug/qInfo/qWarning/qCritical 與 QML 的 console.log），
// 給「其他 > 除錯記錄」畫面顯示。QML 讀 model、呼叫 clear；install() 在 main() 啟動時呼叫一次。
#ifndef RISERBOT_FRONTEND_DEBUGLOG_H_
#define RISERBOT_FRONTEND_DEBUGLOG_H_

#include <QAbstractListModel>
#include <QList>
#include <QString>
#include <QtQml/qqmlregistration.h>

#include "Singleton.h"

class DebugLog : public QAbstractListModel
{
    Q_OBJECT
    QML_NAMED_ELEMENT(DebugLog)
    QML_SINGLETON
    Q_PROPERTY(int count READ count NOTIFY countChanged FINAL)

public:
    enum Level { Debug, Info, Warning, Error };
    Q_ENUM(Level)
    enum Role { LevelRole = Qt::UserRole + 1, TimeRole, TextRole };

    explicit DebugLog(QObject *parent);
    RB_SINGLETON(DebugLog)

    int rowCount(const QModelIndex &parent = {}) const override;
    QVariant data(const QModelIndex &index, int role) const override;
    QHash<int, QByteArray> roleNames() const override;

    int count() const;

    // 裝上 Qt 訊息處理函式；原本的輸出（終端機）照舊。任何執行緒的訊息都會排隊回主執行緒再寫入 model。
    static void install();

    // UI：清空畫面上的記錄。
    Q_INVOKABLE void clear();

    // 新增一行，只能在主執行緒呼叫（訊息處理函式用 QueuedConnection 轉過來）。超過 kMaxLines 就丟掉最舊的。
    void append(Level level, const QString &time, const QString &text);

signals:
    void countChanged();

private:
    struct Line {
        Level level;
        QString time;
        QString text;
    };

    static constexpr int kMaxLines = 500;
    QList<Line> m_lines;
};

#endif  // RISERBOT_FRONTEND_DEBUGLOG_H_
