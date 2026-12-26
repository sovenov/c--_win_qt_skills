#include "kit.h"
#include <QCoreApplication>
#include <QTemporaryDir>
#include <QtSql>
#include <QTextStream>

bool append(QSqlDatabase &db, const QString &title) {
    if (!db.transaction()) return false;
    QSqlQuery command(db);
    command.prepare("INSERT INTO notes(title) VALUES (?)");
    command.addBindValue(title);
    if (command.exec() && db.commit()) return true;
    db.rollback();
    return false;
}

int main(int argc, char **argv) {
    if (!kitMatches()) return 10;
    QCoreApplication app(argc,argv);
    const auto args = app.arguments();
    const bool test=args.contains("--smoke");
    if (!test && (args.size()<2 || args.size()>3)) {
        QTextStream(stderr) << "Usage: sqlite DATABASE [TITLE]\n";
        return 2;
    }
    QTemporaryDir temp;
    if (test && !temp.isValid()) return 3;
    auto db = QSqlDatabase::addDatabase("QSQLITE");
    db.setDatabaseName(test ? temp.filePath("test.db") : args.at(1));
    if (!db.open()) { QTextStream(stderr) << db.lastError().text() << '\n'; return 4; }
    if (!db.exec("CREATE TABLE IF NOT EXISTS notes(id INTEGER PRIMARY KEY, title TEXT NOT NULL)").isActive()) return 5;
    const QString title = test ? QStringLiteral("О'Брайен") : args.value(2);
    if ((test || args.size()==3) && !append(db,title)) return 6;
    db.close();
    if (!db.open()) return 7;
    QSqlQuery list("SELECT id,title FROM notes ORDER BY id",db);
    if (!list.isActive()) return 8;
    int rows=0;
    QTextStream out(stdout);
    out.setCodec("UTF-8");
    while (list.next()) {
        if (test && list.value(1).toString()!=title) return 9;
        out << list.value(0).toInt() << "\t" << list.value(1).toString() << '\n';
        ++rows;
    }
    return list.lastError().isValid() || (test && rows!=1) ? 1 : 0;
}
