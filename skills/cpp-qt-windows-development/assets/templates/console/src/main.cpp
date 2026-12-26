#include "kit.h"
#include <QtCore/QCoreApplication>
#include <QtCore/QTextStream>

int main(int argc, char **argv)
{
    if (!kitMatches())
        return 10;
    QCoreApplication app(argc, argv);
    QTextStream output(stdout);
    output.setCodec("UTF-8");
    output << "Ready\n";
    output.flush();
    return output.status() == QTextStream::Ok ? 0 : 1;
}
