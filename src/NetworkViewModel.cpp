// 網路 ViewModel：記住目前連線、掃描清單，以及「正在做什麼」。
//
//   QML 呼叫 scan / connectTo / forget
//     |
//     v
//   已經在掃描或忙碌？ ──是──> 忽略
//     |否
//     v
//   清掉舊錯誤、設掃描中或忙碌 ──> 發 commandRequested（後端送出指令）
//     |
//     v  後端回 network.result / network.list
//   清掉掃描中或忙碌 ──失敗──> 記錄錯誤；密碼錯誤再發 authFailed
//
//   後端斷線或重連 ──> resetPending：畫面不會永遠停在「掃描中／連線中」
//
//   setStatus 或每 5 秒 ──> refreshIp：已連線才讀本機網卡，挑出目前在用的 IPv4
//
#include "NetworkViewModel.h"

#include <QNetworkInterface>
#include <algorithm>

namespace {
constexpr int kIpRefreshMs = 5000;

// 開著、有 IPv4 的實體網卡
QList<NetworkViewModel::Link> localLinks()
{
    QList<NetworkViewModel::Link> links;
    const auto all = QNetworkInterface::allInterfaces();
    for (const QNetworkInterface &nic : all) {
        const auto flags = nic.flags();
        if (!(flags & QNetworkInterface::IsUp) || !(flags & QNetworkInterface::IsRunning)
            || (flags & QNetworkInterface::IsLoopBack))
            continue;
        const QString name = nic.name();
        if (nic.type() == QNetworkInterface::Virtual || name.startsWith(QLatin1String("docker"))
            || name.startsWith(QLatin1String("br-")) || name.startsWith(QLatin1String("veth")))
            continue;
        const auto entries = nic.addressEntries();
        for (const QNetworkAddressEntry &e : entries) {
            const QHostAddress a = e.ip();
            if (a.protocol() == QAbstractSocket::IPv4Protocol && !a.isLinkLocal()) {
                links.append({nic.type() == QNetworkInterface::Wifi, a.toString()});
                break;
            }
        }
    }
    return links;
}
}  // namespace

NetworkViewModel::NetworkViewModel(QObject *parent) : QObject(parent)
{
    m_ipTimer.setInterval(kIpRefreshMs);
    connect(&m_ipTimer, &QTimer::timeout, this, &NetworkViewModel::refreshIp);
    m_ipTimer.start();
}

QString NetworkViewModel::ip() const { return m_ip; }

QString NetworkViewModel::pickAddress(const QList<Link> &links, bool wired)
{
    for (const Link &l : links)
        if (l.wifi != wired)
            return l.ip;
    return links.isEmpty() ? QString() : links.first().ip;
}

void NetworkViewModel::refreshIp()
{
    const QString ip = m_connected ? pickAddress(localLinks(), m_wired) : QString();
    if (ip == m_ip)
        return;
    m_ip = ip;
    emit changed();
}

bool NetworkViewModel::connected() const { return m_connected; }
bool NetworkViewModel::wired() const { return m_wired; }
QString NetworkViewModel::ssid() const { return m_ssid; }
int NetworkViewModel::signal() const { return m_signal; }
int NetworkViewModel::level() const { return !m_connected ? 0 : m_signal >= 67 ? 3 : m_signal >= 34 ? 2 : 1; }
QVariantList NetworkViewModel::networks() const { return m_networks; }
bool NetworkViewModel::scanning() const { return m_scanning; }
bool NetworkViewModel::busy() const { return m_busy; }
QString NetworkViewModel::busySsid() const { return m_busySsid; }
QString NetworkViewModel::errorSsid() const { return m_errorSsid; }
QString NetworkViewModel::errorCode() const { return m_errorCode; }

void NetworkViewModel::setStatus(bool connected, bool wired, const QString &ssid, int signalPercent)
{
    if (m_connected == connected && m_wired == wired && m_ssid == ssid && m_signal == signalPercent)
        return;
    m_connected = connected; m_wired = wired; m_ssid = ssid; m_signal = signalPercent;
    refreshIp();
    emit changed();
}

void NetworkViewModel::setList(bool scanning, const QVariantList &networks)
{
    m_scanning = scanning;
    if (!scanning)
        m_networks = networks;
    emit changed();
}

void NetworkViewModel::setResult(const QString &op, const QString &ssid, bool ok, const QString &code)
{
    if (op == QLatin1String("scan")) {
        m_scanning = false;
    } else {
        m_busy = false;
        m_busySsid.clear();
    }
    m_errorSsid = ok ? QString() : ssid;
    m_errorCode = ok ? QString() : code;
    emit changed();
    if (op == QLatin1String("connect") && !ok && code == QLatin1String("auth_failed"))
        emit authFailed(ssid);
}

void NetworkViewModel::resetPending()
{
    m_scanning = false;
    m_busy = false;
    m_busySsid.clear();
    m_errorSsid.clear();
    m_errorCode.clear();
    emit changed();
}

bool NetworkViewModel::begin()
{
    if (m_scanning || m_busy)
        return false;
    m_errorSsid.clear();
    m_errorCode.clear();
    return true;
}

void NetworkViewModel::scan()
{
    if (!begin())
        return;
    m_scanning = true;
    emit changed();
    emit commandRequested(QStringLiteral("network.scan"), {});
}

void NetworkViewModel::connectTo(const QString &ssid, const QString &password)
{
    if (!begin())
        return;
    m_busy = true;
    m_busySsid = ssid;
    emit changed();
    QVariantMap args{{QStringLiteral("ssid"), ssid}};
    if (!password.isEmpty())
        args.insert(QStringLiteral("password"), password);
    emit commandRequested(QStringLiteral("network.connect"), args);
}

void NetworkViewModel::forget(const QString &ssid)
{
    if (!begin())
        return;
    m_busy = true;
    m_busySsid = ssid;
    emit changed();
    emit commandRequested(QStringLiteral("network.forget"), {{QStringLiteral("ssid"), ssid}});
}

bool NetworkViewModel::validPassword(const QString &password) const
{
    const auto isHex = [](QChar c) {
        const char l = c.toLower().toLatin1();
        return (l >= '0' && l <= '9') || (l >= 'a' && l <= 'f');
    };
    if (password.size() == 64)
        return std::all_of(password.cbegin(), password.cend(), isHex);
    return password.size() >= 8 && password.size() <= 63
        && std::all_of(password.cbegin(), password.cend(),
                       [](QChar c) { return c.unicode() >= 0x20 && c.unicode() <= 0x7E; });
}
