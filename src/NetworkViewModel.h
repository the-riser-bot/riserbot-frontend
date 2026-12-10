// RiserBot 本機的網路狀態與 Wi-Fi 清單（plan.md F9）。
// QML 讀屬性、呼叫 scan / connectTo / forget；後端（RiserbotClient 或 MockBackend）用 set* 寫回結果。
#ifndef RISERBOT_FRONTEND_NETWORKVIEWMODEL_H_
#define RISERBOT_FRONTEND_NETWORKVIEWMODEL_H_

#include <QList>
#include <QObject>
#include <QString>
#include <QTimer>
#include <QVariantList>
#include <QVariantMap>
#include <QtQml/qqmlregistration.h>

#include "Singleton.h"

class NetworkViewModel : public QObject
{
    Q_OBJECT
    QML_NAMED_ELEMENT(Network)
    QML_SINGLETON
    Q_PROPERTY(bool connected READ connected NOTIFY changed FINAL)
    Q_PROPERTY(bool wired READ wired NOTIFY changed FINAL)     // Ethernet (LAN) is the active link
    Q_PROPERTY(QString ssid READ ssid NOTIFY changed FINAL)
    Q_PROPERTY(int signal READ signal NOTIFY changed FINAL)   // 0-100 %
    Q_PROPERTY(int level READ level NOTIFY changed FINAL)     // 0 = off, 1-3 bars
    Q_PROPERTY(QString ip READ ip NOTIFY changed FINAL)       // 本機 IPv4；沒連線時是空字串
    // 掃描清單；每列的鍵同 ipc.schema.json 的 network.list（ssid、signal、security、saved、active）
    Q_PROPERTY(QVariantList networks READ networks NOTIFY changed FINAL)
    Q_PROPERTY(bool scanning READ scanning NOTIFY changed FINAL)
    Q_PROPERTY(bool busy READ busy NOTIFY changed FINAL)           // 連線或忘記進行中
    Q_PROPERTY(QString busySsid READ busySsid NOTIFY changed FINAL)
    Q_PROPERTY(QString errorSsid READ errorSsid NOTIFY changed FINAL)  // 掃描失敗時是空字串
    Q_PROPERTY(QString errorCode READ errorCode NOTIFY changed FINAL)  // 空字串 = 沒有錯誤

public:
    explicit NetworkViewModel(QObject *parent);
    RB_SINGLETON(NetworkViewModel)

    bool connected() const;
    bool wired() const;
    QString ssid() const;
    int signal() const;
    int level() const;
    QString ip() const;

    // 一張可用網卡的 IPv4 位址。
    struct Link {
        bool wifi;
        QString ip;
    };
    // 挑出目前在用的那種網卡（wired = 走網路線）；沒有同類的就用第一個。
    static QString pickAddress(const QList<Link> &links, bool wired);
    QVariantList networks() const;
    bool scanning() const;
    bool busy() const;
    QString busySsid() const;
    QString errorSsid() const;
    QString errorCode() const;

    // Backend -> UI
    void setStatus(bool connected, bool wired, const QString &ssid, int signalPercent);
    // scanning 為 true 時只設旗標、保留舊清單。
    void setList(bool scanning, const QVariantList &networks);
    // 一個操作結束；連線回 auth_failed 時另外發 authFailed。
    void setResult(const QString &op, const QString &ssid, bool ok, const QString &code);
    // 後端斷線或重新連上：丟掉等待中的狀態與錯誤。
    void resetPending();

    // UI -> backend；掃描、連線或忘記進行中時三個指令都忽略。
    Q_INVOKABLE void scan();
    // password 留空代表開放網路或沿用已儲存的密碼。
    Q_INVOKABLE void connectTo(const QString &ssid, const QString &password = {});
    Q_INVOKABLE void forget(const QString &ssid);
    // 8-63 個可列印 ASCII，或 64 個十六進位字元（與 riserbotd 同一套規則）。
    Q_INVOKABLE bool validPassword(const QString &password) const;

signals:
    void changed();
    void commandRequested(const QString &type, const QVariantMap &args);
    void authFailed(const QString &ssid);

private:
    // 開始一個指令：忙碌中回傳 false，否則清掉上一次的錯誤。
    bool begin();
    // 重新讀本機網卡的位址（後端的 network.status 不帶 IP，而 UI 和網卡在同一台機器上）。
    void refreshIp();

    bool m_connected = false;
    bool m_wired = false;
    QString m_ssid;
    int m_signal = 0;
    QString m_ip;
    QTimer m_ipTimer;   // DHCP 可能比狀態通知晚拿到位址
    QVariantList m_networks;
    bool m_scanning = false;
    bool m_busy = false;
    QString m_busySsid;
    QString m_errorSsid;
    QString m_errorCode;
};

#endif  // RISERBOT_FRONTEND_NETWORKVIEWMODEL_H_
