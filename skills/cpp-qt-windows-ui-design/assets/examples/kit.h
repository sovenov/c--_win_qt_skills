#pragma once
#include <QtCore/qglobal.h>
#include <cstring>
static_assert(QT_VERSION == QT_VERSION_CHECK(5,15,19), "Qt 5.15.19 required");
#ifdef QT_STATIC
#error This example requires shared Qt
#endif
inline bool kitMatches() { return std::strcmp(qVersion(), "5.15.19") == 0; }
