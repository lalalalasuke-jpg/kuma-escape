# このゲームの音（効果音・BGM）をコードで作るスクリプト。素材は使っていない＝全部オリジナル。
# 使い方: uv run --no-project -q --with numpy python -I tools/make_sounds.py   → sfx/*.wav, bgm/*.wav
# からくり箱・アンティーク・柱時計の世界に合わせて、オルゴールとベルの音にする:
#   ・オルゴール … 金属の「くし歯」をはじく音。基本の音＋少しずれた高い音（金属っぽさ）を重ねて、すっと消える
#   ・ベル       … 整数倍からずれた音（2.76倍・5.4倍…）を重ねると「カーン」と鐘っぽくなる
#   ・曲は普通のドレミ（長調・短調）。昼の骨董市（神社）だけは、和菓子修行の和風の曲 bgm/hiru.wav をそのまま使う
# 曲を直したいときは、下の ASA / YORU / OWARI のメロディを書きかえる。
from pathlib import Path
import wave
import numpy as np

RATE = 22050
ROOT = Path(__file__).resolve().parent.parent
rng = np.random.default_rng(7)
NOTE_INDEX = {"C": -9, "D": -7, "E": -5, "F": -4, "G": -2, "A": 0, "B": 2}


def freq(name):
    """'C5' 'F#4' 'Bb3' → 周波数（A4=440Hz）"""
    base, rest = name[0], name[1:]
    shift = 0
    while rest and rest[0] in "#b":
        shift += 1 if rest[0] == "#" else -1
        rest = rest[1:]
    n = NOTE_INDEX[base] + shift + (int(rest) - 4) * 12
    return 440.0 * 2 ** (n / 12)


def save(path, s, peak=0.75):
    s = s / max(1e-9, np.abs(s).max()) * peak
    path.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes((np.clip(s, -1, 1) * 32767).astype("<i2").tobytes())
    print(path.relative_to(ROOT), f"{len(s) / RATE:.2f}s")


def t_axis(sec):
    return np.arange(int(RATE * sec)) / RATE


def fade_ends(s, a=0.002, b=0.05):
    na, nb = int(RATE * a), int(RATE * b)
    s[:na] *= np.linspace(0, 1, na)
    s[-nb:] *= np.linspace(1, 0, nb)
    return s


def mbox(f, dur=1.6, bright=1.0):
    """オルゴールの1音"""
    t = t_axis(dur)
    s = np.sin(2 * np.pi * f * t) * np.exp(-t * 2.2)
    s += 0.30 * bright * np.sin(2 * np.pi * f * 2.0 * t) * np.exp(-t * 4.5)
    s += 0.18 * bright * np.sin(2 * np.pi * f * 5.93 * t) * np.exp(-t * 14)   # くし歯の金属っぽい響き
    s += 0.08 * np.sin(2 * np.pi * f * 1.003 * t + 1.0) * np.exp(-t * 1.5)    # ほんの少しのうなり
    n = int(RATE * 0.004)
    s[:n] += rng.uniform(-1, 1, n) * 0.15 * np.linspace(1, 0, n)                # はじいた「チッ」
    return fade_ends(s)


def bell(f, dur=2.0):
    """小さなベル（カーン）"""
    t = t_axis(dur)
    s = np.zeros_like(t)
    for ratio, amp, dec in [(1, 1.0, 1.6), (2.76, 0.45, 3.0), (5.40, 0.25, 6.0), (8.93, 0.12, 9.0)]:
        s += amp * np.sin(2 * np.pi * f * ratio * t) * np.exp(-t * dec)
    return fade_ends(s)


def wood(f=900, dur=0.08, dec=60):
    """木をたたく短い音（コツッ）"""
    t = t_axis(dur)
    s = np.sin(2 * np.pi * f * t * (1 - 0.3 * t / dur)) * np.exp(-t * dec)
    n = int(RATE * 0.003)
    s[:n] += rng.uniform(-1, 1, n) * 0.4
    return fade_ends(s, 0.0005, 0.01)


def soft_bass(f, dur):
    """やわらかい低い音（伴奏の土台）"""
    t = t_axis(dur)
    s = np.sin(2 * np.pi * f * t) + 0.25 * np.sin(2 * np.pi * f * 2 * t)
    env = np.minimum(1, t / 0.03) * np.exp(-t * 1.2)
    return fade_ends(s * env)


