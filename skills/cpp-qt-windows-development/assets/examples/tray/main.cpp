#include "kit.h"
#include "dpi.h"
#include <QtWidgets>

int main(int argc, char **argv) {
    if (!kitMatches()) return 10;
    configureQtDpi();
    QApplication app(argc,argv);
    QWidget window;
    window.setWindowTitle("Tray notebook");
    QVBoxLayout layout(&window);
    auto *note = new QPlainTextEdit;
    note->setPlaceholderText(QObject::tr("Temporary notes for this session"));
    note->setAccessibleName(QObject::tr("Session notes"));
    layout.addWidget(note);
    auto *hide = new QPushButton(QObject::tr("&Hide to tray"));
    auto *quit = new QPushButton(QObject::tr("E&xit"));
    layout.addWidget(hide);
    layout.addWidget(quit);
    QMenu menu;
    QSystemTrayIcon tray(app.style()->standardIcon(QStyle::SP_FileDialogDetailedView));
    auto restore = [&window] { window.showNormal(); window.raise(); window.activateWindow(); };
    auto *show = menu.addAction(QObject::tr("&Show"), &window, restore);
    menu.addAction(QObject::tr("E&xit"), &app, &QCoreApplication::quit);
    tray.setContextMenu(&menu);
    tray.setToolTip(window.windowTitle());
    QObject::connect(&tray, &QSystemTrayIcon::activated, &window, [restore](auto reason) {
        if (reason == QSystemTrayIcon::Trigger) restore();
    });
    QObject::connect(quit,&QPushButton::clicked,&app,&QCoreApplication::quit);
    QObject::connect(hide,&QPushButton::clicked,&window,[&] {
        if (tray.isVisible() && tray.isSystemTrayAvailable()) window.hide();
    });
    const bool available = tray.isSystemTrayAvailable();
    hide->setEnabled(available);
    if (available) tray.show();
    window.show();
    if (app.arguments().contains("--smoke")) QTimer::singleShot(150,&window,[&] {
        note->setPlainText("check");
        hide->click();
        const bool ok = available ? !window.isVisible() : window.isVisible();
        show->trigger();
        app.exit(ok && window.isVisible() && note->toPlainText()=="check" ? 0 : 1);
    });
    return app.exec();
}
