"""scenes/*.gd の中の日本語の文字列を、出てくる順に重複なしで一覧にする。
  uv run --no-project -q python -I tools/en_list.py            … 一覧（訳していない文に * ）
英訳は lang/en.txt（ja: / en: の2行ずつ）に書く。"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
JP = re.compile(r"[\u3040-\u30ff\u3400-\u9fff\uff01-\uff5e\u3001-\u3002\u300c-\u300d\u25b2-\u25bc\u2605]")
LIT = re.compile(r'"((?:[^"\\]|\\.)*)"')


def strings():
    seen = []
    for f in sorted((ROOT / "scenes").glob("*.gd")):
        if f.name == "tr.gd":
            continue
        for line in f.read_text(encoding="utf-8").splitlines():
            code = line.split("#")[0] if '"' not in line.split("#")[0][-1:] else line
            # コメントだけの行は飛ばす
            if line.strip().startswith("#"):
                continue
            for m in LIT.finditer(line):
                s = m.group(1)
                if JP.search(s) and s not in seen and not s.startswith("res://"):
                    seen.append(s)
    return seen


def done():
    p = ROOT / "lang" / "en.txt"
    d = {}
    if p.exists():
        ja = None
        for l in p.read_text(encoding="utf-8").splitlines():
            if l.startswith("ja: "):
                ja = l[4:]
            elif l.startswith("en: ") and ja is not None:
                d[ja] = l[4:]
                ja = None
    return d


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    d = done()
    ss = strings()
    for s in ss:
        print(("  " if s in d else "* ") + s)
    print(len(ss), "strings,", sum(1 for s in ss if s not in d), "missing", file=sys.stderr)
