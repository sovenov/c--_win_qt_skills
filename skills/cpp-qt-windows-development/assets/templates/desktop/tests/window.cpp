#include "kit.h"
#include "dpi.h"
#include "src/window.h"
#include <QtCore/QDebug>
#include <QtCore/QTranslator>
#include <QtGui/QWindow>

int main(int argc, char **argv)
{
    if (!kitMatches())
        return 10;
    configureQtDpi();
    QApplication app(argc, argv);
    QTranslator translator;
    const bool translated = argc == 3 && QByteArray(argv[1]) == "--translation";
    if (translated && (!translator.load(app.arguments().at(2)) || !app.installTranslator(&translator)))
        return 11;
    Window window;
    if (QByteArray(window.metaObject()->className()) != "Window")
        return 12;
    auto *heading = window.findChild<QLabel *>();
    if (!heading)
        return 1;
    if (translated && (window.windowTitle() != QStringLiteral("Test title")
                       || heading->text() != QStringLiteral("Test heading")))
        return 13;
    heading->setText(QStringLiteral("Choose a destination folder / Выберите папку назначения"));
    window.resize(340, 240);
    window.show();
    app.processEvents();
    const qreal scale = window.windowHandle()->devicePixelRatio();
    qInfo() << "DPR" << scale << "logical size" << window.size();
    if (argc == 2 && !qFuzzyCompare(scale, QByteArray(argv[1]).toInt() / 96.0))
        return 2;
    if (!heading->isVisible() || heading->height() < heading->heightForWidth(heading->width()))
        return 3;
    const QPixmap pixels = window.grab();
    if (pixels.isNull() || !qFuzzyCompare(pixels.devicePixelRatioF(), scale))
        return 4;
    return window.close() ? 0 : 5;
}
