# Сопровождение скиллов

[English](CONTRIBUTING.md) · [Безопасность](SECURITY.ru.md) · [Испытания](docs/verification-0.3.0.ru.md)

Меняйте версию всех трёх скиллов и выпуска одновременно. Третье число означает совместимую правку, второе — совместимое дополнение, первое — несовместимое изменение. Версия Qt независима и меняется только по прямому указанию пользователя. Каждому изменённому набору комплектов назначайте собственную ревизию и каталог распаковки.

1. Редактируйте общие файлы в `skills/cpp-qt-windows-development`, затем выполните `python tools/sync.py --write`. Для данных галереи используйте `python tools/gallery_data.py --write`. Проверьте изменения, документацию на обоих языках и самостоятельность каждого скилла.
2. В локальной среде Python с `tests/requirements.txt` выполните `python -B -m unittest discover -s tests -v` и `python -B -m unittest discover -s tests/evaluation -v`. С собранным Style Lab и Chromium выполните `python tests/gallery.py --native EXE`. Скрипт `tests/discovery.ps1` проверяет копию скилла, `tests/guest-runner.ps1` проверяет локальные тестовые данные.
3. Проверьте `sdk/Setup.ps1 -All -VerifyOnly`. Для каждого профиля запустите `tests/sdk.ps1` и `tests/tls/Test-Tls.ps1` с согласованными `-Arch`, `-Graphics`, `-Linkage`, точным путём к комплекту для TLS и отдельными новыми каталогами. [Происхождение компонентов](sdk/NOTICE.md) описывает сборку Qt и подготовку уведомлений. Фиксируйте проверенные архивы и манифест вместе. Исключайте `sdk/ms` и личные данные.
4. Сохраняйте хеши, версии ОС, результаты запуска в гостевой системе, статический анализ и пробелы отдельно. Ручной запуск CI с `all_profiles` проверяет восемь комплектов. `build_qt` собирает динамическую Qt из исходников после принятия условий. Используйте разрешённые ВМ. Для публикации нужно отдельное указание.

Для проверки зависимостей заголовков выполните `powershell -NoProfile -File tests/incremental.ps1 -Output .local/header-check`. Скрипт меняет только собственную копию заголовка и сверяет время повторной компиляции.

## Локальные архивы

Используйте проверенный коммит и новый каталог. Фиксированная дата ZIP защищает CMake от меток будущего времени при смене часового пояса. Меняйте номера версий в командах одновременно.

```powershell
New-Item -ItemType Directory dist/0.3.0
python -B tools/pack.py dist/0.3.0/skills
git archive --format=zip -1 --mtime=2026-01-01T00:00:00Z --prefix=cpp_qt_win_skills/ -o dist/0.3.0/cpp_qt_win_skills.zip HEAD
```

Личный вариант собирается отдельно на своём лицензированном компьютере после [подготовки sdk/ms](sdk/README.ru.md) и проверки условий.

```powershell
powershell -NoProfile -ExecutionPolicy RemoteSigned -File sdk/Test-Toolchain.ps1
python -B tools/pack_private.py dist/0.3.0/cpp_qt_win_skills.zip dist/0.3.0/private/cpp_qt_win_skills-0.3.0-portable.zip --for-own-build-devices
```

Храните личный архив отдельно. Сверьте хеши, проверьте состав и соберите приложение из чистой распаковки. Не архивируйте рабочий каталог целиком.