def place(dst, src, at, vol=1.0, wrap=False):
    o = int(at * RATE)
    n = len(dst)
    end = o + len(src)
    if end <= n:
        dst[o:end] += src * vol
    else:
        k = n - o
        dst[o:] += src[:k] * vol
        if wrap:   # ループの最後からはみ出した響きは、頭に重ねる（つなぎ目が自然になる）
            rest = src[k:]
            dst[:len(rest)] += rest * vol


def seq(dst, notes, beat, maker, vol=1.0, start=0.0, wrap=True):
    """notes: [("C5", 拍), ...]。"r" は休み"""
    at = start
    for name, b in notes:
        if name != "r":
            for nm in name.split("+"):   # "C5+E5" は和音
                place(dst, maker(freq(nm)), at, vol, wrap)
        at += b * beat
    return at


# ---------------------------------------------------------------- 効果音
def make_sfx():
    S = ROOT / "sfx"
    save(S / "tap.wav", mbox(freq("G6"), 0.35, 0.6), 0.5)
    save(S / "click.wav", wood(1100, 0.07), 0.6)
    g = np.zeros(int(RATE * 1.4))
    for i, n in enumerate(["C6", "E6", "G6", "C7"]):
        place(g, mbox(freq(n), 1.0), i * 0.07)
    save(S / "good.wav", g)
    o = np.zeros(int(RATE * 1.8))
    place(o, bell(freq("G5"), 1.5), 0)
    place(o, bell(freq("C6"), 1.6), 0.13)
    save(S / "ok.wav", o)
    j = np.zeros(int(RATE * 3.2))
    for i, n in enumerate(["C5", "E5", "G5", "C6", "E6"]):
        place(j, mbox(freq(n), 2.2), i * 0.13)
    place(j, mbox(freq("G6"), 2.4), 0.78)
    place(j, bell(freq("C6"), 2.4), 0.78, 0.6)
    save(S / "jingle.wav", j)
    m = np.zeros(int(RATE * 0.9))
    place(m, mbox(freq("E4"), 0.6, 0.3), 0)
    place(m, mbox(freq("C4"), 0.7, 0.3), 0.16)
    save(S / "miss.wav", m, 0.6)
    ms = np.zeros(int(RATE * 1.2))
    place(ms, bell(freq("E6"), 0.8), 0)
    place(ms, bell(freq("C6"), 1.0), 0.15)
    save(S / "msg.wav", ms, 0.6)
    # 歯車がカチッ（ミル・ダイヤル）
    pk = np.zeros(int(RATE * 0.06))
    place(pk, wood(2200, 0.05, 90), 0)
    place(pk, wood(3300, 0.03, 120), 0.012, 0.4)
    save(S / "pick.wav", pk, 0.55)
    # ポン（開いた・見つけた）
    t = t_axis(0.35)
    p = np.sin(2 * np.pi * (520 + 300 * np.exp(-t * 25)) * t) * np.exp(-t * 12)
    p2 = np.zeros(int(RATE * 1.2))
    place(p2, fade_ends(p), 0)
    place(p2, mbox(freq("C6"), 1.0), 0.05, 0.5)
    save(S / "pon.wav", p2)
    # 木彫りを見つけた（キラキラ）
    k = np.zeros(int(RATE * 2.2))
    for i, n in enumerate(["G6", "E6", "C7", "G6", "E7"]):
        place(k, mbox(freq(n), 1.2), i * 0.09, 0.8)
    place(k, bell(freq("C7"), 1.6), 0.45, 0.4)
    save(S / "secret.wav", k)


# ---------------------------------------------------------------- 曲
def arp(chords, pattern, beat, beats_per_bar, octave_notes):
    """和音を分散和音（ポロポロ）にする。chords は小節ごとの ["C4","E4","G4"]"""
    out = []
    for ch in chords:
        for k in pattern:
            out.append((ch[k] if k < len(ch) else "r", beats_per_bar / len(pattern)))
    return out


def song(melody, chords, bpm, bars, beats, path, arp_pat, mvol=1.0, avol=0.32, bvol=0.35, mel_oct_bright=1.0):
    beat = 60 / bpm
    total = bars * beats * beat
    s = np.zeros(int(RATE * total))
    seq(s, melody, beat, lambda f: mbox(f, 1.8, mel_oct_bright), mvol)
    seq(s, arp(chords, arp_pat, beat, beats, None), beat, lambda f: mbox(f, 1.2, 0.5), avol)
    seq(s, [(c[0], beats) for c in chords], beat, lambda f: soft_bass(f / 2, beats * beat), bvol)
    save(path, s, 0.7)


