#pragma once
#include <QtCore/qglobal.h>
#include <cstring>
static_assert(QT_VERSION == QT_VERSION_CHECK(5,15,19), "Qt 5.15.19 required");
#if defined(QT_STATIC) != defined(APP_STATIC_QT)
#error Linkage differs from the selected Qt 5.15.19 profile
#endif
#if defined(_MSC_VER) && defined(APP_STATIC_QT) && defined(_DLL)
#error Static single-file builds require the MSVC static runtime
#endif
inline bool kitMatches() { return std::strcmp(qVersion(), "5.15.19") == 0; }
