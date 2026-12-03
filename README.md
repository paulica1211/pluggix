# Pluggix (Flutter)

Mobile-first practice app for SVA and Spanish, built from the editorial workbooks in
`../2 DECEMBER 2026 - DATABASES + ALL NEW INFO/Databases`.

## Run

```sh
flutter pub get
flutter run            # Android/iOS device or emulator
flutter run -d chrome  # quick check in the browser
flutter test
```

## Content pipeline

The workbooks are converted to JSON under `assets/content/` and bundled with the app:

```sh
python -m pip install openpyxl
python tool/convert_content.py "../2 DECEMBER 2026 - DATABASES + ALL NEW INFO/Databases"
```

The converter validates every workbook before writing anything: duplicate keys,
orphan rows, MCQ keys that match no option, the 3 × 16 reading structure, that each
block admits a valid 8-question draw, and that every annotation anchor occurs exactly
once and in reading order. One failure aborts the run, so the previous assets stay.

## What is implemented

| Area | Behaviour |
|---|---|
| Catalog | Subject → level → skill → provset. Missing modules (SVA åk 9 reading, listening) show “Kommer snart”. |
| Reading | Uniform draw among all valid 8-of-16 sets per block (3/3/2, 3/2/3, 2/3/3 quotas, exclusion groups, `NONE` sentinel). Option order shuffled and persisted; correctness by option id. MCQ, fill-in and numeric inputs. No correctness before submit. Results: correct / incorrect / unanswered, personal best, per-question review. |
| Writing | Brief + sources, draft editor with word count and autosave, checklist per attempt, annotated example after hand-in. No score. |
| Speaking | Brief + materials, “Jag har övat högt” rehearsal (no microphone), notes, checklist, annotated example after first rehearsal. No score. |
| Attempts | Autosave, pause/resume, active time excludes background time, immutable submissions, retries create new attempts. |
| Progress | Unique completed provsets, best scores, history, proposed badges, optional strict streak. |
| Access | P001 free; P002/P003 show the pass sheet. A “Testläge: full tillgång” switch in Profil unlocks them until checkout exists. |

## Not yet built (open decisions in the handoff kit)

Accounts and guest claim (D14/D24), checkout and pass entitlements (D16/D22),
server sync (D23), reminders, voice recording, listening (D26). `grading_notes`
are kept out of the student UI because they are internal editorial notes; the
results screen shows the correct answer without an explanation (A06).
