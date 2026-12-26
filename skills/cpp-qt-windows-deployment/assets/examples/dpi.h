#pragma once
#include <QtWidgets/QApplication>

// Configure Qt 5 before QApplication. Layouts and fonts use logical coordinates.
inline void configureQtDpi()
{
    QApplication::setAttribute(Qt::AA_EnableHighDpiScaling);
    QApplication::setAttribute(Qt::AA_UseHighDpiPixmaps);
    QGuiApplication::setHighDpiScaleFactorRoundingPolicy(
        Qt::HighDpiScaleFactorRoundingPolicy::PassThrough);
}
