# 持ち物のアイコン（128x128）を作る。uv run --no-project --with pillow --with numpy python tools/make_items.py
from PIL import Image, ImageDraw
import numpy as np
OUT = "art/items/"
GOLD = (214, 170, 70, 255); DARK = (120, 85, 30, 255)

def heart_key():
    S = 4; im = Image.new("RGBA", (128*S, 128*S)); d = ImageDraw.Draw(im)
    def heart(cx, cy, r, fill):
        d.ellipse((cx-r*2, cy-r*1.6, cx, cy+r*0.4), fill=fill)
        d.ellipse((cx, cy-r*1.6, cx+r*2, cy+r*0.4), fill=fill)
        d.polygon([(cx-r*1.95, cy-r*0.4), (cx+r*1.95, cy-r*0.4), (cx, cy+r*2.0)], fill=fill)
    heart(40*S, 46*S, 15*S, DARK); heart(40*S, 46*S, 12.5*S, (240, 120, 140, 255))
    d.rounded_rectangle((36*S, 68*S, 46*S, 118*S), radius=4*S, fill=DARK)
    d.rounded_rectangle((38*S, 70*S, 44*S, 116*S), radius=3*S, fill=GOLD)
    for y in (96, 108):
        d.rectangle((44*S, y*S, 58*S, (y+7)*S), fill=DARK); d.rectangle((44*S, (y+1.5)*S, 56*S, (y+5.5)*S), fill=GOLD)
    im = im.resize((128, 128), Image.LANCZOS).rotate(-30, resample=Image.BICUBIC, center=(64, 64))
    im.save(OUT + "heart_key.png")

def door_key():
    src = Image.open("art/bg/asa_omocha.jpg").convert("RGB").crop((985, 830, 1275, 1185))
    a = np.asarray(src).astype(int)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    gold = (r > 150) & (g > 100) & (b < 120) & (r - b > 70)
    # タグ（白い紙）もいっしょに残す
    white = (a.min(axis=2) > 200)
    m = gold
    from scipy import ndimage
    lab, n = ndimage.label(ndimage.binary_dilation(m, iterations=3))
    sizes = ndimage.sum(m, lab, range(1, n + 1))
    m = m & (lab == (int(np.argmax(sizes)) + 1))
    from PIL import ImageFilter
    al = Image.fromarray((m * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(7)).filter(ImageFilter.GaussianBlur(1))
    rgba = src.copy(); rgba.putalpha(al)
    rgba = rgba.crop(rgba.getbbox()); rgba.thumbnail((120, 120), Image.LANCZOS)
    c = Image.new("RGBA", (128, 128)); c.paste(rgba, ((128 - rgba.width)//2, (128 - rgba.height)//2), rgba)
    c.save(OUT + "door_key.png")

heart_key(); door_key()
print("ok")
