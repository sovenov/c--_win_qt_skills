#include "kit.h"
#include "components.h"
#include <cmath>

static QJsonDocument readJson(const QString &path) {
    QFile f(path);
    if (!f.open(QIODevice::ReadOnly) || f.size()>256*1024) return {};
    return QJsonDocument::fromJson(f.readAll());
}

static QJsonObject preset(const QJsonObject &profile,bool dark) {
    const QString mode=dark?"dark":"light";
    auto t=profile.value(mode).toObject();
    for (const char *key : {"font","size","gap","radius","density"}) t.insert(key,profile.value(key));
    t["schema"]=1; t["profile"]=profile["id"]; t["layout"]=1; t["mode"]=mode;
    return t;
}
static int profileIndex(const QJsonObject &t,const QJsonArray &profiles) {
    auto within=[&](QString k,int lo,int hi) {
        const double n=t.value(k).toDouble(-1);
        return n==std::floor(n) && n>=lo && n<=hi;
    };
    if (!within("schema",1,1) || !within("layout",0,11) || !within("size",11,22) ||
        !within("gap",2,24) || !within("radius",0,24) || !within("density",24,56)) return -1;
    if (!QStringList{"dark","light"}.contains(t["mode"].toString())) return -1;
    const QRegularExpression hex("^#[0-9a-fA-F]{6}$");
    for (const auto key:{"accent","surface","background","text"})
        if (t[key].toString().size()!=7 || !hex.match(t[key].toString()).hasMatch()) return -1;
    bool knownFont=false;
    int index=-1;
    for (int i=0;i<profiles.size();++i) {
        const auto p=profiles[i].toObject();
        if (p["id"]==t["profile"]) index=i;
        if (p["font"]==t["font"]) knownFont=true;
    }
    return knownFont?index:-1;
}

static QColor ink(QColor color) {
    auto linear=[](double n) {return n<=0.04045 ? n/12.92 : std::pow((n+0.055)/1.055,2.4);};
    return (0.2126*linear(color.redF())+0.7152*linear(color.greenF())+0.0722*linear(color.blueF()))>0.179
        ? QColor(Qt::black) : QColor(Qt::white);
}
static void setSpacing(QWidget *root,int gap) {
    for (auto *layout:root->findChildren<QLayout*>()) layout->setSpacing(gap);
}
static void apply(QWidget &window,const QJsonObject &t,const QJsonObject &profile) {
    window.setStyleSheet(QString());
    QPalette colors;
    const QColor accent(t["accent"].toString()), panel(t["surface"].toString());
    const QColor bg(t["background"].toString()), text(t["text"].toString());
    for (auto role:{QPalette::Text,QPalette::WindowText,QPalette::ButtonText,QPalette::ToolTipText})
        colors.setColor(role,text);
    for (auto role:{QPalette::Base,QPalette::Button,QPalette::ToolTipBase}) colors.setColor(role,panel);
    colors.setColor(QPalette::Window,bg);
    colors.setColor(QPalette::Highlight,accent);
    colors.setColor(QPalette::HighlightedText,ink(accent));
    colors.setColor(QPalette::Link,accent);
    colors.setColor(QPalette::AlternateBase,bg);
    colors.setColor(QPalette::PlaceholderText,text);
    colors.setColor(QPalette::Disabled,QPalette::Text,text);
    colors.setColor(QPalette::Disabled,QPalette::WindowText,text);
    colors.setColor(QPalette::Disabled,QPalette::ButtonText,text);
    QApplication::setPalette(colors);
    window.setPalette(colors);
    QFont f(t["font"].toString());
    f.setPointSizeF(t["size"].toInt()*72.0/96);
    window.setFont(f);
    const auto gap=t["gap"].toInt();
    const auto style=profile["appearance"].toString();
    const auto border=style=="bevel" ? "outset" : "solid";
    const auto line=profile["line"].toInt();
    window.layout()->setContentsMargins(gap,gap,gap,gap);
    setSpacing(&window,gap);
    const QString qss=QString(
        "QFrame#panel,QListWidget,QLineEdit,QComboBox,QPushButton,QAbstractScrollArea {"
        " background:%1; color:%2; border:%3px %4 %5; border-radius:%6px; }"
        "QListWidget::item { padding: %7px; }"
        "QComboBox,QLineEdit,QPushButton {min-height:%8px; padding:0 %7px;}"
        "QPushButton#primary,QPushButton:checked,QListWidget::item:selected { background:%9; color:%10; }"
        "QPushButton:hover,QListWidget::item:hover:!selected {border:1px solid %9;}"
        "QPushButton:pressed {background:%5; color:%2;}"
        "QWidget:focus {outline: 2px solid %9;}"
        "QPushButton:disabled {background:%5; color:%2;}"
        "QLabel#title {font-size:%11px; font-weight:600;} QProgressBar::chunk {background:%9;}")
        .arg(panel.name(),text.name()).arg(line).arg(border,bg.name()).arg(t["radius"].toInt())
        .arg(qMax(3,gap/2)).arg(t["density"].toInt()-4).arg(accent.name(),ink(accent).name()).arg(t["size"].toInt()+8);
    window.setStyleSheet(QString(
        "QWidget {color:%1;} QLabel,QCheckBox,QRadioButton { background:transparent; }"
        "QTextEdit,QPlainTextEdit,QAbstractItemView,QSpinBox,QDateTimeEdit,QDoubleSpinBox,QHeaderView::section"
        " {color:%1; background-color:%2; selection-color:%3; selection-background-color:%4;}"
        "QHeaderView::section {padding:6px;border:0; border-bottom:1px solid %5;}"
        "QLabel#metric {font-size:24px; font-weight:600; color:%4;}"
        "QFrame#metricCard {background-color:%5; border-radius:%6px;}"
        "QProgressBar {border:0; background:%5; min-height:10px;}"
        "QFrame#panel { background-color:%2; }")
        .arg(text.name(),panel.name(),ink(accent).name(),accent.name(),bg.name()).arg(t["radius"].toInt()) + qss);
}

