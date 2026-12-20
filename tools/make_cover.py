"""表紙の絵（Gemini）にタイトル枠を入れて、公開ページ用とタイトル画面用の画像を作る。
  docs/store/images/note-header.png / note-header_en.png … note・X の見出し（1280x670）
  docs/store/images/cover_ja.png / cover_en.png         … itch.io などの表紙（630x500）
  art/title/header.png                                  … ゲームのタイトル画面の上（note-header と同じ）
使い方（kuma-escape で）: uv run --no-project -q --with pillow python -I tools/make_cover.py"""
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "art" / "ref" / "cover_src.jpg"   # 表紙の絵（Gemini、元の大きさ）
OUT = ROOT / "docs" / "store" / "images"
FONT = "C:/Windows/Fonts/NotoSansJP-VF.ttf"
INK = (90, 70, 54)
EDGE = (160, 82, 45)
OUT.mkdir(parents=True, exist_ok=True)
AY = float(sys.argv[1]) if len(sys.argv) > 1 else 0.45   # 縦のどこを残すか


def font(size, weight):
    f = ImageFont.truetype(FONT, size)
    try:
        f.set_variation_by_axes([weight])
    except Exception:
        pass
    return f


def fit(w, h, ax=0.5, ay=0.5):
    """絵を w×h いっぱいに広げて切りとる（ax, ay: どこを残すか 0=左/上 1=右/下）"""
    im = Image.open(SRC).convert("RGB")
    s = max(w / im.width, h / im.height)
    im = im.resize((round(im.width * s), round(im.height * s)), Image.LANCZOS)
    x = round((im.width - w) * ax)
    y = round((im.height - h) * ay)
    return im.crop((x, y, x + w, y + h)).convert("RGBA")


def plate(im, lines, x, y=None, pad=35, gap=24, radius=30, border=5):
    """lines: [(文字, 大きさ, 太さ)] を、角の丸い白い枠に入れて描く"""
    ov = Image.new("RGBA", im.size)
    d = ImageDraw.Draw(ov)
    fs = [font(s, w) for _, s, w in lines]
    tw = max(d.textlength(t, font=f) for (t, _, _), f in zip(lines, fs))
    h = sum(f.size + gap for f in fs) - gap + pad * 2 + 10
    if y is None:
        y = (im.height - h) // 2
    d.rounded_rectangle((x, y, x + tw + pad * 2, y + h), radius, fill=(255, 248, 236, 238), outline=EDGE, width=border)
    yy = y + pad
    for (t, _, _), f in zip(lines, fs):
        d.text((x + pad, yy), t, font=f, fill=INK)
        yy += f.size + gap
    im.alpha_composite(ov)
    return im


ja = plate(fit(1280, 670, 0.5, AY), [("週末1本チャレンジ 7本目", 34, 500), ("くま紳士の", 76, 700), ("脱出日和", 76, 700), ("朝・昼・晩の、3つの脱出ゲーム", 32, 500)], 55).convert("RGB")
ja.save(OUT / "note-header.png")
ja.save(ROOT / "art" / "title" / "header.png")
en = plate(fit(1280, 670, 0.5, AY), [("Weekend Game Challenge #7", 32, 500), ("The Bear Gentleman's", 54, 700), ("Fine Day for Escaping", 54, 700), ("Three escape rooms: morning, noon, night", 28, 500)], 45) \
    .convert("RGB")
en.save(OUT / "note-header_en.png")
en.save(ROOT / "art" / "title" / "header_en.png")
plate(fit(630, 500, 0.62, AY), [("くま紳士の", 46, 700), ("脱出日和", 46, 700)], 18, 18, pad=20, gap=12, radius=22, border=4) \
    .convert("RGB").save(OUT / "cover_ja.png")
plate(fit(630, 500, 0.62, AY), [("The Bear Gentleman's", 32, 700), ("Fine Day for Escaping", 32, 700)], 18, 18, pad=18, gap=10, radius=22, border=4) \
    .convert("RGB").save(OUT / "cover_en.png")
print("ok")
