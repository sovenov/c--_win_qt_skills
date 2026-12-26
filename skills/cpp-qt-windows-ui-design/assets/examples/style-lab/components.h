#pragma once
#include <QtWidgets>

class Chart final : public QWidget {
public:
    Chart() {
        setMinimumSize(175,120);
        setAccessibleName("Series: 8, 16, 10, 25, 13, 31, 26");
    }
    void paintEvent(QPaintEvent *) override {
        QPainter p(this);
        p.setRenderHint(QPainter::Antialiasing);
        const int values[]={8,16,10,25,13,31,26};
        const auto step=width()/7.0;
        for (int i=0;i<7;++i) {
            const double h=values[i]*(height()-32)/32.0;
            p.fillRect(QRectF(step*i+4,height()-h,step-8,h),palette().highlight());
            p.drawText(QRectF(step*i,height()-h-25,step,24),Qt::AlignCenter,QString::number(values[i]));
        }
    }
};

// Each page owns the controls, timers, models and connection contexts it creates.
inline QWidget *component(int id, const QString &name) {
    auto *page=new QWidget;
    auto *row=new QVBoxLayout(page);
    auto *result=new QLabel("Демонстрационные данные");
    result->setWordWrap(true);
    const QStringList names{"Архив","Проекты","Документы"};
    const auto add=[&](QWidget *w) {w->setAccessibleName(name); row->addWidget(w);};
    const auto button=[&](const QString &title) {
        auto *b=new QPushButton(title);
        row->addWidget(b);
        return b;
    };
    const auto show=[result](const QString &s){result->setText(s);};
    const auto number=[result](int n){result->setNum(n);};
    switch (id) {
    case 1: {
        auto *run=button("&Выполнить");
        for (auto key:{Qt::Key_Return,Qt::Key_Enter}) {
            auto *shortcut=new QShortcut(QKeySequence(key),run);
            shortcut->setContext(Qt::WidgetShortcut);
            QObject::connect(shortcut,&QShortcut::activated,run,&QPushButton::click);
        }
        QObject::connect(run,&QPushButton::clicked,page,[=]{show("Готово");}); break;
    }
    case 2: {
        auto *tool=new QToolButton;
        tool->setText("Создать");
        tool->setPopupMode(QToolButton::InstantPopup);
        auto *menu=new QMenu(tool);
        for (const auto &n:names) menu->addAction(n,page,[=]{show(n);});
        auto *open=new QShortcut(QKeySequence(Qt::Key_Down),tool);
        open->setContext(Qt::WidgetShortcut);
        QObject::connect(open,&QShortcut::activated,tool,&QToolButton::showMenu);
        tool->setMenu(menu); add(tool); break;
    }
    case 3: {
        auto *b=button("Синхронизация");
        b->setCheckable(true);
        QObject::connect(b,&QPushButton::toggled,page,[=](bool v){show(v?"Включено":"Выключено");});
        break;
    }
    case 4: case 5: {
        auto *box=new QCheckBox("&Показывать детали");
        box->setTristate(id==5); add(box);
        QObject::connect(box,&QCheckBox::stateChanged,page,number); break;
    }
    case 6: for (const auto &s:QStringList{"Все","Избранное"}) {
        auto *r=new QRadioButton(s,page); row->addWidget(r);
        QObject::connect(r,&QRadioButton::clicked,page,[=]{show(s);});
        if (s=="Все") r->setChecked(true);
    } break;
    case 7: case 8: {
        auto *c=new QComboBox; c->addItems(names); c->setEditable(id==8); add(c);
        QObject::connect(c,&QComboBox::currentTextChanged,page,show); break;
    }
    case 9: case 11: case 20: case 59: {
        auto *e=new QLineEdit;
        if (id==11) e->setEchoMode(QLineEdit::Password);
        if (id==20) {e->setInputMask("999-999;_"); show("Введите шесть цифр");}
        if (id==59) {e->setCompleter(new QCompleter(names,e)); show("Введите «П»");}
        e->setPlaceholderText(name); add(e); break;
    }
    case 10: case 43: {
        auto *list=new QListView;
        auto *proxy=new QSortFilterProxyModel(list);
        proxy->setSourceModel(new QStringListModel(names,proxy));
        proxy->setFilterCaseSensitivity(Qt::CaseInsensitive);
        list->setModel(proxy);
        if (id==10) {
            auto *e=new QLineEdit; e->setClearButtonEnabled(true); add(e);
            QObject::connect(e,&QLineEdit::textChanged,proxy,&QSortFilterProxyModel::setFilterFixedString);
        } else {
            auto *c=new QComboBox; c->addItem("Все"); c->addItems(names); add(c);
            QObject::connect(c,&QComboBox::currentTextChanged,proxy,[=](QString s){proxy->setFilterFixedString(s=="Все"?"":s);});
        }
        add(list); break;
    }
    case 12: add(new QTextEdit("<b>Заголовок</b><p>Заметки о проекте</p>")); break;
    case 13: add(new QPlainTextEdit(QString("Строка\n").repeated(30))); break;
    case 14: {auto *spin=new QSpinBox; spin->setRange(0,25); add(spin); break;}
    case 15: {auto *spin=new QDoubleSpinBox; spin->setSuffix(" МБ"); add(spin); break;}
    case 16: {auto *date=new QDateEdit(QDate(2024,2,29)); date->setCalendarPopup(true); add(date); break;}
    case 17: add(new QTimeEdit(QTime(14,30))); break;
    case 18: add(new QCalendarWidget); break;
    case 19: add(new QKeySequenceEdit); break;
    case 21: case 47: {
        auto *tabs=id==21 ? new QTabWidget : nullptr;
        auto *box=id==47 ? new QToolBox : nullptr;
        for (const auto &s:names) {
            auto *e=new QLineEdit(s); e->setAccessibleName(s);
            if (tabs) tabs->addTab(e,s); else box->addItem(e,s);
        }
        if (tabs) add(tabs); else add(box);
        break;
    }
    case 22: {
        auto *bar=new QMenuBar; add(bar);
        auto *menu=bar->addMenu("&Файл");
        menu->addAction("&Сохранить",page,[=]{show("Сохранено");}); break;
    }
    case 23: {
        auto *b=button("Меню по правой кнопке");
        b->setContextMenuPolicy(Qt::ActionsContextMenu);
        auto *action=new QAction("Пометить",b);
        b->addAction(action);
        QObject::connect(action,&QAction::triggered,page,[=]{show("Отмечено");}); break;
    }
    case 24: case 60: {
        auto *bar=new QToolBar; add(bar);
        auto *group=new QActionGroup(bar); group->setExclusive(id==60);
        for (const auto &s:names) {
            auto *a=bar->addAction(s); a->setCheckable(true); group->addAction(a);
            QObject::connect(a,&QAction::triggered,page,[=]{show(s);});
        }
        group->actions().first()->setChecked(true);
        for (auto *t:bar->findChildren<QToolButton*>()) t->setFocusPolicy(Qt::StrongFocus);
        break;
    }
    case 25: case 28: case 40: {
        auto *list=new QListWidget; add(list);
        if (id==40) {
            show("Записей пока нет");
            QObject::connect(button("Добавить"),&QPushButton::clicked,list,[=] {
                list->addItem("Новая запись"); list->setCurrentRow(list->count()-1); list->setFocus();
            });
        } else list->addItems(names);
        if (id==28) list->setSelectionMode(QAbstractItemView::ExtendedSelection);
        QObject::connect(list,&QListWidget::currentTextChanged,page,show); break;
    }
    case 26: {
        auto *table=new QTableWidget(3,2); table->setHorizontalHeaderLabels({"Имя","Номер"});
        for (int i=0;i<3;++i) {
            table->setItem(i,0,new QTableWidgetItem(names[i]));
            table->setItem(i,1,new QTableWidgetItem(QString::number(i+1)));
        }
        table->setSortingEnabled(true); add(table); break;
    }
    case 27: {
        auto *tree=new QTreeWidget; tree->setHeaderLabel("Папки");
        auto *root=new QTreeWidgetItem(tree,QStringList{"Диск"});
        for (const auto &s:names) new QTreeWidgetItem(root,QStringList{s});
        root->setExpanded(true); add(tree); break;
    }
    case 29: {
        auto *card=new QGroupBox("Хранилище"); card->setCheckable(true);
        auto *form=new QFormLayout(card); form->addRow("&Путь",new QLineEdit("Проекты")); add(card); break;
    }
    case 30: row->addWidget(new Chart); break;
    case 31: case 33: case 63: {
        auto *bar=new QProgressBar; add(bar); bar->setValue(0);
        if (id==33) bar->setRange(0,0);
        auto *anim=new QPropertyAnimation(bar,"value",page);
        anim->setDuration(450); anim->setStartValue(0); anim->setEndValue(100);
        QObject::connect(button(id==33?"Завершить":"Запустить"),&QPushButton::clicked,page,[=] {
            bar->setRange(0,100);
            if (id==63) {anim->stop(); anim->start();}
            else bar->setValue(id==33?100:(bar->value()+25)%125);
        }); break;
    }
    case 32: case 54: case 55: {
        QAbstractSlider *s=id==54 ? static_cast<QAbstractSlider*>(new QDial) :
            static_cast<QAbstractSlider*>(new QSlider(id==55?Qt::Vertical:Qt::Horizontal));
        s->setRange(0,100); add(s);
        QObject::connect(s,&QAbstractSlider::valueChanged,page,number);
        s->setValue(42); break;
    }
    case 34: {
        show("Очередь обработана");
        QObject::connect(button("Закрыть уведомление"),&QPushButton::clicked,result,&QWidget::hide); break;
    }
    case 35: case 48: case 49: case 50: case 51: {
        QObject::connect(button("Открыть"),&QPushButton::clicked,page,[=] {
            if (id==49) {
                const QColor c=QColorDialog::getColor(Qt::blue,page);
                if (c.isValid()) {show(c.name()); result->setStyleSheet("border-bottom:6px solid "+c.name());}
            } else if (id==50) {
                bool ok=false; const auto f=QFontDialog::getFont(&ok,page->font(),page);
                if (ok) {result->setFont(f); show(f.family());}
            } else if (id==51) {
                show(QMessageBox::question(page,"Подтверждение","Продолжить?",QMessageBox::Yes|QMessageBox::No,
                    QMessageBox::No)==QMessageBox::Yes?"Да":"Нет");
            } else if (id==48) {
                QWizard wiz(page);
                for (const auto &s:names) {
                    auto *step=new QWizardPage; step->setTitle(s);
                    (new QFormLayout(step))->addRow("Имя",new QLineEdit);
                    wiz.addPage(step);
                }
                wiz.setOption(QWizard::IndependentPages); wiz.exec();
            } else {
                QDialog dialog(page);
                auto *buttons=new QDialogButtonBox(QDialogButtonBox::Ok|QDialogButtonBox::Cancel);
                (new QVBoxLayout(&dialog))->addWidget(buttons);
                QObject::connect(buttons,&QDialogButtonBox::accepted,&dialog,&QDialog::accept);
                QObject::connect(buttons,&QDialogButtonBox::rejected,&dialog,&QDialog::reject);
                show(dialog.exec()==QDialog::Accepted ? "Принято" : "Отмена");
            }
        }); break;
    }
    case 36: {auto *form=new QFormLayout; form->addRow("&Имя",new QLineEdit("Анна")); row->addLayout(form); break;}
    case 37: {
        auto *status=new QStatusBar;
        QObject::connect(button("Сохранить"),&QPushButton::clicked,status,[=]{status->showMessage("Сохранено");});
        status->showMessage("Готово"); add(status); break;
    }
    case 38: {auto *b=button("Справка"); b->setToolTip("Нажмите для просмотра справки"); b->setAccessibleDescription(b->toolTip());
        QObject::connect(b,&QPushButton::clicked,page,[=]{show(b->toolTip());}); break;}
    case 39: case 41: {
        show(id==39?"Нет связи. Повторите попытку.":"Готово к загрузке");
        auto *b=button(id==39?"Повторить":"Загрузить");
        QObject::connect(b,&QPushButton::clicked,page,[=] {
            b->setEnabled(false); show("Загрузка…");
            QTimer::singleShot(700,page,[=]{b->setEnabled(true);show("Данные получены");});
        }); break;
    }
    case 42: {
        auto *log=new QPlainTextEdit; log->setReadOnly(true); log->setMaximumBlockCount(100); add(log);
        QObject::connect(button("Добавить событие"),&QPushButton::clicked,log,[=]{log->appendPlainText(QTime::currentTime().toString());}); break;
    }
    case 44: {auto *s=new QSplitter; for (const auto &n:names) s->addWidget(new QPlainTextEdit(n)); add(s); break;}
    case 45: {auto *area=new QScrollArea; area->setWidget(new QLabel(QString("Документ\n").repeated(60)+"Конец")); add(area); break;}
    case 46: {
        auto *stack=new QStackedWidget;
        for (const auto &n:names) stack->addWidget(new QLabel(n));
        add(stack);
        QObject::connect(button("Далее"),&QPushButton::clicked,stack,[=]{stack->setCurrentIndex((stack->currentIndex()+1)%stack->count());}); break;
    }
    case 52: {
        auto *link=new QLabel("<a href='local'>Подробнее</a>");
        link->setTextInteractionFlags(Qt::TextBrowserInteraction);
        QObject::connect(link,&QLabel::linkActivated,page,[=]{show("Подробности доступны");}); add(link); break;
    }
    case 53: {
        auto *lcd=new QLCDNumber; add(lcd);
        QObject::connect(button("+1"),&QPushButton::clicked,lcd,[=]{lcd->display(lcd->intValue()+1);number(lcd->intValue());}); break;
    }
    case 56: case 57: case 58: {
        auto *model=new QStandardItemModel(page);
        for (const auto &s:names) model->appendRow(new QStandardItem(s));
        QAbstractItemView *view=nullptr;
        if (id==56) {view=new QTreeView; model->item(0)->appendRow(new QStandardItem("2026"));}
        else if (id==57) view=new QTableView;
        else view=new QListView;
        view->setModel(model); add(view); break;
    }
    case 61: {
        auto *stack=new QUndoStack(page);
        class Edit final : public QUndoCommand {
            QLabel *label;
        public:
            explicit Edit(QLabel *l):label(l){}
            void undo() override {label->setText("До");}
            void redo() override {label->setText("После");}
        };
        stack->push(new Edit(result));
        QObject::connect(button("Отмена"),&QPushButton::clicked,stack,&QUndoStack::undo);
        QObject::connect(button("Повтор"),&QPushButton::clicked,stack,&QUndoStack::redo); break;
    }
    case 62: {
        auto *timer=new QTimer(page);
        QObject::connect(timer,&QTimer::timeout,page,[=]{number(result->text().toInt()+1);});
        QObject::connect(button("Старт / пауза"),&QPushButton::clicked,page,[=]{if (timer->isActive()) timer->stop(); else timer->start(1000);});
        break;
    }
    case 64: QObject::connect(button("Скопировать пример"),&QPushButton::clicked,page,[=] {
        QApplication::clipboard()->setText("Qt 5.15.19"); show("Скопировано");
    }); break;
    default: delete page; delete result; return nullptr;
    }
    row->addWidget(result);
    row->addStretch();
    return page;
}
