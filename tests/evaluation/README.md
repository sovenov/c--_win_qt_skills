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
