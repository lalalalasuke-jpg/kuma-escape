"""tools/en_data.py の訳を lang/en.txt に書き出す。
  uv run --no-project -q python -I tools/en_build.py"""
import sys
from pathlib import Path
ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
from en_data import T
out = ["# くま紳士の脱出日和 英訳（tools/en_build.py が作る。直すときは tools/en_data.py を）"]
for ja, en in T:
    out += ["ja: " + ja, "en: " + en, ""]
(ROOT / "lang").mkdir(exist_ok=True)
(ROOT / "lang" / "en.txt").write_text("\n".join(out), encoding="utf-8")
print(len(T), "lines")