int main(int argc,char **argv) {
    if (!kitMatches()) return 10;
    QApplication::setAttribute(Qt::AA_EnableHighDpiScaling);
    QApplication::setAttribute(Qt::AA_UseHighDpiPixmaps);
    QApplication app(argc,argv);
    app.setStyle("Fusion");
    const auto args=app.arguments();
    const auto data=readJson(":/lab/profiles.json").object();
    const auto profiles=data["profiles"].toArray(), rows=readJson(":/lab/components.json").array();
    if (profiles.size()!=16 || rows.size()!=64) return 2;
    QWidget window;
    window.setWindowTitle("Style Lab  /  Qt 5.15.19");
    window.resize(980,680);
    auto *outer=new QVBoxLayout(&window);
    auto *header=new QHBoxLayout;
    auto *brand=new QLabel("Style Lab"); brand->setObjectName("title");
    auto *chooser=new QComboBox;
    chooser->setAccessibleName("Профиль");
    for (const auto &p:profiles) chooser->addItem(p.toObject()["name"].toString());
    chooser->setCurrentIndex(4);
    auto *night=new QCheckBox("&Тёмная тема");
    auto *load=new QPushButton("&Импорт JSON");
    auto *save=new QPushButton("Экспорт");
    auto *disabled=new QCheckBox("Отключить");
    header->addWidget(brand); header->addStretch(); header->addWidget(chooser);
    header->addWidget(night); header->addWidget(load); header->addWidget(save);
    outer->addLayout(header);
    auto *split=new QSplitter;
    outer->addWidget(split,1);
    auto *left=new QWidget;
    auto *nav=new QVBoxLayout(left);
    auto *filter=new QLineEdit;
    filter->setPlaceholderText("Поиск по 64 компонентам");
    filter->setAccessibleName("Поиск компонентов"); filter->setClearButtonEnabled(true);
    auto *items=new QListWidget; items->setAccessibleName("Компоненты");
    items->addItem("Обзор темы");
    for (const auto &v:rows) {
        const auto row=v.toObject();
        items->addItem(QString("%1    %2").arg(row["id"].toInt(),2,10,QChar('0')).arg(row["name"].toString()));
    }
    nav->addWidget(filter); nav->addWidget(items,1);
    split->addWidget(left);
    auto *scroll=new QScrollArea; scroll->setWidgetResizable(true);
    auto *panel=new QFrame; panel->setObjectName("panel");
    auto *main=new QVBoxLayout(panel);
    auto *heading=new QHBoxLayout;
    auto *title=new QLabel; title->setObjectName("title"); title->setWordWrap(true);
    heading->addWidget(title,1); heading->addWidget(disabled); main->addLayout(heading);
    auto *hint=new QLabel; hint->setWordWrap(true); main->addWidget(hint);
    auto *content=new QStackedLayout; main->addLayout(content,1);
    auto *check=new QLabel; check->setWordWrap(true); main->addWidget(check);
    scroll->setWidget(panel);
    split->addWidget(scroll); split->setStretchFactor(1,1); split->setSizes({285,650});
    auto *info=new QLabel; info->setWordWrap(true); outer->addWidget(info);
    QJsonObject theme;
    auto setTheme=[&](const QJsonObject &t) {
        const int i=profileIndex(t,profiles);
        if (i<0) return false;
        const QSignalBlocker a(chooser), b(night);
        chooser->setCurrentIndex(i); night->setChecked(t["mode"]=="dark");
        theme=t;
        apply(window,t,profiles[i].toObject());
        info->setText(QString("Qt Widgets    /    %1    /    %2    /    %3 px    /    Макет галереи — %4")
            .arg(chooser->currentText(),t["font"].toString()).arg(t["size"].toInt())
            .arg(data["layouts"].toArray().at(t["layout"].toInt()).toString()));
        return true;
    };
    auto change=[&] {
        auto current=preset(profiles[chooser->currentIndex()].toObject(),night->isChecked());
        if (!theme.isEmpty()) current["layout"]=theme.value("layout");
        setTheme(current);
    };
    QObject::connect(chooser,QOverload<int>::of(&QComboBox::currentIndexChanged),&window,change);
    QObject::connect(night,&QCheckBox::toggled,&window,[&](bool dark) {
        auto next=theme;
        const auto defaults=preset(profiles[chooser->currentIndex()].toObject(),dark);
        for (const char *k:{"mode","accent","surface","background","text"}) next[k]=defaults.value(k);
        setTheme(next);
    });
    QObject::connect(load,&QPushButton::clicked,&window,[&] {
        const auto path=QFileDialog::getOpenFileName(&window,"Импорт",{},"JSON (*.json)");
        if (!path.isEmpty() && !setTheme(readJson(path).object())) info->setText("Некорректная тема. Настройки сохранены.");
    });
    QObject::connect(save,&QPushButton::clicked,&window,[&] {
        const auto path=QFileDialog::getSaveFileName(&window,"Экспорт","theme.json","JSON (*.json)");
        if (path.isEmpty()) return;
        QSaveFile file(path);
        const auto bytes=QJsonDocument(theme).toJson();
        if (!file.open(QIODevice::WriteOnly) || file.write(bytes)!=bytes.size() || !file.commit())
            info->setText(file.errorString());
    });
    QObject::connect(disabled,&QCheckBox::toggled,&window,[&](bool off) {
        if (content->currentWidget()) content->currentWidget()->setDisabled(off);
    });
    QObject::connect(items,&QListWidget::currentRowChanged,&window,[&](int index) {
        if (auto *old=content->currentWidget()) {content->removeWidget(old); old->deleteLater();}
        if (index<0) {title->setText("Ничего не найдено");hint->clear();check->clear();return;}
        if (index==0) {
            title->setText("Обзор проекта");
            hint->setText("Демонстрационные данные   /   Последние 7 дней");
            check->setText("Выберите компонент слева, чтобы проверить его поведение и состояния.");
            auto *overview=new QWidget;
            auto *body=new QVBoxLayout(overview);
            auto *cards=new QGridLayout;
            int col=0;
            for (const auto &label:QStringList{"Операции","Файлы","Ошибки"}) {
                auto *box=new QFrame; box->setObjectName("metricCard");
                auto *inside=new QVBoxLayout(box);
                inside->addWidget(new QLabel(label));
                auto *value=new QLabel(QStringList{"129","2 048","3"}.at(col));
                value->setObjectName("metric");
                inside->addWidget(value);
                cards->addWidget(box,0,col++);
            }
            body->addLayout(cards);
            body->addWidget(new QLabel("Операции по дням"));
            body->addWidget(new Chart,1);
            auto *line=new QHBoxLayout;
            auto *pause=new QPushButton("Приостановить");
            auto *details=new QPushButton("К таблице");
            details->setObjectName("primary");
            auto *progress=new QProgressBar;
            progress->setValue(68); progress->setTextVisible(false);
            progress->setAccessibleName("Прогресс обработки");
            auto *status=new QLabel("Синхронизация   ·   68%");
            QObject::connect(details,&QPushButton::clicked,items,[items]{items->setCurrentRow(26);});
            pause->setCheckable(true);
            QObject::connect(pause,&QPushButton::toggled,pause,[=](bool v) {
                pause->setText(v?"Продолжить":"Приостановить");
                status->setText(v?"Пауза   ·   68%":"Синхронизация   ·   68%");
            });
            body->addWidget(status); body->addWidget(progress);
            line->addStretch(); line->addWidget(pause); line->addWidget(details); body->addLayout(line);
            content->addWidget(overview);
            setSpacing(overview,theme["gap"].toInt());
            overview->setDisabled(disabled->isChecked());
            return;
        }
        const auto row=rows.at(index-1).toObject();
        title->setText(row["name"].toString());
        hint->setText(row["qt"].toString()+"    /    "+row["stateRu"].toString());
        check->setText("Проверка  ·  "+row["checkRu"].toString());
        auto *demo=component(index,title->text());
        if (!demo) return;
        content->addWidget(demo);
        setSpacing(demo,theme["gap"].toInt());
        demo->setDisabled(disabled->isChecked());
    });
    QObject::connect(filter,&QLineEdit::textChanged,&window,[&](const QString &s) {
        int first=-1;
        for (int i=0;i<items->count();++i) {
            auto *item=items->item(i);
            item->setHidden(!item->text().contains(s,Qt::CaseInsensitive));
            if (first<0 && !item->isHidden()) first=i;
        }
        items->setCurrentRow(first);
    });
    if (!args.contains("--theme")) change();
    if (args.contains("--theme") && !setTheme(readJson(args.value(args.indexOf("--theme")+1)).object())) return 4;
    items->setCurrentRow(0);
    window.show();
    if (args.contains("--capture")) {
        const QString path=args.value(args.indexOf("--capture")+1);
        QTimer::singleShot(350,&window,[&window,&app,path]{
            QFile png(path);
            app.exit(png.open(QIODevice::NewOnly|QIODevice::WriteOnly) && window.grab().save(&png,"PNG") ? 0 : 5);
        });
    } else if (args.contains("--smoke")) {
        QTimer::singleShot(60,&window,[&] {
            auto imported=theme;
            imported["layout"]=8;
            imported["size"]=22;
            imported["gap"]=24;
            if (!setTheme(imported)) {app.exit(9);return;}
            night->click();
            if (theme["layout"].toInt()!=8 || theme["size"].toInt()!=22) {app.exit(11);return;}
            for (int i=0;i<rows.size();++i) {
                items->setCurrentRow(i+1);
                if (!content->currentWidget() || content->currentWidget()->layout()->spacing()!=24) { app.exit(6); return; }
                if (i==19) {
                    auto *field=content->currentWidget()->findChild<QLineEdit*>();
                    if (!field || field->hasAcceptableInput()) {app.exit(12);return;}
                    field->setText("123456");
                    if (!field->hasAcceptableInput()) {app.exit(13);return;}
                }
                disabled->click(); disabled->click();
            }
            filter->setText("График");
            if (items->currentRow()!=30) {app.exit(7); return;}
            for (const auto &p:profiles) for (const auto dark:{false,true})
                if (!setTheme(preset(p.toObject(),dark))) {app.exit(8);return;}
            app.exit(0);
        });
    }
    return app.exec();
}
