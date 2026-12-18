// LocalIp.h - the first non-loopback IPv4 address of this machine (what the Qt UI reads from the NIC).
#pragma once
#include <string>

namespace rb {
std::string localIp();   // "" when there is none
}
