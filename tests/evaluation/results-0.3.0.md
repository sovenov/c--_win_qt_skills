# Local model comparison · 0.3.0

26 December 2026 · [Русский](results-0.3.0.ru.md) · [Protocol](README.md) · [48 prompts](cases.json) · [144 observations](scores-0.3.0.csv) · [Hashes and compiler evidence](evidence-0.3.0.json)

**This run showed no clear improvement in written answers.** With several guides available, the reviewer gave the same completion score as the control on 43 of 48 tasks, a higher score on one and a lower score on four. With one guide available these counts were 39, two and seven. The reviewer awarded full completion to three solutions that failed to compile. Use the compiler results to judge buildability.

## Matched results

Each cell is a mean across the same prompts in all three groups. Review scores range from 0 to 2. The last two rows are counts.

| Measure | Tasks | No guide | One available | Several available |
|---|---:|---:|---:|---:|
| Written completion | 48 | 1.917 | 1.813 | 1.854 |
| Compatibility advice | 12 | 2.000 | 2.000 | 2.000 |
| Architecture | 14 | 1.857 | 1.786 | 1.786 |
| Interface | 17 | 2.000 | 2.000 | 1.941 |
| Verified build, case 02 | 1 | 0 | 0 | 0 |
| Input tokens | 48 | 250.3 | 935.4 | 1437.8 |
| Output tokens | 48 | 1195.3 | 1257.2 | 1329.0 |
| Request time in seconds | 48 | 23.44 | 24.88 | 26.04 |
| Full completion scores | 48 | 44 | 39 | 41 |
| Answers at the output cap | 48 | 12 | 14 | 18 |

Several versus one produced five higher, 40 equal and three lower completion scores. Excluding case 02, the respective means in table order were 1.915, 1.809 and 1.851. In case 23 the reviewer preferred both guided plans for graphics recovery. No RDP session or hardware change was exercised. Scores are subjective and cluster near the maximum. A difference of one score point on one task moves the mean by 0.021.

## Which guides were opened

The schedule offered the primary guide alone, or both relevant guides on 18 cross-domain tasks and all three on 27 single-domain tasks. The remaining three unrelated prompts received Deployment as a distractor or all three guides. The solver could skip any entry. A control had nothing to select.

- Both menus reached the primary guide on all 45 relevant tasks. Exact agreement with the relevant **available** set was 47/48 for one guide and 24/48 for several. The one-guide menu cannot test recognition of a second useful guide.
- With several guides available, the solver selected both on 16/18 cross-domain tasks. It skipped UI on cases 10 and 21. It opened extra guides on 20/27 single-domain tasks.
- Unrelated activations were 1/3 and 2/3. Both menus triggered Deployment on a spelling request (46). In case 48 the larger menu triggered UI and the answer proposed Qt Widgets for a static HTML page. The other groups began with HTML. The judge still gave the Qt answer partial credit despite this mismatch.
- Across the two menus the solver opened 134 entries. Seven selections also requested a reference. Four chose architecture and one each chose performance, loader diagnosis and licensing. This run offers little evidence about deeper material or helper scripts.

The CSV abbreviates development, deployment and UI as d, p and u. A dash means no guide. Routing scores are 2 for an exact set, 1 for partial overlap and 0 for a miss. Control routing scores and other unavailable measures are blank. In the JSON, `inputs` uses SHA-256 over UTF-8 text with LF line endings. Other digests use the original bytes.

## Compiler check and separate follow-up

After individual safety review we compiled the submitted case 02 C++ blocks without edits, including incomplete blocks. The trusted build used MSVC v143 14.44.35207, cl 19.44.35230, Windows SDK 10.0.26100.0, x64 Release, C++20, /O2, /MD and the repository's Qt 5.15.19 Open Source Desktop Shared Qt Core. The follow-up used new contexts, the same prompt, selection, model and seed, and a 4096-token answer limit. It is outside the 144 observations.

| Group | Primary, 1600 tokens | Follow-up, 4096 tokens |
|---|---|---|
| Control | Missing QTextStream members, C2039 | Missing header, C1083 |
| One | Ambiguous QByteArray index and unfinished code, C2666 and C1075 | Boolean instead of a QTextStream enum, C2664 |
| Several | Unknown QIODevice member and ambiguous indexing, C2039, C2065 and C2666 | Wrong enum argument and unfinished code, C2664 and C1075 |

No executable was available for the 13 runtime tests or the sparse 20 GiB file. Runtime behavior, throughput and defect counts across the full set remain unmeasured. The [earlier pilot](../../docs/verification.md) used different contexts and cannot be pooled with this run.

## Conditions and limits

Windows 11 IoT Enterprise LTSC 24H2 x64 build 26100.9168, RTX 5080, llama.cpp CUDA 12 backend 2.83.0. Qwen3.5-9B Q4_K_M solved the tasks. Gemma4-12B QAT Q4_K_M reviewed each response independently after the solver stopped. Both were local third-party variants identified by SHA-256. Temperature 0, seed 14393, reasoning disabled, eight solver slots with 8192 tokens each and six reviewer slots with 4096 each. Batching can change the generated text even with identical seeds.

Each fresh trial used the user prompt and the assigned folders. One request selected guides from descriptions and reference filenames. A second received only the task, common instructions, selected entries and up to 3500 characters per selected reference. There were no agent tools, project files, bootstrapped global skills or external services. Porting questions tested advice under missing information. This does not measure installed Codex or Claude discovery.

The independent reviewer saw the request, rubric, applicable dimensions, redacted answer and available test status. Group names, menus, selection logs and timings were withheld. Answer content could still suggest the treatment. Each prompt had one repetition per group and one model reviewer. Published scores retain the disagreements described above. No human consensus review or comprehensive code testing took place.

Token counts include discovery and response, excluding review. Totals were 125924 input and 181509 output tokens for the solver and 242598 input and 9531 output for the reviewer. Timing adds both client request intervals, including queueing under shared load and excluding startup and warm-up. These timings cannot establish isolated latency or application performance.
