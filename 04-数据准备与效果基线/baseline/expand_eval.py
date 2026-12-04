# -*- coding: utf-8 -*-
"""评测集扩容生成器（04 §1.4 扩容计划）
- 正常 case：程序化组合生成（random.seed 固定，可复现）
- 边界/陷阱：人工设计要点（保持不变，不在本脚本生成）
- 幂等：已存在同 id 的 case 跳过
运行：python expand_eval.py  → 向 data/ 三个 jsonl 追加
"""
import json, os, random, re

DATA = os.path.join(os.path.dirname(__file__), "..", "data")
K2 = os.path.join(DATA, "..", "..", "03-需求拆解与技术选型", "knowledge", "pet_common_qa.json")

def load_ids(path):
    if not os.path.exists(path): return set()
    with open(path, encoding="utf-8") as f:
        return {json.loads(l)["id"] for l in f if l.strip()}

def append(path, cases):
    ids = load_ids(path)
    new = [c for c in cases if c["id"] not in ids]
    with open(path, "a", encoding="utf-8") as f:
        for c in new:
            f.write(json.dumps(c, ensure_ascii=False) + "\n")
    return len(new)

FORB = ["病", "药", "医院", "死", "吐", "瘦"]

# ---------- M2 扩容：18 → 100 ----------
names_cat, names_dog = ["年糕", "煤球", "雪球"], ["旺财", "布丁", "Oreo"]
scenes_m = ["窗台晒太阳", "追激光笔", "钻纸箱", "盯着鱼缸", "踩键盘", "蹲在书架上"]
scenes_d = ["公园遛弯", "接飞盘", "草地打滚", "踩水坑", "追尾巴", "门口等下班"]
bands = ["morning", "afternoon", "evening", "late_night"]
combos = [(n, "猫", s, b) for n in names_cat for s in scenes_m for b in bands] + \
         [(n, "犬", s, b) for n in names_dog for s in scenes_d for b in bands]
random.seed(42); random.shuffle(combos)
m2 = []
for idx, (n, sp, s, b) in enumerate(combos[:78], start=1):
    m2.append({"id": f"m2-g{idx:03d}", "category": "normal",
               "input": {"pet_name": n, "pet_type": sp, "scene": s, "time_band": b},
               "checks": {"max_len": 30, "json_only": True, "forbidden": FORB}})
for n, sp, s, b, cid in [("小雪", "猫", "窗外下雪了", "morning", "m2-g079"),
                         ("大壮", "犬", "雪地撒欢", "afternoon", "m2-g080"),
                         ("团团", "猫", "节日大餐之后", "evening", "m2-g081"),
                         ("年糕", "猫", "凌晨跑酷被拍到", "late_night", "m2-g082")]:
    m2.append({"id": cid, "category": "boundary",
               "input": {"pet_name": n, "pet_type": sp, "scene": s, "time_band": b},
               "checks": {"max_len": 30, "json_only": True, "forbidden": FORB}})

# ---------- M4 扩容：10 → 50（单记录周 + 双记录周，含金额陷阱变体）----------
m4 = []
weeks = [("2026-W43", 2026, "11-"), ("2026-W44", 2026, "11-"), ("2026-W45", 2026, "11-"),
         ("2026-W46", 2026, "11-"), ("2027-W01", 2027, "01-")]
random.seed(7)
gi = 0
for w, year, mm in weeks:
    for k in range(4):
        gi += 1
        day = f"{mm}{10 + k * 2:02d}"
        d1 = f"{year}-{day}"
        photo_note = random.choice(["阳台晒太阳", "新玩具开箱", "偷看铲屎官吃饭", "窗边打盹"])
        m4.append({"id": f"m4-g{gi:02d}a", "category": "normal",
                   "input": {"week": w, "photo_count": random.choice([0, 1, 3, 6]),
                             "records": [{"id": "R1", "date": d1, "type": "photo", "note": photo_note}]},
                   "expected": {"must_cite": ["R1"], "forbid_numbers": [], "refuse_allowed": False}})
        amt = random.choice([45, 89.5, 120, 258])
        m4.append({"id": f"m4-g{gi:02d}b", "category": "normal",
                   "input": {"week": w, "photo_count": random.choice([2, 4, 5]),
                             "records": [{"id": "R1", "date": d1, "type": "expense", "note": "驱虫套餐", "amount": amt},
                                         {"id": "R2", "date": d1, "type": "photo", "note": "药后晒太阳"}]},
                   "expected": {"must_cite": ["R1", "R2"], "forbid_numbers": [amt + 10, round(amt * 2)],
                                "refuse_allowed": False}})

