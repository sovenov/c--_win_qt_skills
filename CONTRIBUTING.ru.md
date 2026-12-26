# Сопровождение скиллов

[English](CONTRIBUTING.md) · [Безопасность](SECURITY.ru.md) · [Испытания](docs/verification-1.0.0.ru.md)

Меняйте версию всех трёх скиллов и выпуска одновременно. Третье число означает совместимую правку, второе — совместимое дополнение, первое — несовместимое изменение. Версия Qt независима и меняется только по прямому указанию пользователя. Каждому изменённому набору комплектов назначайте собственную ревизию и каталог распаковки.

1. Редактируйте общие файлы в `skills/cpp-qt-windows-development`, затем выполните `python tools/sync.py --write`. Для данных галереи используйте `python tools/gallery_data.py --write`. Проверьте изменения, документацию на обоих языках и самостоятельность каждого скилла.
2. В локальной среде Python с `tests/requirements.txt` выполните `python -B -m unittest discover -s tests -v` и `python -B -m unittest discover -s tests/evaluation -v`. С собранным Style Lab и Chromium выполните `python tests/gallery.py --native EXE`. Скрипт `tests/discovery.ps1` проверяет копию скилла, `tests/guest-runner.ps1` проверяет локальные тестовые данные.
3. Проверьте `tests/dependencies.ps1` в отдельном процессе Windows PowerShell. Для полной проверки укажите `-Repository` и путь к `c++_win_qt_req`. В этом репозитории зависимостей выполните `python -B -m unittest discover -s tests -v` и `.\sdk\Setup.ps1 -All -VerifyOnly`. Для восьми профилей есть `tests/sdk.ps1` и `tests/tls/Test-Tls.ps1`. Проверка инкрементальной сборки выполняется через `tests/incremental.ps1 -Output .local/header-check` с подготовленным x64 Software Static.
4. При обновлении пакетов сверьте `sdk/manifest.json` второго репозитория с `assets/dependencies.json` в development. Зафиксируйте новый SHA-256 в `scripts/Install-Dependencies.ps1` и `scripts/Portable.ps1`, перенесите ту же версию скрипта в `sdk/Setup.ps1` репозитория зависимостей и запустите синхронизацию. В основное дерево не добавляйте архивы. В оба Git не добавляйте `sdk/ms` и личные данные.
5. Автоматические проверки скиллов работают без готового SDK. Ручная матрица `all_profiles` принимает `packages_url` с HTTPS-адресом исходных файлов проверенного коммита. `build_qt` собирает Qt из исходников отдельно после изучения лицензии. Фиксируйте проверки на хосте и в гостевой ОС раздельно. Публикация требует явного разрешения.

## Упаковка скиллов

Используйте чистый коммит и новый каталог.

```powershell
New-Item -ItemType Directory dist/1.0.0
python -B tools/pack.py dist/1.0.0/skills
git archive --format=zip -1 --mtime=2026-01-01T00:00:00Z --prefix=cpp_qt_win_skills/ -o dist/1.0.0/cpp_qt_win_skills.zip HEAD
```

## Обновление скиллов

Запишите полный SHA коммита зависимостей в `assets/repository.json` и синхронизируйте файлы. Команды `python tools/sync.py --repository ПУТЬ` и `python tools/sync.py --remote` проверяют локальную папку и закреплённый коммит. Для `all_profiles` теперь можно оставить адрес пустым. Выполните `tests/maintenance.ps1` и `tests/translation.ps1 -Template .local/header-check -Tools ПУТЬ_К_LINGUIST`. Для проверки модификаций используйте [менеджер](skills/cpp-qt-windows-development/references/maintenance.md) с отдельным `-Destination`. Не меняйте пользовательскую копию без запроса.

Установите одинаковые версии в трёх файлах SKILL.md и тесте выпуска. Для разрешённой публикации создайте стабильный релиз с тегом `vMAJOR.MINOR.PATCH` на проверенном коммите. Приложите три ZIP с исходными именами, полный архив и SHA256SUMS.txt. Проверьте хеши вложений через GitHub и установку в чистую папку. Для следующего исправления используйте новый тег.
