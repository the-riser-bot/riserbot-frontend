// UnixSocket.h - stream socket on a Unix domain path (Linux /run/riserbot/frontend.sock; Windows 10+ AF_UNIX).
//
//   client: connectTo(path) -> recvSome()/sendAll() -> close()
//   server (tests, fake daemon): listenOn(path) -> accept() -> same calls on the accepted socket
//
// Blocking calls take a timeout so a worker thread can notice a stop request.
#pragma once
#include <cstddef>
#include <string>

class UnixSocket {
public:
    UnixSocket() = default;
    UnixSocket(const UnixSocket &) = delete;
    UnixSocket &operator=(const UnixSocket &) = delete;
    UnixSocket(UnixSocket &&o) noexcept : m_fd(o.m_fd) { o.m_fd = -1; }
    UnixSocket &operator=(UnixSocket &&o) noexcept;
    ~UnixSocket() { close(); }

    bool valid() const { return m_fd != -1; }
    bool connectTo(const std::string &path);
    bool listenOn(const std::string &path);          // removes a stale socket file first
    UnixSocket accept(int timeoutMs);                // invalid socket on timeout
    // >0 bytes read, 0 timeout, -1 closed by the peer or error
    int recvSome(char *buf, int len, int timeoutMs);
    bool sendAll(const char *data, size_t len, int timeoutMs = 1000);
    void close();

private:
    // SOCKET is unsigned on Windows; -1 stands for "none" in both
    long long m_fd = -1;
};
