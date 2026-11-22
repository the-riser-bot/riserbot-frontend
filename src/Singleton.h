#pragma once
#include <QCoreApplication>

class QQmlEngine;
class QJSEngine;

// Process-wide instance shared by QML (as a singleton) and C++ (the backend
// that feeds it). Class needs `explicit Class(QObject *parent)` WITHOUT a default
// argument: Qt prefers a default constructor over create(), which would give
// QML a second instance.
#define RB_SINGLETON(Class)                                                   \
public:                                                                       \
    static Class *instance()                                                  \
    {                                                                         \
        static Class *s = new Class(QCoreApplication::instance());            \
        return s;                                                             \
    }                                                                         \
    static Class *create(QQmlEngine *, QJSEngine *) { return instance(); }
