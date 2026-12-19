// IdleWatcher.cpp - see IdleWatcher.h.
#include "IdleWatcher.h"

#include <algorithm>

#ifdef __linux__
#include <dirent.h>
#include <fcntl.h>
#include <unistd.h>
#include <cerrno>
#endif

namespace rb {

IdleWatcher::~IdleWatcher()
{
#ifdef __linux__
    for (int fd : m_fds) ::close(fd);
#endif
}

int IdleWatcher::scan(const std::string &dir)
{
    int added = 0;
#ifdef __linux__
    DIR *d = ::opendir(dir.c_str());
    if (!d) return 0;
    while (const dirent *e = ::readdir(d)) {
        const std::string name = e->d_name;
        if (name.rfind("event", 0) != 0) continue;
        const std::string path = dir + "/" + name;
        if (std::find(m_paths.begin(), m_paths.end(), path) != m_paths.end()) continue;
        const int fd = ::open(path.c_str(), O_RDONLY | O_NONBLOCK | O_CLOEXEC);
        if (fd < 0) continue;
        m_paths.push_back(path);
        m_fds.push_back(fd);
        ++added;
    }
    ::closedir(d);
#else
    (void)dir;
#endif
    return added;
}

void IdleWatcher::addFd(int fd) { m_fds.push_back(fd); }

bool IdleWatcher::poll(std::int64_t nowMs)
{
    bool any = false;
#ifdef __linux__
    char buf[1024];
    for (size_t i = 0; i < m_fds.size();) {
        bool gone = false;
        for (;;) {
            const ssize_t n = ::read(m_fds[i], buf, sizeof buf);
            if (n > 0) { any = true; continue; }
            if (n < 0 && (errno == EAGAIN || errno == EINTR)) break;
            gone = true;   // EOF or a real error: the device was unplugged
            break;
        }
        if (gone) {
            ::close(m_fds[i]);
            m_fds.erase(m_fds.begin() + long(i));
        } else {
            ++i;
        }
    }
#endif
    if (any) m_lastMs = nowMs;
    return any;
}

}   // namespace rb
