#include "kit.h"
#include "dpi.h"
#include <QtWidgets>

int main(int argc, char **argv) {
    if (!kitMatches()) return 10;
    configureQtDpi();
    QApplication app(argc,argv);
    const bool test = app.arguments().contains("--smoke");
    QTemporaryDir fixture;
    if (test) {
        for (auto name : {"beta.txt","alpha.txt","readme.md"}) {
            QFile f(fixture.filePath(name));
            if (!fixture.isValid() || !f.open(QIODevice::WriteOnly)) return 2;
        }
    }
    QWidget window;
    window.setWindowTitle(QObject::tr("File catalog"));
    QVBoxLayout layout(&window);
    auto *open = new QPushButton(QObject::tr("&Folder…"));
    auto *query = new QLineEdit;
    query->setPlaceholderText(QObject::tr("Search this folder"));
    query->setAccessibleName(QObject::tr("Filename filter"));
    query->setClearButtonEnabled(true);
    auto *view = new QTreeView;
    layout.addWidget(open);
    layout.addWidget(query);
    layout.addWidget(view);
    // QFileSystemModel enumerates asynchronously and provides typed size/date sorting.
    auto *model = new QFileSystemModel(view);
    model->setReadOnly(true);
    model->setFilter(QDir::Files | QDir::NoDotAndDotDot | QDir::AllDirs);
    model->setNameFilterDisables(false);
    view->setModel(model);
    view->setSortingEnabled(true);
    view->sortByColumn(0,Qt::AscendingOrder);
    view->setUniformRowHeights(true);
    view->header()->resizeSection(0,290);
    const auto choose = [&](const QString &path) {
        if (path.isEmpty() || !QDir(path).exists()) return;
        view->setRootIndex(model->setRootPath(path));
        open->setText(QDir::toNativeSeparators(path).replace("&","&&"));
    };
    QObject::connect(open,&QPushButton::clicked,&window,[&] {
        choose(QFileDialog::getExistingDirectory(&window,QObject::tr("Folder"),model->rootPath()));
    });
    QObject::connect(query,&QLineEdit::textChanged,model,[model](const QString &s) {
        model->setNameFilters({"*"+s+"*"});
    });
    choose(test ? fixture.path() : QDir::currentPath());
    window.resize(760,440);
    window.show();
    QTimer verify;
    if (test) {
        query->setText(".txt");
        QObject::connect(&verify,&QTimer::timeout,&window,[&] {
            const auto root=view->rootIndex();
            if (model->rowCount(root)==2 && model->index(0,0,root).data().toString()=="alpha.txt")
                app.exit(0);
        });
        verify.start(80);
        QTimer::singleShot(7000,&window,[&] {app.exit(3);});
    }
    return app.exec();
}
