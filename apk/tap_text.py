#!/usr/bin/env python3
"""uiautomator dökümünde (ui.xml) metne göre öğe bulur, merkez koordinatını "x y" olarak yazar.
Kullanım: tap_text.py "metin"   (alt dize; büyük/küçük harf ve Türkçe harfler duyarsız: ş=s, ı=i, ö=o ...)
          tap_text.py "=metin"  (tam eşleşme)"""
import re
import sys
import xml.etree.ElementTree as ET

TR = str.maketrans('çğıöşüâîû', 'cgiosuaiu')


def norm(s):
    return s.replace('İ', 'i').replace('I', 'i').lower().translate(TR).replace('̇', '')


q = norm(sys.argv[1])
exact = q.startswith('=')
if exact:
    q = q[1:]
try:
    root = ET.parse('ui.xml').getroot()
except Exception:
    print('XML_YOK')
    sys.exit(2)

best = None
for n in root.iter('node'):
    t = norm((n.get('text') or '') + '\n' + (n.get('content-desc') or '')).strip()
    ok = (q in [p.strip() for p in t.split('\n')]) if exact else (q in t)
    if not ok:
        continue
    m = re.match(r'\[(\d+),(\d+)\]\[(\d+),(\d+)\]', n.get('bounds') or '')
    if not m:
        continue
    x1, y1, x2, y2 = map(int, m.groups())
    area = (x2 - x1) * (y2 - y1)
    if area > 0 and (best is None or area < best[0]):
        best = (area, (x1 + x2) // 2, (y1 + y2) // 2)

if not best:
    print('YOK')
    sys.exit(1)
print(best[1], best[2])
