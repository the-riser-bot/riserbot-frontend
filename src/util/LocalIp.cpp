// LocalIp.cpp - see LocalIp.h. Linux/Pi: getifaddrs; Windows (PC mock builds): host name lookup.
#include "LocalIp.h"

#ifdef _WIN32
#  include <winsock2.h>
#  include <ws2tcpip.h>
#else
#  include <arpa/inet.h>
#  include <ifaddrs.h>
#  include <net/if.h>
#endif

namespace rb {

std::string localIp()
{
#ifdef _WIN32
    static WSADATA d;
    static int r = WSAStartup(MAKEWORD(2, 2), &d);
    (void)r;
    char host[256];
    if (gethostname(host, sizeof host) != 0) return {};
    addrinfo hints{}, *res = nullptr;
    hints.ai_family = AF_INET;
    if (getaddrinfo(host, nullptr, &hints, &res) != 0) return {};
    std::string out;
    for (addrinfo *p = res; p && out.empty(); p = p->ai_next) {
        char buf[INET_ADDRSTRLEN];
        auto *sa = reinterpret_cast<sockaddr_in *>(p->ai_addr);
        inet_ntop(AF_INET, &sa->sin_addr, buf, sizeof buf);
        if (std::string(buf).rfind("127.", 0) != 0) out = buf;
    }
    freeaddrinfo(res);
    return out;
#else
    ifaddrs *list = nullptr;
    if (getifaddrs(&list) != 0) return {};
    std::string out;
    for (ifaddrs *a = list; a && out.empty(); a = a->ifa_next) {
        if (!a->ifa_addr || a->ifa_addr->sa_family != AF_INET || (a->ifa_flags & IFF_LOOPBACK) || !(a->ifa_flags & IFF_UP)) continue;
        char buf[INET_ADDRSTRLEN];
        inet_ntop(AF_INET, &reinterpret_cast<sockaddr_in *>(a->ifa_addr)->sin_addr, buf, sizeof buf);
        out = buf;
    }
    freeifaddrs(list);
    return out;
#endif
}

}   // namespace rb
