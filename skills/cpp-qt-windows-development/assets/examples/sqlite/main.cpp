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

static int runNotes(const QString &path, const QStringList &args, bool test) {
    auto db = QSqlDatabase::addDatabase("QSQLITE", QStringLiteral("notes"));
    db.setDatabaseName(path);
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

int main(int argc, char **argv) {
    if (!kitMatches()) return 10;
    QCoreApplication app(argc,argv);
    const auto args = app.arguments();
    const bool test=args.size()==2 && args.at(1)==QStringLiteral("--smoke");
    if (args.size()<2 || args.size()>3) {
        QTextStream(stderr) << "Usage: sqlite DATABASE [TITLE]\n";
        return 2;
    }
    const auto run = [&](const QString &path) {
        const int result=runNotes(path,args,test);
        // Release the registered connection after all queries and handles go out of scope.
        QSqlDatabase::removeDatabase(QStringLiteral("notes"));
        return result;
    };
    if (!test) return run(args.at(1));
    QTemporaryDir temp;
    if (!temp.isValid()) return 3;
    const int result=run(temp.filePath(QStringLiteral("test.db")));
    if (!temp.remove()) return 11;
    temp.setAutoRemove(false);
    return result;
}
