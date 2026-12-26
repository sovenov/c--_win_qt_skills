# Component recipes

Select the numbered case in the [working factory](../assets/examples/style-lab/components.h). All controls have an accessible name. Check Tab reachability, focus visibility, disabled presentation and long labels in addition to each row. The lab uses disposable demo data.

|Case|Control|Implementation|States and behavior|Keyboard, access and acceptance|
|---|---|---|---|---|
|1|Кнопка|QPushButton|Idle → pressed → done|Space and Enter perform one action|
|2|Кнопка с меню|QToolButton|Closed → open → selected|Use Down and Escape, retain accessible action name|
|3|Переключатель|QPushButton|Off ↔ on|Space toggles and exposes checked state|
|4|Флажок|QCheckBox|Unchecked ↔ checked|Mnemonic and Space agree with label|
|5|Три состояния|QCheckBox|Off → mixed → on|Mixed state announced independently|
|6|Выбор варианта|QRadioButton|One of two active|Arrow keys change exactly one radio|
|7|Список выбора|QComboBox|Collapsed → highlighted → committed|Alt+Down then Escape preserves selection|
|8|Редактируемый список|QComboBox|Typed → accepted|Retain typed Unicode after focus moves|
|9|Текстовое поле|QLineEdit|Empty → filled|Buddy or accessible name, select all with Ctrl+A|
|10|Поиск|QLineEdit|Unfiltered → filtered → clear|Text changes update results and clear restores rows|
|11|Пароль|QLineEdit|Empty → concealed|Characters masked and never logged|
|12|Многострочный текст|QTextEdit|Edited → undo|Ctrl+Z restores rich text|
|13|Простой текст|QPlainTextEdit|Editing → scrolled|PageDown and selection remain available|
|14|Целое число|QSpinBox|Minimum ↔ maximum|Arrow increments clamp at both ends|
|15|Дробное число|QDoubleSpinBox|Rounded → accepted|Locale decimal and announced unit match|
|16|Дата|QDateEdit|Closed → calendar → selected|Keyboard accepts valid leap day|
|17|Время|QTimeEdit|Hour → minute|Tab and arrows edit the intended section|
|18|Календарь|QCalendarWidget|Month → date|Arrow selection preserves visible focus|
|19|Горячая клавиша|QKeySequenceEdit|Empty → recording → bound|Read back combination without triggering action|
|20|Ввод с маской|QLineEdit|Partial → complete|Clear instruction and acceptable input after full digits|
|21|Вкладки|QTabWidget|First ↔ second|Ctrl+Tab switches and exposes active page|
|22|Меню|QMenuBar|Closed → open → action|Alt mnemonic opens menu and Escape dismisses|
|23|Контекстное меню|QMenu|Closed → action|Keyboard menu key and right click target same control|
|24|Инструменты|QToolBar|Available → toggled|Action name, focus and checked state agree|
|25|Боковая панель|QListWidget|Section → section|Arrows change current item and detail|
|26|Таблица|QTableWidget|Unsorted → sorted|Header click keeps values in matching rows|
|27|Дерево|QTreeWidget|Collapsed ↔ expanded|Right and Left navigate hierarchy|
|28|Список|QListWidget|No selection → selected|Shift extends selection from keyboard|
|29|Карточка|QGroupBox|Active ↔ disabled|Title identifies contents, check state gates edits|
|30|График|QPainter|Normal → resized|Text alternative lists numeric values|
|31|Прогресс|QProgressBar|0 → 100|Current numeric progress announced|
|32|Ползунок|QSlider|Minimum ↔ maximum|Home End and arrows change visible value|
|33|Загрузка|QProgressBar|Indeterminate → completed|Accessible busy text and stop control|
|34|Уведомление|QLabel|Visible → dismissed|Named close button hides notice|
|35|Диалог|QDialog|Open → accepted or rejected|Escape closes and focus returns|
|36|Форма настроек|QFormLayout|Enabled → edited|Buddy label moves focus to field|
|37|Строка состояния|QStatusBar|Ready → saved|Action updates readable message|
|38|Подсказка|QToolTip|Hidden → shown|Help is available in accessible description too|
|39|Ошибка|QLabel|Error → retry|Reason and retry are readable without color|
|40|Пустое состояние|QListWidget|Empty → new row|Action adds first item and moves focus|
|41|Состояние загрузки|QTimer|Idle → pending → ready|No duplicate activation during wait|
|42|Журнал|QPlainTextEdit|Appending → bounded|Read-only output allows selection and copy|
|43|Панель фильтров|QSortFilterProxyModel|All → subset|Selection updates result list, reset restores all|
|44|Разделитель|QSplitter|Balanced → resized|Both panes stay reachable at minimum size|
|45|Прокрутка|QScrollArea|Top → bottom|PageDown reaches final row|
|46|Панель страниц|QStackedWidget|One page visible|Command switches content and label together|
|47|Набор инструментов|QToolBox|Collapsed → active section|Switch header and reach child by Tab|
|48|Мастер|QWizard|Start → next → finish|Back preserves input and Cancel closes|
|49|Выбор цвета|QColorDialog|Original → chosen|Cancel keeps original swatch and hex text|
|50|Выбор шрифта|QFontDialog|Original → changed|Font name readable, Cancel keeps previous font|
|51|Подтверждение|QMessageBox|Question → cancel or accept|Default safe option and Escape preserved|
|52|Ссылка|QLabel|Focused → activated|Enter triggers local action without network|
|53|Счётчик|QLCDNumber|Value increments|Equivalent accessible number updates|
|54|Диск|QDial|Turned → clamped|Arrow keys and endpoint text equivalent|
|55|Вертикальный уровень|QSlider|Low ↔ high|Up increases and label follows|
|56|Дерево модели|QTreeView|Root → child|Expand through keyboard, child name readable|
|57|Таблица модели|QTableView|Focused → edited|F2 commits text to correct index|
|58|Список модели|QListView|Selected → edited|Editing one row preserves others|
|59|Автодополнение|QCompleter|Prefix → suggestion|Type prefix, choose with Down and Enter|
|60|Группа действий|QActionGroup|Exclusive mode selected|One choice stays checked|
|61|Отмена и повтор|QUndoStack|Edit → undo → redo|Redo restores original edit|
|62|Таймер|QTimer|Running ↔ stopped|Pause stops visible count and wakeups|
|63|Анимация|QPropertyAnimation|Start → finish|Replaying resets and finishes at endpoint|
|64|Буфер обмена|QClipboard|Ready → copied|Only explicit click writes fixture text|
