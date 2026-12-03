"""Convert Pluggix editorial workbooks (.xlsx) into validated JSON assets.

Usage:
    python tool/convert_content.py <workbook_dir> [<out_dir>]

Reading workbooks (Texter / Frågor) and productive workbooks
(Metadata / Blocks / Materials / Checklist / Annotations) are validated
against the import contracts. Any violation aborts the run, so a broken
revision never replaces the previously generated assets.
"""

import glob
import itertools
import json
import os
import re
import sys
import unicodedata

import openpyxl

ALLOWED_QUOTAS = {(3, 3, 2), (3, 2, 3), (2, 3, 3)}
QUESTION_TYPES = {"multiple_choice", "fill_in_blank", "number_answer"}
TEXT_PARTS = {"intro", "middle", "end"}

# Reading workbooks have no Metadata sheet, so their scope comes from the file name.
FILE_SCOPE = re.compile(r"Pluggix_(?P<subject>SVA|Spanish)_(?P<level>Year9|Level[123])_(?P<skill>Reading|Writing|Speaking)_")
SUBJECTS = {"SVA": "sva", "Spanish": "spanska"}
LEVELS = {"Year9": "lgr22_year_9", "Level1": "gy25_level_1", "Level2": "gy25_level_2", "Level3": "gy25_level_3"}


class ImportError_(Exception):
    pass


def text(value):
    if value is None:
        return ""
    if isinstance(value, float) and value.is_integer():
        value = int(value)
    return unicodedata.normalize("NFC", str(value)).replace("\r\n", "\n").strip()


def sheet_rows(wb, name, required=True):
    if name not in wb.sheetnames:
        if required:
            raise ImportError_(f"missing sheet {name}")
        return []
    rows = [r for r in wb[name].iter_rows(values_only=True) if any(c is not None for c in r)]
    if not rows:
        return []
    header = [text(h) for h in rows[0]]
    return [
        {"_row": i + 2, **{h: text(v) for h, v in zip(header, r) if h}}
        for i, r in enumerate(rows[1:])
    ]


def strip_leading_title(content, title):
    """Passages and briefs often repeat the title as their first line."""
    first, _, rest = content.partition("\n")
    if first.strip() == title.strip():
        return rest.lstrip("\n")
    return content


