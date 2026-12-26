#include "kit.h"
#include "dpi.h"
#include "window.h"

int main(int argc, char **argv)
{
    if (!kitMatches())
        return 10;
    configureQtDpi();
    QApplication app(argc, argv);
    Window window;
    window.show();
    return app.exec();
}
