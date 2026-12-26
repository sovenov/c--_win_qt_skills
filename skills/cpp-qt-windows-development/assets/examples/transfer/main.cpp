#include "kit.h"
#include "dpi.h"
#include <QtWidgets>
#include <QtConcurrent/QtConcurrentRun>
#include <atomic>
#include <memory>

struct Progress {
    std::atomic_bool stop{false};
    std::atomic_int percent{0};
};
enum class Result { Complete, Cancelled, Failed };

// A temporary file in the destination directory allows a no-overwrite rename.
Result copyFiles(const QStringList &inputs, const QString &folder, Progress &progress) {
    int index=0;
    for (const auto &path : inputs) {
        if (progress.stop) return Result::Cancelled;
        QFile in(path);
        QTemporaryFile out(QDir(folder).filePath(".transfer-XXXXXX"));
        const QString dest=QDir(folder).filePath(QFileInfo(path).fileName());
        if (!in.open(QIODevice::ReadOnly) || QFile::exists(dest) || !out.open()) return Result::Failed;
        const auto size=in.size();
        while (!in.atEnd()) {
            if (progress.stop) return Result::Cancelled;
            const auto block=in.read(256*1024);
            if (block.isEmpty() || out.write(block)!=block.size()) return Result::Failed;
            const auto fraction=double(in.pos()) / qMax<qint64>(1,size);
            progress.percent=qBound(0,int(100*(index+fraction)/inputs.size()),99);
        }
        if (in.error()!=QFile::NoError || in.pos()!=size || !out.flush()) return Result::Failed;
        out.close();
        if (progress.stop) return Result::Cancelled;
        if (!out.rename(dest)) return Result::Failed;
        out.setAutoRemove(false);
        ++index;
    }
    progress.percent=100;
    return Result::Complete;
}

int main(int argc,char **argv) {
    if (!kitMatches()) return 10;
    configureQtDpi();
    QApplication app(argc,argv);
    QWidget w;
    w.setWindowTitle("Transfer queue");
    QVBoxLayout layout(&w);
    auto *list=new QListWidget;
    auto *bar=new QProgressBar;
    auto *status=new QLabel(QObject::tr("Existing files are never overwritten."));
    auto *start=new QPushButton(QObject::tr("&Copy files…"));
    auto *cancel=new QPushButton(QObject::tr("&Cancel"));
    cancel->setEnabled(false);
    layout.addWidget(list); layout.addWidget(bar); layout.addWidget(status);
    layout.addWidget(start); layout.addWidget(cancel);
    QFutureWatcher<Result> watcher;
    QTimer timer;
    auto progress=std::make_shared<Progress>();
    const bool test=app.arguments().contains("--smoke");
    QTemporaryDir fixture;
    const QString source=fixture.filePath("input.bin"), folder=fixture.filePath("out");
    const QByteArray sample(777777,'Q');
    QObject::connect(cancel,&QPushButton::clicked,&w,[&]{progress->stop=true;});
    QObject::connect(&timer,&QTimer::timeout,bar,[&]{bar->setValue(progress->percent.load());});
    QObject::connect(&watcher,&QFutureWatcher<Result>::finished,&w,[&] {
        timer.stop();
        bar->setValue(progress->percent.load());
        cancel->setEnabled(false);
        start->setEnabled(true);
        const auto result=watcher.result();
        status->setText(result==Result::Complete ? "Done" : result==Result::Cancelled
            ? "Cancelled. Completed files kept." : "Copy failed. Check permissions and duplicate names.");
        if (test) {
            QFile out(QDir(folder).filePath("input.bin"));
            const bool ok=result==Result::Complete && out.open(QIODevice::ReadOnly)
                && out.readAll()==sample && copyFiles({source},folder,*progress)==Result::Failed;
            app.exit(ok ? 0 : 3);
        }
    });
    const auto begin=[&](const QStringList &inputs,const QString &dir) {
        if (inputs.isEmpty() || dir.isEmpty() || watcher.isRunning()) return;
        list->clear();
        list->addItems(inputs);
        progress=std::make_shared<Progress>();
        cancel->setEnabled(true);
        start->setEnabled(false);
        timer.start(80);
        status->setText("Copying…");
        watcher.setFuture(QtConcurrent::run([inputs,dir,progress]{return copyFiles(inputs,dir,*progress);}));
    };
    QObject::connect(start,&QPushButton::clicked,&w,[&] {
        const auto inputs=QFileDialog::getOpenFileNames(&w);
        if (!inputs.isEmpty()) begin(inputs,QFileDialog::getExistingDirectory(&w));
    });
    w.resize(480,340);
    w.show();
    if (test) {
        QFile in(source);
        if (!fixture.isValid() || !QDir().mkpath(folder) || !in.open(QIODevice::WriteOnly)
            || in.write(sample)!=sample.size()) return 2;
        in.close();
        progress->stop=true;
        if (copyFiles({source},folder,*progress)!=Result::Cancelled) return 4;
        begin({source},folder);
    }
    const int code=app.exec();
    progress->stop=true;
    watcher.waitForFinished();
    return code;
}