def convert_reading(wb, scope, fname):
    texts = sheet_rows(wb, "Texter")
    questions = sheet_rows(wb, "Frågor")
    errors = []
    passages = {}
    for t in texts:
        key = (t["test_id"], t["text_id"])
        if key in passages:
            errors.append(f"row {t['_row']}: duplicate passage {key}")
        if not t.get("content"):
            errors.append(f"row {t['_row']}: empty passage content")
        passages[key] = {
            "textId": t["text_id"],
            "blockId": t["block_id"],
            "title": t["title"],
            "instructions": t.get("instructions", ""),
            "textType": t.get("text_type", ""),
            "sourceCitation": t.get("source_citation", ""),
            "content": strip_leading_title(t["content"], t["title"]),
            "questions": [],
        }
    seen = set()
    for q in questions:
        key = (q["test_id"], q["text_id"], q["question_id"])
        where = f"Frågor row {q['_row']} {'/'.join(key)}"
        if key in seen:
            errors.append(f"{where}: duplicate question")
        seen.add(key)
        parent = passages.get((q["test_id"], q["text_id"]))
        if parent is None:
            errors.append(f"{where}: no matching passage")
            continue
        qtype = q["question_type"]
        if qtype not in QUESTION_TYPES:
            errors.append(f"{where}: unsupported question_type {qtype!r}")
        if q["text_part"] not in TEXT_PARTS:
            errors.append(f"{where}: unsupported text_part {q['text_part']!r}")
        if not q["question"] or not q["correct_answer"]:
            errors.append(f"{where}: missing question or answer")
        item = {
            "id": q["question_id"],
            "type": qtype,
            "part": q["text_part"],
            "exclusionGroup": q["exclusion_group"] or "NONE",
            "prompt": q["question"],
            "points": int(float(q.get("points") or 1)),
        }
        if qtype == "multiple_choice":
            options = [q[f"option_{c}"] for c in "abcd"]
            if any(not o for o in options):
                errors.append(f"{where}: MCQ needs four options")
            matches = [c for c, o in zip("abcd", options) if o == q["correct_answer"]]
            if len(matches) != 1:
                errors.append(f"{where}: correct_answer does not match exactly one option")
            # Correctness is bound to a stable option id, never to a display position.
            item["options"] = [{"id": c, "text": o} for c, o in zip("abcd", options)]
            item["correctOptionId"] = matches[0] if matches else None
        else:
            if any(q.get(f"option_{c}") for c in "abcd"):
                errors.append(f"{where}: {qtype} must not carry MCQ options")
            item["acceptedAnswers"] = [a.strip() for a in q["correct_answer"].split(" / ") if a.strip()]
        parent["questions"].append(item)

    sets = {}
    for (test_id, _), p in sorted(passages.items()):
        sets.setdefault(test_id, []).append(p)
    for test_id, blocks in sets.items():
        if len(blocks) != 3:
            errors.append(f"{test_id}: expected 3 blocks, found {len(blocks)}")
        for p in blocks:
            if len(p["questions"]) != 16:
                errors.append(f"{test_id}/{p['textId']}: expected 16 questions, found {len(p['questions'])}")
            elif count_valid_draws(p["questions"]) == 0:
                errors.append(f"{test_id}/{p['textId']}: no valid 8-question draw")
    if errors:
        raise ImportError_("\n  ".join([f"{fname}:"] + errors))
    return {
        **scope,
        "provsets": [{"testId": tid, "title": blocks[0]["title"], "blocks": blocks} for tid, blocks in sets.items()],
    }


def count_valid_draws(questions):
    n = 0
    for combo in itertools.combinations(questions, 8):
        parts = [q["part"] for q in combo]
        if (parts.count("intro"), parts.count("middle"), parts.count("end")) not in ALLOWED_QUOTAS:
            continue
        groups = [q["exclusionGroup"] for q in combo if q["exclusionGroup"] not in ("", "NONE")]
        if len(groups) == len(set(groups)):
            n += 1
    return n


