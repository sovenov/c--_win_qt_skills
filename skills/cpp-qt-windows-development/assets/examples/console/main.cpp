#include "kit.h"
#include <QCoreApplication>
#include <QFile>
#include <QBuffer>
#include <QTextStream>
#include <array>

struct Stats { qint64 bytes=0, lines=0; };
bool scan(QIODevice &input, Stats &stats) {
    std::array<char, 65536> block{};
    for (;;) {
        const auto n = input.read(block.data(), block.size());
        if (n <= 0) return n == 0 && input.atEnd();
        stats.bytes += n;
        for (qint64 i=0; i<n; ++i) stats.lines += block[size_t(i)] == '\n';
    }
}

int main(int argc, char **argv) {
    if (!kitMatches()) return 10;
    QCoreApplication app(argc,argv);
    Stats stats;
    if (app.arguments().contains("--smoke")) {
        QBuffer input;
        input.setData(QByteArray("a\0b\nc\n",6));
        return input.open(QIODevice::ReadOnly) && scan(input,stats)
            && stats.bytes==6 && stats.lines==2 ? 0 : 1;
    }
    if (argc != 2) { QTextStream(stderr) << "Usage: console FILE\n"; return 2; }
    QFile file(app.arguments().at(1));
    if (!file.open(QIODevice::ReadOnly) || !scan(file,stats)) {
        QTextStream(stderr) << file.errorString() << '\n';
        return 1;
    }
    QTextStream(stdout) << stats.bytes << " bytes, " << stats.lines << " LF\n";
}
