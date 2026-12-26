#pragma once
#include <QtWidgets/QLabel>
#include <QtWidgets/QMainWindow>
#include <QtWidgets/QVBoxLayout>

// Add application controls to the central layout.
class Window final : public QMainWindow
{
    Q_OBJECT
public:
    Window()
    {
        setWindowTitle(tr("Application"));
        auto *page = new QWidget;
        auto *layout = new QVBoxLayout(page);
        auto *heading = new QLabel(tr("Welcome"), page);
        heading->setWordWrap(true);
        layout->addWidget(heading);
        layout->addStretch();
        setCentralWidget(page);
        resize(720, 480);
    }
};
