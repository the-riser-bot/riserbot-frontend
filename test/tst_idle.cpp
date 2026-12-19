// tst_idle.cpp - IdleWatcher with pipes standing in for /dev/input/event*.
#include "IdleWatcher.h"

#include <cstdio>
#include <fcntl.h>
#include <unistd.h>

static int failures = 0;
#define CHECK(c) do { if (!(c)) { std::fprintf(stderr, "FAIL %s:%d  %s\n", __FILE__, __LINE__, #c); ++failures; } } while (0)

int main()
{
    int p[2];
    CHECK(::pipe2(p, O_NONBLOCK) == 0);
    rb::IdleWatcher w;
    w.addFd(p[0]);
    w.touch(1000);
    CHECK(w.idleMs(61000) == 60000);
    CHECK(!w.poll(61000));                  // nothing pending: still idle
    CHECK(w.idleMs(61000) == 60000);
    CHECK(::write(p[1], "abcdef", 6) == 6);
    CHECK(w.poll(62000));                   // data = activity
    CHECK(w.idleMs(62500) == 500);
    CHECK(!w.poll(63000));                  // drained
    CHECK(w.idleMs(63000) == 1000);
    CHECK(w.deviceCount() == 1);
    w.touch(70000);                         // an unlock counts as activity too
    CHECK(w.idleMs(70000) == 0);
    ::close(p[1]);                          // the device goes away
    w.poll(71000);
    CHECK(w.deviceCount() == 0);
    CHECK(w.scan("/nonexistent-dir") == 0);
    if (!failures) std::puts("tst_idle: ok");
    return failures ? 1 : 0;
}
