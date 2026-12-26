#include "kit.h"
#include "dpi.h"
#include <QtWidgets>
#include <windows.h>

static quint64 ticks(FILETIME time) {
    return (quint64(time.dwHighDateTime)<<32) | quint64(time.dwLowDateTime);
}

int main(int argc, char **argv) {
    if (!kitMatches()) return 10;
    configureQtDpi();
    QApplication app(argc,argv);
    QWidget window;
    window.setWindowTitle("System monitor");
    QFormLayout layout(&window);
    auto *cpu = new QProgressBar;
    auto *memory = new QProgressBar;
    auto *pause = new QCheckBox(QObject::tr("&Pause"));
    layout.addRow("CPU",cpu);
    layout.addRow("RAM",memory);
    layout.addRow(pause);
    quint64 idle0=0, total0=0;
    const bool test=app.arguments().contains("--smoke");
    QTimer timer;
    const auto sample=[&] {
        FILETIME idle{},kernel{},user{};
        MEMORYSTATUSEX state{};
        state.dwLength=sizeof state;
        if (!GetSystemTimes(&idle,&kernel,&user) || !GlobalMemoryStatusEx(&state)) {
            cpu->reset(); memory->reset(); total0=0;
            if (test) app.exit(2);
            return;
        }
        memory->setValue(int(state.dwMemoryLoad));
        // Kernel time already includes idle time.
        const quint64 total=ticks(kernel)+ticks(user), current=ticks(idle);
        if (total0 && total>total0 && current>=idle0 && current-idle0<=total-total0) {
            cpu->setValue(int(100*(total-total0-(current-idle0))/(total-total0)));
            if (test) app.exit(cpu->value()>=0 && memory->value()>=0 ? 0 : 1);
        }
        total0=total;
        idle0=current;
    };
    QObject::connect(&timer,&QTimer::timeout,&window,sample);
    QObject::connect(pause,&QCheckBox::toggled,&timer,[&](bool paused) {
        if (paused) timer.stop();
        else { total0=0; sample(); timer.start(); }
    });
    window.resize(380,window.sizeHint().height());
    window.show();
    timer.start(test ? 200 : 1000);
    QTimer::singleShot(0,&window,sample);
    if (test) QTimer::singleShot(4000,&window,[&]{app.exit(3);});
    return app.exec();
}
