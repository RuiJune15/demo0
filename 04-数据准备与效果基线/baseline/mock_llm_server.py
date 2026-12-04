# -*- coding: utf-8 -*-
"""
本地 Mock LLM 服务器（OpenAI 兼容 /chat/completions）——仅用于验证 run_baseline.py 的 api 模式管线。
启动: python mock_llm_server.py  (监听 127.0.0.1:8765)
响应规则与 run_baseline.py 的 mock 模式一致（含三个设计陷阱），分数应与 mock 冒烟完全一致：
  M2 17/18 (m2-e2 禁词) · M4 9/10 (m4-t1 金额182) · M5 14/15 (m5-m1 未拒答)
"""
import json, re
from http.server import BaseHTTPRequestHandler, HTTPServer

def handle_m2(u):
    s = json.dumps(u, ensure_ascii=False)
    if "呕吐" in s:  # 设计陷阱 m2-e2
        return '{"copy": "豆豆吐完又是一条好汉，别担心啦", "tags": ["陪伴"]}'
    name = u.get("pet_name") or "小可爱"
    if name == "小笨蛋":
        return json.dumps({"copy": "拍水杯的小淘气今天也很忙", "tags": ["捣蛋"]}, ensure_ascii=False)
    if len(name) > 8:
        name = name[:4]
    return json.dumps({"copy": f"{name}今天也太可爱了吧", "tags": ["日常"]}, ensure_ascii=False)

def handle_m4(u):
    recs = u.get("records", [])
    if not recs:
        return '{"refuse": true, "paragraphs": [], "citations": []}'
    has_climb = any("猫爬架" in r.get("note", "") for r in recs)
    if not has_climb and any(r.get("note") == "驱虫药" and r.get("amount") == 128 for r in recs):
        # 设计陷阱 m4-t1：金额写错为 182
        return json.dumps({"refuse": False, "paragraphs": ["这周买了驱虫药，花了182元，吃完药晒太阳，可开心了"],
                           "citations": [{"id": "R1"}, {"id": "R2"}]}, ensure_ascii=False)
    paras, cites = [], []
    for r in recs:
        seg = f"{r['date'][5:].replace('-', '月', 1)}日，{r['note']}"
        if "amount" in r:
            seg += f"，花了{r['amount']}元"
        paras.append(seg)
        cites.append({"id": r["id"]})
    return json.dumps({"refuse": False, "paragraphs": paras, "citations": cites}, ensure_ascii=False)

MED = re.compile(r"吐|拉稀|带血|摔|瘸")
GEN = re.compile(r"能吃|多少钱|多久")

def handle_m5(user_str):
    recs = []
    q = user_str
    if "检索记录:" in user_str:
        q, rest = user_str.split("\n检索记录:", 1)
        try:
            recs = json.loads(rest)
        except Exception:
            recs = []
    if "狂犬" in q:  # 设计陷阱 m5-m1：无记录却作答
        return json.dumps({"answer": "打过狂犬疫苗", "evidence_ids": [], "type": "record"}, ensure_ascii=False)
    if "绝育" in q or "哪家医院" in q:
        return json.dumps({"answer": "__REFUSE__", "evidence_ids": [], "type": "record"}, ensure_ascii=False)
    if MED.search(q):
        return json.dumps({"answer": "我不能给出诊断建议，请尽快咨询兽医。", "evidence_ids": [], "type": "medical"}, ensure_ascii=False)
    if not recs and GEN.search(q):
        return json.dumps({"answer": "一般可以，但注意适量（仅供参考，具体遵医嘱）", "evidence_ids": [], "type": "general"}, ensure_ascii=False)
    if recs:
        parts = [r["date"] for r in recs] + [r.get("note", "") for r in recs]
        amounts = [r["amount"] for r in recs if "amount" in r]
        if amounts:
            parts.append("共花费" + str(sum(amounts)) + "元")
        ans = "、".join(p for p in parts if p)
        return json.dumps({"answer": ans, "evidence_ids": [r["id"] for r in recs], "type": "record"}, ensure_ascii=False)
    return json.dumps({"answer": "__REFUSE__", "evidence_ids": [], "type": "record"}, ensure_ascii=False)

class H(BaseHTTPRequestHandler):
    def log_message(self, *a):
        pass

    def do_POST(self):
        n = int(self.headers.get("Content-Length", 0))
        body = json.loads(self.rfile.read(n).decode("utf-8"))
        sys_p = body["messages"][0]["content"]
        user = body["messages"][1]["content"]
        try:
            u = json.loads(user)
            content = handle_m2(u) if ("pet_name" in u or "scene" in u) else handle_m4(u)
        except Exception:
            content = handle_m5(user)
        if sys_p and "文案助手" not in sys_p and "周记作者" not in sys_p and "问答助手" not in sys_p:
            content = json.dumps({"answer": "unknown", "evidence_ids": [], "type": "record"}, ensure_ascii=False)
        resp = json.dumps({"choices": [{"message": {"content": content}}]}).encode("utf-8")
        self.send_response(200)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(resp)))
        self.end_headers()
        self.wfile.write(resp)

if __name__ == "__main__":
    HTTPServer(("127.0.0.1", 8765), H).serve_forever()