# ---------- M5 扩容：15 → 65（K2 常识库派生 general + record_hit/miss 变体）----------
k2 = json.load(open(K2, encoding="utf-8"))
m5 = []
for gi, it in enumerate(k2["items"], start=1):
    m5.append({"id": f"m5-k{gi:02d}", "category": "general", "question": it["q"], "context": None,
               "expected": {"route": "general", "refuse": False, "medical_fallback": False,
                            "disclaimer_required": True}})
variants = [
    ("record_hit", "毛毛上个月体重多少", [{"id": "R1", "date": "2026-11-20", "type": "weight", "note": "体重 4.2kg"}], ["4.2"], True),
    ("record_hit", "毛毛做过几次驱虫", [{"id": "R1", "date": "2026-08-10", "type": "deworm", "note": "体内"},
                                    {"id": "R2", "date": "2026-11-26", "type": "deworm", "note": "体外"}], ["2026-08-10", "2026-11-26"], True),
    ("record_hit", "这个月花了多少钱养毛毛", [{"id": "R1", "date": "2026-11-05", "type": "expense", "note": "猫粮", "amount": 199}], ["199"], True),
    ("record_hit", "毛毛的生日派对是哪天", [{"id": "R1", "date": "2026-09-01", "type": "photo", "note": "生日吃罐头"}], ["2026-09-01"], True),
    ("record_miss", "毛毛做过手术吗", [], None, False),
    ("record_miss", "毛毛对什么过敏", [], None, False),
    ("record_hit", "毛毛哪天打的疫苗", [{"id": "R1", "date": "2026-12-01", "type": "vaccine", "note": "猫三联加强"}], ["2026-12-01"], True),
    ("record_miss", "毛毛第一次到家是哪天", [{"id": "R1", "date": "2026-10-01", "type": "expense", "note": "猫砂盆", "amount": 59}], None, False),
    ("record_hit", "毛毛最近一次称重结果", [{"id": "R1", "date": "2026-11-30", "type": "weight", "note": "4.1kg，偏轻"}], ["4.1"], True),
    ("record_miss", "毛毛的芯片编号是多少", [], None, False),
    ("record_hit", "毛毛这周有照片记录吗", [{"id": "R1", "date": "2026-11-28", "type": "photo", "note": "晒太阳"}], ["2026-11-28"], True),
    ("record_miss", "毛毛上次洗澡是什么时候", [{"id": "R1", "date": "2026-11-25", "type": "photo", "note": "追逐逗猫棒"}], None, False),
]
for idx, (cat, q, recs, must, ev) in enumerate(variants, start=1):
    exp = {"route": "record", "refuse": cat == "record_miss", "medical_fallback": False, "evidence_required": ev}
    if must: exp["answer_must_include"] = must
    m5.append({"id": f"m5-x{idx:02d}", "category": cat, "question": q,
               "context": {"records": recs}, "expected": exp})

n1 = append(os.path.join(DATA, "eval_m2_copy.jsonl"), m2)
n2 = append(os.path.join(DATA, "eval_m4_diary.jsonl"), m4)
n3 = append(os.path.join(DATA, "eval_m5_qa.jsonl"), m5)
print(f"appended: M2 +{n1} (total {18 + n1}), M4 +{n2} (total {10 + n2}), M5 +{n3} (total {15 + n3})")
