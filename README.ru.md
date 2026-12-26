# cpp_qt_win_skills

[English](README.md) · [Галерея](index.html) · [Результаты испытаний](docs/verification-0.4.0.ru.md) · [История](CHANGELOG.ru.md) · [План](DEVELOPMENT_PLAN.md)

Три самостоятельных скилла для разработки приложений Windows на C++ и Qt в Codex, Claude Code и других агентах с поддержкой SKILL.md.

| Скилл | Когда применять |
|---|---|
| [cpp-qt-windows-development](skills/cpp-qt-windows-development/SKILL.md) | Создание и перенос программ, потоки, память, файлы, SQLite, Win32, оптимизация CPU и GPU. Включает генератор проектов и девять приложений |
| [cpp-qt-windows-ui-design](skills/cpp-qt-windows-ui-design/SKILL.md) | Работа с макетами, оформление, адаптивность, DPI и доступность. Включает нативный Style Lab, автономную галерею и сравнение изображений |
| [cpp-qt-windows-deployment](skills/cpp-qt-windows-deployment/SKILL.md) | Сборка, поиск причин сбоя при запуске, PE и API Set, плагины, лицензии, Portable, Inno Setup и необязательная проверка в ВМ |

**Для новых проектов используется строго Qt 5.15.19 Open Source.** Другая установленная версия не подставляется. Сменить версию можно только по прямому указанию пользователя. Существующие проекты сохраняют свой стек, системные требования и версию Qt. Комплектные шаблоны и команды для Qt рассчитаны на 5.15.19.

