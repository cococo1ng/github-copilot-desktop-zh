# -*- coding: utf-8 -*-
"""仓库自检：词典结构、正则可编译性、脚本编码、路径泄露。

用法：python scripts/validate.py
CI 与本地都用这一份，失败即退出码 1。
"""
import io
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
errors = []
warnings = []


def err(msg):
    errors.append(msg)


def warn(msg):
    warnings.append(msg)


# ---------- 1. 词典 ----------
DICT = os.path.join(ROOT, "dictionary.json")
if not os.path.isfile(DICT):
    err("缺少 dictionary.json")
    d = {}
else:
    raw = io.open(DICT, encoding="utf-8-sig").read()
    dup = []

    def hook(pairs):
        seen = set()
        for k, _v in pairs:
            if k in seen:
                dup.append(k)
            seen.add(k)
        return dict(pairs)

    try:
        d = json.loads(raw, object_pairs_hook=hook)
    except Exception as e:
        err("dictionary.json 不是合法 JSON：%s" % e)
        d = {}
    for k in dup:
        err("dictionary.json 有重复键：%r" % k)

if d:
    texts = d.get("texts")
    attrs = d.get("attrs")
    pats = d.get("textPatterns")
    apats = d.get("attrPatterns")
    whole = d.get("wholeElements", {})

    if not isinstance(texts, dict):
        err("texts 必须是对象")
        texts = {}
    if not isinstance(attrs, dict):
        err("attrs 必须是对象")
        attrs = {}
    if not isinstance(pats, list):
        err("textPatterns 必须是数组")
        pats = []
    if not isinstance(apats, list):
        err("attrPatterns 必须是数组")
        apats = []
    if not isinstance(whole, dict):
        err("wholeElements 必须是对象")

    for name, table in (("texts", texts), ("attrs", attrs)):
        for k, v in table.items():
            if not isinstance(v, str) or not v.strip():
                err("%s[%r] 的译文为空或不是字符串" % (name, k))
            if k != k.strip():
                warn("%s 的键有首尾空白：%r" % (name, k))

    for name, lst in (("textPatterns", pats), ("attrPatterns", apats)):
        for i, item in enumerate(lst):
            if not (isinstance(item, list) and len(item) in (2, 3)):
                err("%s[%d] 必须是 [正则, 替换, 标志?]" % (name, i))
                continue
            pattern, repl = item[0], item[1]
            flags = item[2] if len(item) == 3 else ""
            if not isinstance(pattern, str) or not pattern:
                err("%s[%d] 正则为空" % (name, i))
                continue
            try:
                re.compile(pattern, re.I if "i" in (flags or "") else 0)
            except re.error as e:
                err("%s[%d] 正则无法编译：%r（%s）" % (name, i, pattern[:40], e))
            if not isinstance(repl, str):
                err("%s[%d] 替换串不是字符串" % (name, i))

    print("词典统计：texts=%d  textPatterns=%d  attrs=%d  attrPatterns=%d  wholeElements=%d"
          % (len(texts), len(pats), len(attrs), len(apats), len(whole)))
    if len(texts) < 1000:
        warn("texts 少于 1000 条，是不是忘了合并词典？")

    # 翻译质量底线：译文里有中文（品牌名/键名这类英→英允许少量）
    same = [k for k, v in texts.items() if isinstance(v, str) and k.strip() == v.strip()]
    if len(same) > len(texts) * 0.15:
        err("英→英（未翻译）条目过多：%d / %d" % (len(same), len(texts)))
    elif same:
        print("英→英条目 %d 条（品牌名等，允许）" % len(same))

# ---------- 2. 脚本编码 ----------
for name in os.listdir(ROOT):
    if not name.lower().endswith((".cmd", ".bat")):
        continue
    path = os.path.join(ROOT, name)
    data = open(path, "rb").read()
    try:
        data.decode("ascii")
    except UnicodeDecodeError:
        err("%s 含非 ASCII 字符，cmd 在 OEM 代码页下会解析错乱（注释也要用英文）" % name)
    if b"\r\n" not in data:
        err("%s 用的是 LF 换行，Windows 上双击可能出错" % name)

for name in os.listdir(ROOT):
    if not name.lower().endswith(".ps1"):
        continue
    path = os.path.join(ROOT, name)
    data = open(path, "rb").read()
    if not data.startswith(b"\xef\xbb\xbf"):
        try:
            data.decode("ascii")
        except UnicodeDecodeError:
            err("%s 含非 ASCII 字符但缺少 UTF-8 BOM，PowerShell 5.1 会把中文读成乱码" % name)
    if b"\r\n" not in data and data.strip():
        warn("%s 用的是 LF 换行，Windows PowerShell 下问题不大但建议统一 CRLF" % name)

# ---------- 3. 个人信息泄露 ----------
LEAK = re.compile(
    r"(C:\\\\?Users\\\\?(?!Public|%|\\$)[A-Za-z0-9_.-]+"
    r"|/home/[a-z0-9_-]+/"
    r"|/Users/[A-Za-z0-9_.-]+/"
    r"|@gmail\.com|@qq\.com|@163\.com|@outlook\.com)",
    re.I)
SKIP_DIRS = {".git", "node_modules", "screenshots"}
for base, dirs, files in os.walk(ROOT):
    dirs[:] = [x for x in dirs if x not in SKIP_DIRS]
    for fn in files:
        if not fn.lower().endswith((".md", ".json", ".ps1", ".cmd", ".vbs", ".js", ".yml", ".yaml", ".txt")):
            continue
        p = os.path.join(base, fn)
        rel = os.path.relpath(p, ROOT)
        if rel == os.path.join("scripts", "validate.py"):
            continue
        try:
            content = io.open(p, encoding="utf-8", errors="replace").read()
        except Exception:
            continue
        for m in LEAK.finditer(content):
            warn("%s 命中可能的个人路径/邮箱：%s" % (rel, m.group(0)))

# ---------- 汇总 ----------
for w in warnings:
    print("WARN  " + w)
for e in errors:
    print("ERROR " + e)
if errors:
    print("\n校验失败：%d 个错误" % len(errors))
    sys.exit(1)
print("\n校验通过（警告 %d 条）" % len(warnings))