# 朝・お家（明るく、軽い）。タイトルでも使う
ASA_MEL = [
    ("E5", 1), ("G5", 1), ("C6", 1), ("G5", 1),
    ("A5", 1.5), ("G5", .5), ("E5", 2),
    ("F5", 1), ("A5", 1), ("D6", 1), ("C6", 1),
    ("B5", 2), ("G5", 2),
    ("E5", 1), ("G5", 1), ("C6", 1), ("E6", 1),
    ("D6", 1.5), ("C6", .5), ("A5", 2),
    ("F5", 1), ("E5", 1), ("D5", 1), ("B4", 1),
    ("C5", 3), ("r", 1),
]
ASA_CH = [["C4", "G4", "E5"], ["F4", "C5", "A4"], ["D4", "A4", "F4"], ["G4", "D5", "B4"],
          ["C4", "G4", "E5"], ["A4", "E5", "C5"], ["D4", "A4", "G4"], ["C4", "G4", "E4"]]

# 晩・閉店後の喫茶店（ゆっくり、しっとり。3拍子）
YORU_MEL = [
    ("A4", 2), ("C5", 1), ("E5", 2), ("D5", 1), ("C5", 1), ("B4", 1), ("A4", 1), ("B4", 3),
    ("D5", 2), ("E5", 1), ("F5", 2), ("E5", 1), ("D5", 1), ("C5", 1), ("B4", 1), ("E5", 3),
    ("A5", 2), ("G5", 1), ("F5", 2), ("E5", 1), ("D5", 1), ("E5", 1), ("F5", 1), ("E5", 3),
    ("C5", 2), ("B4", 1), ("A4", 1), ("B4", 1), ("C5", 1), ("B4", 1.5), ("G#4", .5), ("B4", 1), ("A4", 3),
]
YORU_CH = [["A3", "E4", "C5"], ["A3", "E4", "C5"], ["F3", "C4", "A4"], ["E3", "B3", "G#4"],
           ["D4", "A4", "F4"], ["D4", "A4", "F4"], ["G3", "D4", "B4"], ["E3", "B3", "G#4"],
           ["F3", "C4", "A4"], ["F3", "C4", "A4"], ["D4", "A4", "F4"], ["E3", "B3", "G#4"],
           ["A3", "E4", "C5"], ["D4", "A4", "F4"], ["E3", "B3", "G#4"], ["A3", "E4", "C5"]]

# 1日のおわり（あたたかい子守歌）
OWARI_MEL = [
    ("C5", 1), ("F5", 1), ("A5", 1), ("C6", 1),
    ("Bb5", 2), ("A5", 1), ("G5", 1),
    ("A5", 1), ("F5", 1), ("D5", 1), ("F5", 1),
    ("G5", 3), ("r", 1),
    ("C5", 1), ("F5", 1), ("A5", 1), ("C6", 1),
    ("D6", 2), ("C6", 1), ("Bb5", 1),
    ("A5", 1), ("G5", 1), ("E5", 1), ("G5", 1),
    ("F5", 3), ("r", 1),
]
OWARI_CH = [["F3", "C4", "A4"], ["Bb3", "F4", "D4"], ["D4", "A4", "F4"], ["C4", "G4", "E4"],
            ["F3", "C4", "A4"], ["Bb3", "F4", "D4"], ["C4", "G4", "E4"], ["F3", "C4", "A4"]]


def make_bgm():
    B = ROOT / "bgm"
    song(ASA_MEL, ASA_CH, 104, 8, 4, B / "asa.wav", [0, 1, 2, 1, 0, 1, 2, 1])
    song(YORU_MEL, YORU_CH, 84, 16, 3, B / "yoru.wav", [0, 1, 2], mel_oct_bright=0.7, avol=0.28)
    song(OWARI_MEL, OWARI_CH, 80, 8, 4, B / "owari.wav", [0, 1, 2, 1, 0, 2, 1, 2], avol=0.26)


if __name__ == "__main__":
    make_sfx()
    make_bgm()
