# Evaluation protocol / Протокол сравнения

[48 tasks](cases.json). Roles are d for development, u for UI and p for deployment. First code is the primary skill. A dash marks an unrelated task. [bench.py](bench.py) creates a randomized schedule with three trials per case. For single-domain tasks the combined condition exposes all three skills to measure interference. For unrelated requests the one-skill condition exposes deployment as a distractor. **Expose** a skill for discovery without requiring it for irrelevant requests.

```powershell
python tests/evaluation/bench.py prepare .local/new-study
python tests/evaluation/bench.py report .local/new-study
```

1. The runner never calls an external service. Give each model a fresh isolated working directory, identical fixtures, model setting, tools and time limit. Copy only the assigned prompt.txt and the permitted standalone folders. Keep the complete repository, other skills, case list, rubric and key.json outside its view. A previously loaded global skill contaminates the control. Record discovery separately from an explicitly invoked treatment. Keep refusal and no-op tasks intact.
2. Freeze compiler, Qt build ID, machine, OS build, dataset, timing method and two acceptance examples before collection. For ports provide the same reviewed public fixture to each condition. For a request with missing implementation evidence grade only what can be answered. Require concrete observed output for execution claims. After independent review run generated code in disposable directories with no real credentials or user data. For case 02 call `python tests/evaluation/grade_lines.py EXE --large` on Windows NTFS with sparse files. Exclude warm-up from comparisons, rotate order and repeat performance-sensitive tasks.
3. Save anonymized artifacts by trial ID. A separate reviewer sees the user request, rubric, response and observed tests with treatment labels hidden. Enter measured counts for confirmed defects, elapsed seconds and available model token usage in review.csv. Record build errors separately from functional failures in evidence. Missing values remain blank. Do not equate a blank with success or zero.
4. Score applicable quality columns independently. 0 means failure or omitted requirement, 1 partial with concrete limitations, 2 meets the checks. Build requires a successful target build, behavior requires positive and negative cases, compatibility separates loader and runtime, performance compares measured work and idle, architecture covers ownership and recovery, interface covers keyboard and layout, completion counts requested deliverables and routing checks the actually selected skills. For non-code answers leave build blank. Keep actual outputs and hashes. Require a second reviewer on disputes.
5. Use report to aggregate complete matched triplets per metric. Publish counts and counterexamples alongside means. Never extrapolate a pilot to all tasks. For another repetition choose a fresh directory and seed. The pilot predates this complete schedule.

## Как провести сравнение

Первая команда создаёт 144 назначения. Передавайте в каждый новый контекст только текст одного задания, одинаковые исходные данные и разрешённые скиллы. Изолируйте контроль от глобальных навыков. Не передавайте модели эталон, критерии и таблицу назначений. Отдельно проверяйте автоматический выбор и явный вызов. После проверки безопасности кода запустите реальные тесты на одинаковом окружении.

Оценщик заполняет review.csv без знания группы. Оценки 0, 1 и 2 соответствуют невыполненному, частичному и полному результату. Считайте дефекты по воспроизведённым случаям. Время и токены вносите только при фактическом измерении. Оставляйте недоступные значения пустыми. Вторая команда считает средние лишь для заданий, где есть все три результата по данному критерию. Пилот описан в [отчёте](../../docs/verification.ru.md).

## Offline text comparison · 0.3.0

[Results and limitations](results-0.3.0.md) · [Результаты и ограничения](results-0.3.0.ru.md)

Check the recorded numbers without models or private files. Проверка результатов без моделей и закрытых файлов

```powershell
python -B -m unittest discover -s tests/evaluation -v
```

For the same text-only experiment, point `$server` at a trusted local llama-server executable, `$solver` and `$reviewer` at different local GGUF files. The backend's native libraries must be on this process's PATH. Use an unused directory under .local and keep it private. There is no download or installation step.

```powershell
python -B tests/evaluation/local_trials.py .local/text-study --snapshot skills --server "$server" --model "$solver"
# Review submissions manually, build only safe sources and record verified observations before scoring.
python -B tests/evaluation/local_review.py .local/text-study --server "$server" --model "$reviewer"
python -B tests/evaluation/local_results.py .local/text-study
python -B tests/evaluation/bench.py report .local/text-study
# Optional separate triplet with a 4096-token response budget, preserving the original observations.
python -B tests/evaluation/local_trials.py .local/long-lines --lines-from .local/text-study --server "$server" --model "$solver"
```

1. The first command freezes entries and reference hashes, creates the scheduled folders, copies the permitted skills and starts a disposable authenticated loopback server. The solver chooses guides and optional references from a menu. A fresh context receives the prompt and chosen material. Neither model has file, tool or shell access. Omit `--snapshot` only to resume an interrupted collection with identical settings and files.
2. None of these commands runs a generated program. For case 02 manually review the entire source and build each safe submission without edits. Use a trusted build command, never generated build instructions. For a failed build save `{"built":false}` in the corresponding trial's `observed.json`. For a successful one use the trusted grader above and save `{"built":true,"checks":{...}}` with the 13 test names mapped to their boolean `passed` values. Keep diagnostics locally. Omit unavailable measurements.
3. Stop the solver before scoring. The second command sends the independent reviewer the task, rubric, selected dimensions, answer and test status. Discovery choices and group labels are excluded. The third command joins completed scores with the key and regenerates review.csv, scores.csv and summary.json. It overwrites review.csv. Use a separate directory for a manual study. Only anonymized figures belong in version control.

## Локальное сравнение текстовых ответов

Укажите проверенный локальный llama-server в `$server`, две разные локальные модели GGUF в `$solver` и `$reviewer`. Добавьте библиотеки сервера в PATH текущего процесса. В командах выше используйте новую папку в .local. Первая команда копирует назначенные навыки, запускает временный сервер на 127.0.0.1, проводит выбор и получает ответы. Модели не видят файловую систему и не запускают команды. Для продолжения прерванной серии с теми же параметрами опустите `--snapshot`.

До оценки проверьте безопасность исходников задания 02 вручную. Соберите безопасный код без изменений доверенной командой. При ошибке сборки запишите `{"built":false}` в observed.json соответствующего испытания. При успехе запустите проверяющую программу и в `{"built":true,"checks":{...}}` перечислите все 13 имён проверок и значения passed. Если данных нет, пропустите файл. Команды не запускают сгенерированные программы.

После остановки первой модели запустите вторую команду. Оценщик видит задание, критерии, ответ и проверенные результаты. Затем третья команда объединяет баллы с группами, заново создаёт review.csv, scores.csv и summary.json. Ручные оценки храните отдельно. В Git добавляйте только обезличенные результаты. Последняя команда по желанию повторяет только задание 02 для трёх групп в отдельном каталоге с лимитом 4096 токенов.