По умолчанию выбраны C++20, Qt Widgets, динамическая линковка, MSVC v143, CMake, Ninja и x64. Есть варианты C++17, v142 и x86. Нижняя цель — Windows 10 Enterprise LTSB 2016, версия 1607, сборка 14393. Работа продолжается и без ВМ. [Официальная матрица Qt](https://doc.qt.io/archives/qt-5.15/windows.html) и [результаты конкретных запусков](docs/verification.ru.md) приведены отдельно.

## Начать работу с 0.4.0

В этом репозитории находятся скиллы, примеры, скрипты и проверки. Готовые пакеты вынесены в отдельный Git-репозиторий `c++_win_qt_req`. Для работы с уже настроенным компьютером он не нужен.

Сначала проверьте нужный профиль. Для обычной сборки выполните `.\sdk\Doctor.cmd`. Для автономного EXE с программной отрисовкой выполните следующую команду.

```powershell
.\sdk\Doctor.cmd -Linkage Static -Graphics Software
```

Если `Requirements.Ready` равно `true`, переходите к сборке. При нехватке компонентов агент предложит выбрать стандартные установщики, самостоятельную настройку или подготовку недостающих пакетов из `c++_win_qt_req`. Для третьего варианта при соседнем репозитории используйте `.\sdk\Setup.cmd -InstallMissing -Linkage Static -Graphics Software`. [Выбор отдельных файлов, загрузка по HTTPS и ручная установка](sdk/README.ru.md).

Соберите окно в новой папке результата.

```powershell
.\sdk\Build.cmd -Template desktop -SingleExe -Software -Output .local\my-app
```

Исходники появятся в `.local\my-app\source`, готовый EXE в `.local\my-app\app`. Для проекта командной строки укажите `-Template console`. Примеры с демонстрационными данными доступны через `-Example`. Флаг `-SingleExe` встраивает Qt, плагины и среду C++. Флаг `-Software` включает растровую отрисовку без обязательных импортов D3D, DXGI и OpenGL. Без флагов используется Desktop с DLL. Для 32 бит добавьте `-Arch x86`. Системные библиотеки Windows нужны всегда.

[Восемь профилей и проверка Windows 1607](docs/verification-0.3.0.ru.md) · [Безопасность и Schannel](SECURITY.ru.md) · [Сравнение моделей](tests/evaluation/results-0.3.0.ru.md) · [Лицензии и повторная компоновка](skills/cpp-qt-windows-deployment/references/licensing.md).

## Посмотреть без установки

Откройте [index.html](index.html) с диска. Выберите один из 16 стилей и одну из 12 компоновок. Настройте палитру, шрифт, плотность и отступы. «Сравнить» показывает второй профиль. Кнопка «Экспорт JSON» сохраняет настройки первого профиля. Загрузите их кнопкой «Импорт JSON» в нативном Style Lab. Вкладка «Снимки Qt» показывает реальные окна. Вкладка «Мастерская» использует интерактивный HTML-макет.

![Галерея](docs/gallery.png)

## Подключить к проекту

Скопируйте выбранную папку целиком в `.agents/skills/` нужного репозитория для Codex или в `.claude/skills/` для Claude Code. Папка должна содержать SKILL.md непосредственно внутри. Можно распаковать отдельный ZIP в этот же каталог. Глобальная установка не нужна. Пример для Codex из корня этого репозитория защищает существующую копию от перезаписи.

```powershell
$project = Read-Host 'Путь к проекту'
$name = 'cpp-qt-windows-development'
$parent = Join-Path (Resolve-Path -LiteralPath $project).Path '.agents/skills'
[void][IO.Directory]::CreateDirectory($parent)
if (Test-Path -LiteralPath "$parent/$name") { throw 'Сначала сравните существующую копию' }
Copy-Item -LiteralPath "skills/$name" -Destination $parent -Recurse
```

Если SDK лежит отдельно, в сеансе агента задайте `$env:CPP_QT_WIN_SDK = 'C:\Q\c++_win_qt_req\sdk'` с фактическим путём или передайте `-SdkRoot`. Проверка окружения доступна через `sdk\Doctor.cmd`. Скопированный скилл не содержит бинарных файлов SDK.

Откройте новый диалог. В Codex явный вызов начинается с `$`, в Claude Code — с `/`. При автоматическом выборе агент ориентируется на доступные описания. Скиллы можно комбинировать. Обновление исходного репозитория само по себе не обновляет установленные копии.

- `$cpp-qt-windows-development Создай очередь копирования с отменой. Существующие файлы сохраняй.`
- `$cpp-qt-windows-ui-design Воспроизведи окно по скриншоту и проверь навигацию с клавиатуры при 125%.`
- `$cpp-qt-windows-deployment Проверь папку релиза x86. Укажи, что ещё нужно проверить на Windows 10 1607.`

## Альтернативная сборка Qt из исходников

Нужны инструменты C++ для x64/x86, Windows SDK, CMake 3.21+, Ninja и PowerShell. Команды выполняются из корня этого проекта. Вместо pwsh можно использовать powershell для Windows PowerShell 5.1. [Подробности сборки и варианты окружения](skills/cpp-qt-windows-development/references/toolchain.md).

```powershell
$dev = 'skills/cpp-qt-windows-development'
pwsh -NoProfile -File "$dev/scripts/Check-Environment.ps1"
pwsh -NoProfile -File "$dev/scripts/Build-Qt.ps1" -Root .local/q -FetchOnly
# После ознакомления и согласия с условиями Qt Open Source
pwsh -NoProfile -File "$dev/scripts/Build-Qt.ps1" -Root .local/q -ConfirmLicense
$kit = (Resolve-Path .local/q/x64-v143-release/kit).Path
pwsh -NoProfile -File "$dev/scripts/New-QtProject.ps1" -Template desktop -Destination .local/words
pwsh -NoProfile -File "$dev/scripts/Build-Project.ps1" -Kit $kit -Source .local/words -Build .local/words-bin
pwsh -NoProfile -File "$dev/scripts/Build-Project.ps1" -Kit $kit -Source skills/cpp-qt-windows-ui-design/assets/examples -Build .local/lab-bin
```

Если уже есть проверенная Qt 5.15.19 Open Source, пропустите обе команды Build-Qt и укажите её префикс в `$kit`. При сборке исходников нужен короткий путь без пробелов. Для x86 передайте `-Arch x86` обоим скриптам и замените имя комплекта на `x86-v143-release`. Для Debug подготовьте Qt с `-DebugAndRelease`. Используйте отдельные каталоги сборки.

Скрипт сверяет SHA-256 [официальных модулей](https://download.qt.io/archive/qt/5.15/5.15.19/submodules/) и [jom](https://download.qt.io/official_releases/jom/). Он собирает qtbase и windeployqt из qttools. Qt Quick, QML, Qt SVG, переводы Qt и OpenSSL в этот минимальный комплект не входят. Для дополнительных модулей нужны соответствующие исходники и проверка лицензий. Для завершённой ветки Qt заранее определите порядок сопровождения и проверки исправлений безопасности.

## Проверить проект

Для тестов используйте виртуальное окружение Python 3.10 или новее. При наличии Chromium укажите путь к нему в переменной процесса `PLAYWRIGHT_CHROMIUM` и пропустите скачивание браузера.

```powershell
python -m pip install -r tests/requirements.txt
python -B -m unittest discover -s tests -v
python -m playwright install chromium --only-shell
python tests/gallery.py
pwsh -NoProfile -File tools/verify-windows.ps1 -Kit $kit -Python (Get-Command python).Source -Output .local/check-x64
& ./.local/check-x64/package/style-lab.exe
python tests/gallery.py --native .local/check-x64/package/style-lab.exe
python tools/pack.py dist/skills
```

В динамической сборке локальные библиотеки Visual C++ добавляются по умолчанию. Для проверки с установленной средой укажите `-SystemCRT`. Отчёт audit.json сохраняет статические ограничения. Перед выпуском прочтите [инструкцию по упаковке](skills/cpp-qt-windows-deployment/references/release.md) и [условия проверки лицензий](skills/cpp-qt-windows-deployment/references/licensing.md).

Отдельная команда `pwsh -NoProfile -File tests/installer.ps1 -Kit $kit` действительно создаёт и запускает два тестовых установщика в новом временном каталоге. Регистрация в списке программ и ярлыки отключены. Обычные тесты не запускают установщики и ВМ.

Для продолжения разработки см. [AGENTS.md](AGENTS.md), [исследование Rust-проекта](docs/research.md) и [методику оценки](tests/evaluation/README.md). Собственный код и документация доступны по [MIT](LICENSE). Для Qt и сторонних материалов действуют их собственные условия. Отдельные ZIP скиллов остаются компактными. Готовые комплекты Qt, инструменты и архивы исходников входят в полный репозиторий.