def convert_productive(wb, fname):
    meta = sheet_rows(wb, "Metadata")
    if len(meta) != 1:
        raise ImportError_(f"{fname}: expected exactly one Metadata row")
    meta = meta[0]
    scope = {"subject": meta["subject"], "level": meta["level"], "skill": meta["skill"], "schemaVersion": meta["schema_version"]}
    blocks = sheet_rows(wb, "Blocks")
    materials = sheet_rows(wb, "Materials")
    checklist = sheet_rows(wb, "Checklist")
    annotations = sheet_rows(wb, "Annotations")
    errors = []
    sets = {}
    for b in blocks:
        sets.setdefault(b["test_id"], {})[b["role"]] = b
    provsets = []
    for test_id in sorted(sets):
        roles = sets[test_id]
        missing = {"instruction", "checklist", "model"} - roles.keys()
        if missing:
            errors.append(f"{test_id}: missing block roles {sorted(missing)}")
            continue
        ins, chk, mod = roles["instruction"], roles["checklist"], roles["model"]
        mats = sorted((m for m in materials if m["test_id"] == test_id), key=lambda m: int(float(m["sort_order"])))
        for m in mats:
            if m["text_id"] != ins["text_id"]:
                errors.append(f"Materials row {m['_row']}: belongs to {m['text_id']}, not the instruction block")
        items = sorted((c for c in checklist if c["test_id"] == test_id), key=lambda c: int(float(c["sort_order"])))
        for c in items:
            if c["text_id"] != chk["text_id"]:
                errors.append(f"Checklist row {c['_row']}: belongs to {c['text_id']}, not the checklist block")
        anns = sorted((a for a in annotations if a["test_id"] == test_id), key=lambda a: int(float(a["sort_order"])))
        model_text = strip_leading_title(mod["content"], mod["title"])
        cursor = 0
        for a in anns:
            where = f"Annotations row {a['_row']} {test_id}/{a['text_id']}/{a['annotation_id']}"
            if a["text_id"] != mod["text_id"]:
                errors.append(f"{where}: does not belong to the model block")
            hits = model_text.count(a["anchor_text"])
            if hits != 1:
                errors.append(f"{where}: anchor occurs {hits} times in the model")
            elif model_text.index(a["anchor_text"]) < cursor:
                errors.append(f"{where}: anchor is out of reading order")
            else:
                cursor = model_text.index(a["anchor_text"])
        provsets.append({
            "testId": test_id,
            "title": ins["title"],
            "taskType": ins.get("task_type", ""),
            "instruction": {"title": ins["title"], "content": strip_leading_title(ins["content"], ins["title"])},
            "materials": [
                {
                    "id": m["source_id"],
                    "mediaType": m.get("media_type") or "text",
                    "title": m["title"],
                    "content": m["content"],
                    "mediaRef": m.get("media_ref", ""),
                    "citation": m.get("source_citation", ""),
                }
                for m in mats
            ],
            "checklist": {
                "title": chk["title"],
                "intro": strip_leading_title(chk["content"], chk["title"]),
                "items": [{"id": c["item_id"], "label": c["label"]} for c in items],
            },
            "model": {
                "title": mod["title"],
                "content": model_text,
                "audioRef": mod.get("model_audio_ref", ""),
                "annotations": [
                    {"id": a["annotation_id"], "anchor": a["anchor_text"], "label": a["label"], "explanation": a["explanation"]}
                    for a in anns
                ],
            },
        })
    if errors:
        raise ImportError_("\n  ".join([f"{fname}:"] + errors))
    return {**scope, "provsets": provsets}


def main():
    src = sys.argv[1]
    out = sys.argv[2] if len(sys.argv) > 2 else os.path.join(os.path.dirname(__file__), "..", "assets", "content")
    modules, failures = [], []
    for path in sorted(glob.glob(os.path.join(src, "*.xlsx"))):
        fname = os.path.basename(path)
        m = FILE_SCOPE.search(fname)
        if not m:
            print(f"skip {fname}: unrecognised file name")
            continue
        wb = openpyxl.load_workbook(path, read_only=True, data_only=True)
        try:
            if m["skill"] == "Reading":
                scope = {"subject": SUBJECTS[m["subject"]], "level": LEVELS[m["level"]], "skill": "reading", "schemaVersion": "reading_v1"}
                data = convert_reading(wb, scope, fname)
            else:
                data = convert_productive(wb, fname)
        except ImportError_ as e:
            failures.append(str(e))
            continue
        data["sourceFile"] = fname
        modules.append(data)
    if failures:
        print("IMPORT FAILED — no assets written:\n" + "\n".join(failures))
        sys.exit(1)
    os.makedirs(out, exist_ok=True)
    index = []
    for data in modules:
        name = f"{data['subject']}_{data['level']}_{data['skill']}.json"
        with open(os.path.join(out, name), "w", encoding="utf-8") as f:
            json.dump(data, f, ensure_ascii=False, indent=1)
        index.append({"subject": data["subject"], "level": data["level"], "skill": data["skill"], "file": name, "provsets": len(data["provsets"])})
        print(f"ok  {name:45} provsets={len(data['provsets'])}  ← {data['sourceFile']}")
    with open(os.path.join(out, "index.json"), "w", encoding="utf-8") as f:
        json.dump(index, f, ensure_ascii=False, indent=1)


if __name__ == "__main__":
    main()
