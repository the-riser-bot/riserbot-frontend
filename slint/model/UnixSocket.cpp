// UnixSocket.cpp - see UnixSocket.h.
#include "UnixSocket.h"

#include <cstdio>
#include <cstring>

#ifdef _WIN32
#  include <winsock2.h>
#  include <afunix.h>
#  include <ws2tcpip.h>
using sock_t = SOCKET;
static const sock_t kBad = INVALID_SOCKET;
static void closeSock(sock_t s) { ::closesocket(s); }
static void initNet() { static WSADATA d; static int r = WSAStartup(MAKEWORD(2, 2), &d); (void)r; }
#else
#  include <sys/select.h>
#  include <sys/socket.h>
#  include <sys/un.h>
#  include <unistd.h>
using sock_t = int;
static const sock_t kBad = -1;
static void closeSock(sock_t s) { ::close(s); }
static void initNet() {}
#endif

namespace {

sock_t make()
{
    initNet();
    return ::socket(AF_UNIX, SOCK_STREAM, 0);
}

bool fill(sockaddr_un &a, const std::string &path)
{
    std::memset(&a, 0, sizeof a);
    a.sun_family = AF_UNIX;
    if (path.size() >= sizeof a.sun_path) return false;
    std::memcpy(a.sun_path, path.c_str(), path.size() + 1);
    return true;
}

// 1 readable (or writable), 0 timeout, -1 error
int waitFd(sock_t s, bool forWrite, int timeoutMs)
{
    fd_set set;
    FD_ZERO(&set);
    FD_SET(s, &set);
    timeval tv{timeoutMs / 1000, (timeoutMs % 1000) * 1000};
    const int r = ::select(int(s) + 1, forWrite ? nullptr : &set, forWrite ? &set : nullptr, nullptr, &tv);
    return r < 0 ? -1 : r > 0 ? 1 : 0;
}

}   // namespace

UnixSocket &UnixSocket::operator=(UnixSocket &&o) noexcept
{
    if (this != &o) { close(); m_fd = o.m_fd; o.m_fd = -1; }
    return *this;
}

void UnixSocket::close()
{
    if (m_fd != -1) { closeSock(sock_t(m_fd)); m_fd = -1; }
}

bool UnixSocket::connectTo(const std::string &path)
{
    close();
    sockaddr_un a;
    if (!fill(a, path)) return false;
    sock_t s = make();
    if (s == kBad) return false;
    if (::connect(s, reinterpret_cast<sockaddr *>(&a), sizeof a) != 0) { closeSock(s); return false; }
    m_fd = static_cast<long long>(s);
    return true;
}

bool UnixSocket::listenOn(const std::string &path)
{
    close();
    sockaddr_un a;
    if (!fill(a, path)) return false;
    std::remove(path.c_str());
    sock_t s = make();
    if (s == kBad) return false;
    if (::bind(s, reinterpret_cast<sockaddr *>(&a), sizeof a) != 0 || ::listen(s, 4) != 0) { closeSock(s); return false; }
    m_fd = static_cast<long long>(s);
    return true;
}

UnixSocket UnixSocket::accept(int timeoutMs)
{
    UnixSocket out;
    if (m_fd == -1 || waitFd(sock_t(m_fd), false, timeoutMs) != 1) return out;
    sock_t c = ::accept(sock_t(m_fd), nullptr, nullptr);
    if (c != kBad) out.m_fd = static_cast<long long>(c);
    return out;
}

int UnixSocket::recvSome(char *buf, int len, int timeoutMs)
{
    if (m_fd == -1) return -1;
    const int w = waitFd(sock_t(m_fd), false, timeoutMs);
    if (w <= 0) return w;
    const int n = int(::recv(sock_t(m_fd), buf, len, 0));
    return n > 0 ? n : -1;   // 0 = orderly shutdown
}

bool UnixSocket::sendAll(const char *data, size_t len, int timeoutMs)
{
    size_t sent = 0;
    while (sent < len) {
        if (m_fd == -1 || waitFd(sock_t(m_fd), true, timeoutMs) != 1) return false;
        const int n = int(::send(sock_t(m_fd), data + sent, int(len - sent), 0));
        if (n <= 0) return false;
        sent += size_t(n);
    }
    return true;
}
