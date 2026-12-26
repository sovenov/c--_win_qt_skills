#include "kit.h"
#include "dpi.h"
#include "src/window.h"
#include <QtCore/QDebug>
#include <QtGui/QWindow>

int main(int argc, char **argv)
{
    if (!kitMatches())
        return 10;
    configureQtDpi();
    QApplication app(argc, argv);
    Window window;
    auto *heading = window.findChild<QLabel *>();
    if (!heading)
        return 1;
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
