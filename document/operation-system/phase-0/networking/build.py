#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Nạp lại toàn bộ .md vào index.html.

Chạy mỗi khi sửa bất kỳ file .md nào trong thư mục này:
    python3 build.py

Script chỉ thay khối dữ liệu nhúng, giữ nguyên toàn bộ CSS/JS của trang.
"""
import io, os, re, glob, json, sys

D = os.path.dirname(os.path.abspath(__file__))
os.chdir(D)

GROUPS = [
    ("Phần 0", "Khởi động", ["00"]),
    ("Phần I", "Đi theo một gói tin", ["01","02","03","04","05","06","07","08"]),
    ("Phần II", "Khi có nhiều máy", ["09","10","11","12","13"]),
    ("Phần III", "Khi hệ thống chạy thật", ["14","15","16"]),
    ("Phần IV", "Ráp lại", ["17","18"]),
]

docs, order = {}, []

def add(key, fname):
    s = io.open(fname, encoding="utf-8").read()
    h1 = re.search(r'^# (.*)$', s, re.M)
    title = h1.group(1).strip() if h1 else fname
    head = s.split("---")[0]
    t = re.search(r'\*\*Thời lượng\*\*: ([^\n·]+)', s)
    docs[key] = {
        "file": fname,
        "title": title,
        "short": re.sub(r'^Bài \d+ — ', '', title),
        "time": t.group(1).strip() if t else "",
        "lab": "duo" if "⚙️" in head else ("solo" if "💻" in head else ""),
        "md": s,
    }
    order.append(key)

add("readme", "README.md")
for f in sorted(glob.glob("[0-9]*.md")):
    add(f[:2], f)

payload = json.dumps({"docs": docs, "order": order, "groups": GROUPS},
                     ensure_ascii=False).replace("</", "<\\/")

html = io.open("index.html", encoding="utf-8").read()
new, n = re.subn(
    r'(<script type="application/json" id="payload">).*?(</script>)',
    lambda m: m.group(1) + payload + m.group(2),
    html, count=1, flags=re.S)
if n != 1:
    sys.exit("Không tìm thấy khối payload trong index.html")

io.open("index.html", "w", encoding="utf-8").write(new)
print("index.html đã cập nhật — %d tài liệu, %.0f KB"
      % (len(docs), len(new.encode("utf-8")) / 1024))
