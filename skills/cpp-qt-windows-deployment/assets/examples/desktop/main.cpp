#include "kit.h"
#include <QtWidgets/QApplication>
#include <QtWidgets/QFormLayout>
#include <QtWidgets/QLabel>
#include <QtWidgets/QLineEdit>
#include <QtWidgets/QPushButton>
#include <QtCore/QTimer>

int main(int argc, char **argv) {
    if (!kitMatches()) return 10;
    QApplication::setAttribute(Qt::AA_EnableHighDpiScaling);
    QApplication app(argc, argv);
    QWidget window;
    window.setWindowTitle(QObject::tr("Word counter"));
    auto *form = new QFormLayout(&window);
    auto *text = new QLineEdit;
    auto *count = new QLabel;
    auto *clear = new QPushButton(QObject::tr("&Clear"));
    form->addRow(QObject::tr("&Text"), text);
    form->addRow(QObject::tr("Words"), count);
    form->addRow(clear);
    QObject::connect(clear, &QPushButton::clicked, text, &QLineEdit::clear);
    QObject::connect(text, &QLineEdit::textChanged, count, [count](const QString &value) {
        const auto s = value.simplified();
        count->setNum(s.isEmpty() ? 0 : 1 + s.count(' '));
    });
    text->setText(QStringLiteral("Hello  мир"));
    window.resize(380, window.sizeHint().height());
    window.show();
    if (app.arguments().contains("--smoke")) {
        QTimer::singleShot(100, &window, [&] {
            const bool first = count->text() == "2" && window.isVisible();
            clear->click();
            app.exit(first && count->text() == "0" ? 0 : 1);
        });
    }
    return app.exec();
}
