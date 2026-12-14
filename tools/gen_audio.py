#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""余烬农场 3D · 第 6 周程序化音效与环境音乐生成器（仅依赖 Python 标准库）。

用法:
    python tools/gen_audio.py            # 生成全部
    python tools/gen_audio.py pistol     # 只生成名称包含 pistol 的文件

输出:
    assets/sounds/*.wav   单声道 22050 Hz 16bit，音效
    assets/music/*.wav    立体声 22050 Hz 16bit，环境循环与音乐

所有声音都由噪声、振荡器与滤波器离线合成，不使用任何外部素材。
循环类文件首尾做了等功率交叉淡化，游戏内由 AudioKit 打开循环播放。
"""
import math
import os
import random
import sys
import time
import wave
from array import array

SR = 22050
TAU = math.tau
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_SFX = os.path.join(ROOT, "assets", "sounds")
OUT_MUSIC = os.path.join(ROOT, "assets", "music")


# ---------------------------------------------------------------- 基础工具

def n_of(dur):
    return int(dur * SR)


def white(n, rng):
    r = rng.random
    return [r() * 2.0 - 1.0 for _ in range(n)]


def lowpass(x, cutoff):
    a = 1.0 - math.exp(-TAU * cutoff / SR)
    out = [0.0] * len(x)
    y = 0.0
    for i in range(len(x)):
        y += a * (x[i] - y)
        out[i] = y
    return out


def highpass(x, cutoff):
    lp = lowpass(x, cutoff)
    return [x[i] - lp[i] for i in range(len(x))]


def bandpass(x, lo, hi):
    return lowpass(highpass(x, lo), hi)


def resonate(x, freq, q):
    """双二阶带通谐振器：用于金属/木质/共振峰音色。"""
    w = TAU * freq / SR
    alpha = math.sin(w) / (2.0 * q)
    a0 = 1.0 + alpha
    b0 = alpha / a0
    b2 = -alpha / a0
    a1 = -2.0 * math.cos(w) / a0
    a2 = (1.0 - alpha) / a0
    out = [0.0] * len(x)
    x1 = x2 = y1 = y2 = 0.0
    for i in range(len(x)):
        xi = x[i]
        y = b0 * xi + b2 * x2 - a1 * y1 - a2 * y2
        x2 = x1
        x1 = xi
        y2 = y1
        y1 = y
        out[i] = y
    return out


def sweep(n, f0, f1, tau):
    """频率从 f0 指数滑向 f1 的正弦。"""
    out = [0.0] * n
    ph = 0.0
    for i in range(n):
        f = f1 + (f0 - f1) * math.exp(-(i / SR) / tau)
        ph += f / SR
        out[i] = math.sin(TAU * ph)
    return out


def decay(n, tau, attack=0.002):
    out = [0.0] * n
    na = max(1, int(attack * SR))
    k = 1.0 / (tau * SR)
    for i in range(n):
        e = math.exp(-i * k)
        if i < na:
            e *= i / na
        out[i] = e
    return out


def adsr(n, a, d, s, r):
    na = max(1, int(a * SR))
    nd = max(1, int(d * SR))
    nr = max(1, int(r * SR))
    ns = max(0, n - na - nd - nr)
    out = [0.0] * n
    for i in range(n):
        if i < na:
            out[i] = i / na
        elif i < na + nd:
            out[i] = 1.0 - (1.0 - s) * (i - na) / nd
        elif i < na + nd + ns:
            out[i] = s
        else:
            out[i] = s * max(0.0, 1.0 - (i - na - nd - ns) / nr)
    return out


def mix_into(dst, src, offset=0, gain=1.0):
    n = len(dst)
    for i in range(len(src)):
        j = i + offset
        if 0 <= j < n:
            dst[j] += src[i] * gain


def mul(x, env):
    return [x[i] * env[i] for i in range(min(len(x), len(env)))]


def soft_clip(x, drive=1.4):
    return [math.tanh(v * drive) for v in x]


def make_loop(x, xfade):
    """把长度 n+xf 的缓冲交叉淡化成 n 长度的无缝循环。"""
    n = len(x) - xfade
    out = x[:n]
    for i in range(xfade):
        u = (i + 0.5) / xfade
        out[i] = x[i] * math.sin(u * math.pi * 0.5) + x[n + i] * math.cos(u * math.pi * 0.5)
    return out


def _to_pcm(x, peak, fade_in, fade_out):
    n = len(x)
    m = max(1e-9, max(abs(v) for v in x))
    g = peak / m
    ni = int(fade_in * SR)
    no = int(fade_out * SR)
    out = array("h", [0] * n)
    for i in range(n):
        v = x[i] * g
        if i < ni:
            v *= i / ni
        if i >= n - no:
            v *= (n - i) / no
        if v > 1.0:
            v = 1.0
        elif v < -1.0:
            v = -1.0
        out[i] = int(v * 32767.0)
    return out


def save_mono(path, x, peak=0.9, fade_in=0.002, fade_out=0.012):
    data = _to_pcm(x, peak, fade_in, fade_out)
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())
    return len(data) / SR


def save_stereo(path, left, right, peak=0.85, loop=False):
    n = min(len(left), len(right))
    m = max(1e-9, max(max(abs(v) for v in left), max(abs(v) for v in right)))
    g = peak / m
    out = array("h", [0] * (n * 2))
    for i in range(n):
        lv = left[i] * g
        rv = right[i] * g
        out[i * 2] = int(max(-1.0, min(1.0, lv)) * 32767.0)
        out[i * 2 + 1] = int(max(-1.0, min(1.0, rv)) * 32767.0)
    with wave.open(path, "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(out.tobytes())
    return n / SR


# ---------------------------------------------------------------- 混响

def _comb(x, delay, fb, damp=0.25):
    n = len(x)
    out = [0.0] * n
    buf = [0.0] * delay
    idx = 0
    store = 0.0
    for i in range(n):
        y = buf[idx]
        store = y * (1.0 - damp) + store * damp
        buf[idx] = x[i] + store * fb
        out[i] = y
        idx += 1
        if idx >= delay:
            idx = 0
    return out


def _allpass(x, delay, g=0.5):
    n = len(x)
    out = [0.0] * n
    buf = [0.0] * delay
    idx = 0
    for i in range(n):
        b = buf[idx]
        y = -g * x[i] + b
        buf[idx] = x[i] + g * y
        out[i] = y
        idx += 1
        if idx >= delay:
            idx = 0
    return out


def reverb(x, wet=0.35, tail=1.0, offset=0):
    """Schroeder 混响：4 个并联梳状 + 2 个全通。返回与输入等长的湿信号。"""
    scale = SR / 44100.0
    acc = [0.0] * len(x)
    for d in (1557, 1617, 1491, 1422):
        c = _comb(x, int((d + offset) * scale), 0.80 + 0.04 * tail, 0.3)
        for i in range(len(x)):
            acc[i] += c[i] * 0.25
    acc = _allpass(acc, int((225 + offset) * scale), 0.5)
    acc = _allpass(acc, int((556 + offset) * scale), 0.5)
    return [v * wet for v in acc]


# ---------------------------------------------------------------- 音效

def gunshot(rng, pitch=1.0):
    n = n_of(0.62)
    crack = highpass(white(n, rng), 1800)
    body = lowpass(white(n, rng), 2400 * pitch)
    tail = lowpass(white(n, rng), 700)
    thump = sweep(n, 170 * pitch, 48, 0.035)
    out = [0.0] * n
    for i in range(n):
        t = i / SR
        out[i] = (crack[i] * math.exp(-t / 0.010)
                  + body[i] * math.exp(-t / 0.045) * 0.9
                  + thump[i] * math.exp(-t / 0.075)
                  + tail[i] * math.exp(-t / 0.20) * 0.5)
    echo = lowpass(white(n, rng), 520)
    start = int(0.09 * SR)
    for i in range(start, n):
        out[i] += echo[i] * math.exp(-(i / SR - 0.09) / 0.17) * 0.28
    return soft_clip(out, 1.5)


def metallic_click(rng, freqs, dur=0.09, tau=0.012, noise=0.4):
    n = n_of(dur)
    exc = white(n, rng)
    out = [0.0] * n
    for f, q, g in freqs:
        r = resonate(exc, f, q)
        for i in range(n):
            out[i] += r[i] * g * math.exp(-i / (tau * SR))
    nz = highpass(white(n, rng), 3000)
    for i in range(n):
        out[i] += nz[i] * noise * math.exp(-i / (0.004 * SR))
    return out


def dry_fire(rng):
    return metallic_click(rng, [(2700, 9, 1.0), (4100, 12, 0.6), (900, 5, 0.5)], 0.08, 0.010)


def reload(rng):
    n = n_of(1.35)
    out = [0.0] * n
    mix_into(out, metallic_click(rng, [(1900, 8, 1.0), (600, 4, 0.8)], 0.10, 0.014), 0)
    mix_into(out, metallic_click(rng, [(2300, 9, 1.0), (800, 5, 0.9)], 0.12, 0.016), n_of(0.48), 1.1)
    mix_into(out, metallic_click(rng, [(3200, 10, 0.9), (1500, 7, 0.7)], 0.08, 0.010), n_of(0.95))
    mix_into(out, metallic_click(rng, [(2500, 9, 1.0), (1100, 6, 0.8)], 0.10, 0.014), n_of(1.08), 1.2)
    return out


def step_dirt(rng):
    n = n_of(0.17)
    src = lowpass(white(n, rng), 420 + rng.random() * 180)
    thud = sweep(n, 110, 58, 0.02)
    grit = highpass(white(n, rng), 2200)
    out = [0.0] * n
    for i in range(n):
        t = i / SR
        out[i] = (src[i] * math.exp(-t / 0.036) * 2.2
                  + thud[i] * math.exp(-t / 0.03) * 0.5
                  + grit[i] * math.exp(-t / 0.014) * 0.10)
    return out


def step_hard(rng):
    n = n_of(0.14)
    src = bandpass(white(n, rng), 500, 1900)
    thud = sweep(n, 150, 78, 0.015)
    tick = resonate(white(n, rng), 2300 + rng.random() * 900, 6)
    out = [0.0] * n
    for i in range(n):
        t = i / SR
        out[i] = (src[i] * math.exp(-t / 0.020) * 1.6
                  + thud[i] * math.exp(-t / 0.022) * 0.7
                  + tick[i] * math.exp(-t / 0.008) * 0.6)
    return out


def voice(rng, dur, f0_a, f0_b, formants, rough=0.5, breath=0.15, env=None):
    """类人声：带抖动的锯齿波 + 声门颤动 + 共振峰 + 气声。"""
    n = n_of(dur)
    phase = 0.0
    src = [0.0] * n
    for i in range(n):
        t = i / SR
        u = i / n
        f0 = f0_a + (f0_b - f0_a) * u
        f0 *= 1.0 + 0.03 * math.sin(TAU * 5.3 * t + 1.0) + rough * 0.05 * (rng.random() * 2.0 - 1.0)
        phase += f0 / SR
        saw = 2.0 * (phase % 1.0) - 1.0
        fry = 1.0 - rough * 0.6 * (0.5 + 0.5 * math.sin(TAU * 31.0 * t + 3.0 * math.sin(TAU * 1.7 * t)))
        src[i] = saw * fry
    out = [0.0] * n
    for f, q, g in formants:
        r = resonate(src, f, q)
        for i in range(n):
            out[i] += r[i] * g
    br = bandpass(white(n, rng), 1200, 4500)
    for i in range(n):
        out[i] += br[i] * breath
    e = env if env is not None else adsr(n, 0.08, 0.1, 0.8, 0.3)
    return mul(out, e)


def zombie_groan(rng, base=78.0):
    dur = 0.9 + rng.random() * 0.6
    f = base * (0.9 + rng.random() * 0.25)
    return voice(rng, dur, f * 1.1, f * (0.75 + rng.random() * 0.15),
                 [(420, 5, 1.0), (980, 7, 0.6), (2300, 9, 0.15)], rough=0.75, breath=0.22)


def zombie_attack(rng):
    dur = 0.45 + rng.random() * 0.2
    f = 105.0 * (0.9 + rng.random() * 0.3)
    return voice(rng, dur, f, f * 1.35, [(650, 5, 1.0), (1300, 6, 0.8), (2700, 8, 0.3)],
                 rough=0.85, breath=0.35, env=adsr(n_of(dur), 0.03, 0.08, 0.7, 0.15))


def zombie_death(rng):
    dur = 1.0 + rng.random() * 0.4
    f = 95.0 * (0.9 + rng.random() * 0.2)
    n = n_of(dur)
    env = [0.0] * n
    for i in range(n):
        u = i / n
        env[i] = min(1.0, u / 0.05) * (1.0 - u) ** 1.5
        env[i] *= 0.7 + 0.3 * math.sin(TAU * (9.0 - 6.0 * u) * (i / SR))
    return voice(rng, dur, f, f * 0.5, [(380, 5, 1.0), (820, 6, 0.6), (1900, 8, 0.2)],
                 rough=0.9, breath=0.3, env=env)


def zombie_scream(rng):
    dur = 1.3
    n = n_of(dur)
    out = [0.0] * n
    ph = 0.0
    for i in range(n):
        t = i / SR
        u = i / n
        f = 620.0 + 480.0 * math.sin(math.pi * u) + 40.0 * math.sin(TAU * 11.0 * t)
        ph += f / SR
        saw = 2.0 * (ph % 1.0) - 1.0
        out[i] = saw * (0.6 + 0.4 * math.sin(TAU * 27.0 * t))
    out = resonate(out, 1100, 3)
    out2 = resonate(out, 2600, 5)
    nz = bandpass(white(n, rng), 1800, 5200)
    env = adsr(n, 0.05, 0.1, 0.85, 0.3)
    for i in range(n):
        out[i] = (out[i] + out2[i] * 0.7 + nz[i] * 0.25) * env[i]
    return out


def zombie_spit(rng):
    n = n_of(0.4)
    src = bandpass(white(n, rng), 900, 3800)
    out = [0.0] * n
    for i in range(n):
        t = i / SR
        am = 0.5 + 0.5 * math.sin(TAU * 38.0 * t + 4.0 * math.sin(TAU * 7.0 * t))
        out[i] = src[i] * am * math.exp(-t / 0.11)
    gurgle = sweep(n, 260, 110, 0.08)
    for i in range(n):
        out[i] += gurgle[i] * math.exp(-(i / SR) / 0.09) * 0.5
    return out


def hit_flesh(rng):
    n = n_of(0.22)
    thud = lowpass(white(n, rng), 900)
    wet = bandpass(white(n, rng), 1500, 3600)
    low = sweep(n, 120, 62, 0.02)
    out = [0.0] * n
    for i in range(n):
        t = i / SR
        am = 0.5 + 0.5 * math.sin(TAU * 45.0 * t)
        out[i] = (thud[i] * math.exp(-t / 0.035) * 1.8
                  + wet[i] * am * math.exp(-t / 0.05) * 0.7
                  + low[i] * math.exp(-t / 0.04) * 0.7)
    return out


def impact(rng, kind):
    if kind == "dirt":
        n = n_of(0.2)
        src = lowpass(white(n, rng), 1300)
        thud = sweep(n, 130, 70, 0.02)
        return [src[i] * math.exp(-(i / SR) / 0.03) * 1.5 + thud[i] * math.exp(-(i / SR) / 0.03) * 0.6
                for i in range(n)]
    if kind == "metal":
        return metallic_click(rng, [(1250, 14, 1.0), (2900, 18, 0.8), (4700, 20, 0.5), (640, 6, 0.5)],
                              0.22, 0.045, noise=0.5)
    # wood
    n = n_of(0.18)
    src = lowpass(white(n, rng), 1800)
    out = [0.0] * n
    for f, q, g in ((410, 5, 1.0), (930, 6, 0.7)):
        r = resonate(src, f, q)
        for i in range(n):
            out[i] += r[i] * g * math.exp(-(i / SR) / 0.035)
    for i in range(n):
        out[i] += src[i] * math.exp(-(i / SR) / 0.012) * 0.5
    return out


def pickup(rng):
    n = n_of(0.22)
    out = [0.0] * n
    for k, (f, t0) in enumerate(((660.0, 0.0), (880.0, 0.07))):
        s = n_of(0.11)
        seg = [math.sin(TAU * f * (i / SR)) * math.exp(-(i / SR) / 0.03) * min(1.0, i / 60.0) for i in range(s)]
        mix_into(out, seg, n_of(t0), 0.8)
    mix_into(out, metallic_click(rng, [(3000, 8, 0.4)], 0.04, 0.006), 0, 0.5)
    return out


def ui_click(rng):
    n = n_of(0.05)
    return [math.sin(TAU * 1250.0 * (i / SR)) * math.exp(-(i / SR) / 0.010) * min(1.0, i / 30.0)
            for i in range(n)]


def ui_open(rng):
    n = n_of(0.16)
    return [math.sin(TAU * (300.0 + 320.0 * (i / n)) * (i / SR)) * math.sin(math.pi * i / n) * 0.8
            for i in range(n)]


def ui_close(rng):
    n = n_of(0.14)
    return [math.sin(TAU * (620.0 - 320.0 * (i / n)) * (i / SR)) * math.sin(math.pi * i / n) * 0.8
            for i in range(n)]


def hammer_tap(rng, f=900.0):
    n = n_of(0.12)
    src = lowpass(white(n, rng), 2600)
    out = [0.0] * n
    for ff, q, g in ((f, 6, 1.0), (f * 2.3, 8, 0.5), (240.0, 4, 0.6)):
        r = resonate(src, ff, q)
        for i in range(n):
            out[i] += r[i] * g * math.exp(-(i / SR) / 0.022)
    return out


def craft(rng):
    n = n_of(0.8)
    out = [0.0] * n
    for k, t0 in enumerate((0.0, 0.22, 0.46)):
        mix_into(out, hammer_tap(rng, 820.0 + 90.0 * k), n_of(t0), 0.9)
    return out


def eat(rng):
    n = n_of(0.75)
    out = [0.0] * n
    for t0 in (0.0, 0.22, 0.47):
        s = n_of(0.16)
        src = bandpass(white(n, rng), 700, 3200)[:s]
        seg = [src[i] * (0.5 + 0.5 * math.sin(TAU * 62.0 * (i / SR))) * math.exp(-(i / SR) / 0.045)
               for i in range(s)]
        mix_into(out, seg, n_of(t0), 1.0)
    return out


def drink(rng):
    n = n_of(0.95)
    out = [0.0] * n
    for t0 in (0.0, 0.3, 0.6):
        s = n_of(0.2)
        g = sweep(s, 330.0, 170.0, 0.05)
        seg = [g[i] * math.sin(math.pi * i / s) for i in range(s)]
        mix_into(out, seg, n_of(t0), 0.9)
    return out


def build_place(rng):
    n = n_of(0.3)
    src = lowpass(white(n, rng), 1500)
    out = [0.0] * n
    for f, q, g in ((170, 4, 1.0), (430, 5, 0.8), (880, 7, 0.3)):
        r = resonate(src, f, q)
        for i in range(n):
            out[i] += r[i] * g * math.exp(-(i / SR) / 0.06)
    for i in range(n):
        out[i] += src[i] * math.exp(-(i / SR) / 0.015) * 0.6
    return out


def build_hit(rng):
    n = n_of(0.28)
    src = bandpass(white(n, rng), 300, 4200)
    out = [0.0] * n
    for f, q, g in ((300, 5, 1.0), (720, 6, 0.8), (1900, 9, 0.4)):
        r = resonate(src, f, q)
        for i in range(n):
            out[i] += r[i] * g * math.exp(-(i / SR) / 0.04)
    for i in range(n):
        out[i] += src[i] * math.exp(-(i / SR) / 0.03) * 0.9
    return out


def engine_tone(dur, base):
    """整数倍基频的谐波堆叠（周期 1 秒，可无缝循环）。"""
    n = n_of(dur)
    out = [0.0] * n
    for k in range(1, 9):
        f = base * k
        amp = 1.0 / k
        ph = (k * 0.37) % 1.0
        for i in range(n):
            out[i] += math.sin(TAU * (f * (i / SR) + ph)) * amp
    return out


def engine_loop(rng):
    n = n_of(1.0)
    tone = engine_tone(1.0, 30.0)
    lump = [1.0 + 0.35 * math.sin(TAU * 15.0 * (i / SR)) + 0.2 * math.sin(TAU * 7.0 * (i / SR)) for i in range(n)]
    nz = lowpass(white(n + n_of(0.2), rng), 450)
    nz = make_loop(nz, n_of(0.2))
    return [tone[i] * lump[i] * 0.7 + nz[i] * 1.6 for i in range(n)]


def engine_start(rng):
    n = n_of(1.3)
    out = [0.0] * n
    crank_n = n_of(0.6)
    whine = [math.sin(TAU * (520.0 + 90.0 * math.sin(TAU * 9.0 * (i / SR))) * (i / SR)) for i in range(crank_n)]
    chug = bandpass(white(crank_n, rng), 150, 900)
    for i in range(crank_n):
        am = 0.5 + 0.5 * math.sin(TAU * 9.0 * (i / SR))
        out[i] += (chug[i] * am * 1.4 + whine[i] * 0.25) * min(1.0, i / 200.0)
    idle = engine_tone(0.7, 30.0)
    for i in range(len(idle)):
        t = i / SR
        j = crank_n + i
        out[j] += idle[i] * min(1.0, t / 0.12) * (1.0 - t / 0.7 * 0.2) * 0.8
    return out


def engine_stall(rng):
    n = n_of(0.95)
    out = [0.0] * n
    ph = 0.0
    for i in range(n):
        u = i / n
        f = 95.0 * (1.0 - u) + 18.0
        ph += f / SR
        v = 0.0
        for k in range(1, 6):
            v += math.sin(TAU * ph * k) / k
        out[i] = v * (1.0 - u) ** 0.7
    mix_into(out, metallic_click(rng, [(420, 5, 1.0), (1100, 8, 0.5)], 0.15, 0.03), n_of(0.62), 0.8)
    return out


def crash(rng):
    n = n_of(0.7)
    out = [0.0] * n
    src = bandpass(white(n, rng), 120, 5200)
    for i in range(n):
        t = i / SR
        out[i] = src[i] * (math.exp(-t / 0.05) + 0.5 * math.exp(-t / 0.22))
    for f, q, g in ((310, 6, 0.8), (760, 8, 0.6), (1450, 10, 0.5), (2600, 12, 0.3)):
        r = resonate(src, f * (0.9 + rng.random() * 0.2), q)
        for i in range(n):
            out[i] += r[i] * g * math.exp(-(i / SR) / 0.12)
    thud = sweep(n, 120, 45, 0.04)
    for i in range(n):
        out[i] += thud[i] * math.exp(-(i / SR) / 0.08) * 0.9
    return soft_clip(out, 1.3)


def door(rng):
    n = n_of(0.3)
    thud = sweep(n, 140, 62, 0.03)
    out = [thud[i] * math.exp(-(i / SR) / 0.05) for i in range(n)]
    mix_into(out, metallic_click(rng, [(1500, 8, 0.6), (2900, 10, 0.3)], 0.07, 0.012), n_of(0.03), 0.6)
    return out


def thunder(rng):
    dur = 4.2 + rng.random() * 1.2
    n = n_of(dur)
    crack = highpass(white(n, rng), 800)
    rumble = lowpass(white(n, rng), 105)
    mid = lowpass(white(n, rng), 260)
    amp = [0.0] * n
    for _ in range(6):
        t0 = rng.random() * 1.6
        tau = 0.45 + rng.random() * 0.9
        a = 0.4 + rng.random() * 0.6
        i0 = int(t0 * SR)
        k = 1.0 / (tau * SR)
        for i in range(i0, n):
            amp[i] += a * math.exp(-(i - i0) * k)
    out = [0.0] * n
    for i in range(n):
        t = i / SR
        c = crack[i] * math.exp(-t / 0.09) * 0.5 if t < 0.6 else 0.0
        out[i] = c + (rumble[i] * 6.0 + mid[i] * 1.6) * amp[i] * 0.35
    fade = n_of(0.6)
    for i in range(fade):
        out[n - 1 - i] *= i / fade
    return out


def heartbeat(rng):
    n = n_of(0.75)
    out = [0.0] * n
    for t0, g in ((0.0, 1.0), (0.3, 0.75)):
        s = n_of(0.3)
        th = sweep(s, 78, 44, 0.03)
        seg = [th[i] * math.exp(-(i / SR) / 0.07) * min(1.0, i / 80.0) for i in range(s)]
        mix_into(out, seg, n_of(t0), g)
    return out


def radio_static_loop(rng):
    xf = n_of(0.3)
    n = n_of(2.0)
    src = bandpass(white(n + xf, rng), 600, 3600)
    out = [0.0] * (n + xf)
    for i in range(n + xf):
        t = i / SR
        am = 0.75 + 0.25 * math.sin(TAU * 3.1 * t + 2.0 * math.sin(TAU * 0.7 * t))
        out[i] = src[i] * am + 0.08 * math.sin(TAU * 1000.0 * t)
    for _ in range(14):
        i0 = rng.randrange(0, n + xf - 400)
        for i in range(300):
            out[i0 + i] += (rng.random() * 2 - 1) * math.exp(-i / 40.0) * 0.8
    return make_loop(out, xf)


def radio_beep(rng):
    n = n_of(0.9)
    out = [0.0] * n
    for t0 in (0.0, 0.22, 0.44):
        s = n_of(0.13)
        seg = [math.sin(TAU * 1000.0 * (i / SR)) * min(1.0, i / 80.0, (s - i) / 80.0) for i in range(s)]
        mix_into(out, seg, n_of(t0))
    return out


def radio_voice(rng):
    dur = 2.6
    n = n_of(dur)
    env = [0.0] * n
    t = 0.05
    while t < dur - 0.2:
        length = 0.09 + rng.random() * 0.16
        i0 = int(t * SR)
        i1 = min(n, int((t + length) * SR))
        for i in range(i0, i1):
            env[i] = math.sin(math.pi * (i - i0) / max(1, i1 - i0))
        t += length + 0.03 + rng.random() * 0.09
    v = voice(rng, dur, 150.0, 135.0, [(700, 6, 1.0), (1500, 8, 0.7), (2500, 9, 0.3)],
              rough=0.2, breath=0.2, env=env)
    v = bandpass(v, 500, 2600)
    st = bandpass(white(n, rng), 600, 3600)
    return [v[i] * 2.0 + st[i] * 0.25 for i in range(n)]


def lightning_zap(rng):
    n = n_of(0.5)
    src = highpass(white(n, rng), 2000)
    out = [0.0] * n
    gate = 1.0
    for i in range(n):
        t = i / SR
        if rng.random() < 0.02:
            gate = rng.random()
        out[i] = src[i] * gate * math.exp(-t / 0.12)
    z = sweep(n, 2600, 220, 0.07)
    for i in range(n):
        out[i] += z[i] * math.exp(-(i / SR) / 0.10) * 0.6
    return soft_clip(out, 1.3)


def horde_horn(rng):
    dur = 3.2
    n = n_of(dur)
    out = [0.0] * n
    for f, g in ((146.8, 1.0), (147.9, 0.8), (220.0, 0.6), (221.4, 0.5)):
        ph = 0.0
        for i in range(n):
            t = i / SR
            ff = f * (1.0 + 0.006 * math.sin(TAU * 4.6 * t))
            ph += ff / SR
            out[i] += (2.0 * (ph % 1.0) - 1.0) * g
    out = lowpass(lowpass(out, 520), 700)
    env = adsr(n, 0.6, 0.3, 0.85, 0.9)
    out = mul(out, env)
    wet = reverb(out, wet=0.5, tail=1.2)
    return [out[i] + wet[i] for i in range(n)]


def perk_select(rng):
    n = n_of(2.2)
    out = [0.0] * n
    for f, g, tau in ((392.0, 1.0, 0.7), (392.9, 0.7, 0.7), (587.3, 0.6, 0.5),
                      (1082.0, 0.25, 0.25), (2117.0, 0.12, 0.12)):
        for i in range(n):
            t = i / SR
            out[i] += math.sin(TAU * f * t) * g * math.exp(-t / tau) * min(1.0, i / 100.0)
    return out


def hurt(rng):
    dur = 0.26
    f = 150.0 * (0.9 + rng.random() * 0.2)
    v = voice(rng, dur, f, f * 0.72, [(720, 5, 1.0), (1250, 7, 0.7)], rough=0.4, breath=0.3,
              env=adsr(n_of(dur), 0.015, 0.05, 0.6, 0.12))
    n = len(v)
    thud = sweep(n, 110, 60, 0.02)
    return [v[i] + thud[i] * math.exp(-(i / SR) / 0.04) * 0.6 for i in range(n)]


def fire_loop(rng):
    xf = n_of(0.4)
    n = n_of(3.0)
    total = n + xf
    roar = lowpass(white(total, rng), 320)
    out = [0.0] * total
    for i in range(total):
        t = i / SR
        out[i] = roar[i] * 3.0 * (0.7 + 0.3 * math.sin(TAU * 0.9 * t + 2.0 * math.sin(TAU * 0.23 * t)))
    src = bandpass(white(total, rng), 1500, 5200)
    for _ in range(55):
        i0 = rng.randrange(0, total - 600)
        amp = 0.4 + rng.random() * 1.0
        for i in range(500):
            out[i0 + i] += src[i0 + i] * amp * math.exp(-i / 60.0)
    return make_loop(out, xf)


# ---------------------------------------------------------------- 环境循环与音乐

def amb_wind(rng):
    xf = n_of(1.5)
    n = n_of(10.0)
    total = n + xf
    chans = []
    for ch in range(2):
        low = lowpass(white(total, rng), 380)
        mid = bandpass(white(total, rng), 500, 1400)
        hiss = highpass(white(total, rng), 2600)
        out = [0.0] * total
        p1, p2, p3 = rng.random() * TAU, rng.random() * TAU, rng.random() * TAU
        f1, f2, f3 = 0.11 + rng.random() * 0.05, 0.23 + rng.random() * 0.07, 0.31 + rng.random() * 0.09
        for i in range(total):
            t = i / SR
            a1 = 0.6 + 0.4 * math.sin(TAU * f1 * t + p1)
            a2 = 0.5 + 0.5 * math.sin(TAU * f2 * t + p2) * math.sin(TAU * 0.07 * t + p3)
            a3 = max(0.0, math.sin(TAU * f3 * t + p3)) ** 2
            out[i] = low[i] * 2.6 * a1 + mid[i] * 1.1 * a2 + hiss[i] * 0.10 * a3
        chans.append(make_loop(out, xf))
    return chans[0], chans[1]


def amb_rain(rng):
    xf = n_of(1.0)
    n = n_of(6.0)
    total = n + xf
    chans = []
    for ch in range(2):
        dense = bandpass(white(total, rng), 900, 7500)
        rumble = lowpass(white(total, rng), 170)
        out = [dense[i] * 0.8 + rumble[i] * 2.2 for i in range(total)]
        chans.append(out)
    # 雨滴：随机短促的带通脉冲，左右随机
    for _ in range(260):
        i0 = rng.randrange(0, total - 500)
        f = 1800 + rng.random() * 3600
        amp = 0.15 + rng.random() * 0.45
        pan = rng.random()
        length = 180 + rng.randrange(0, 200)
        for i in range(length):
            v = math.sin(TAU * f * (i / SR)) * amp * math.exp(-i / (length * 0.25))
            chans[0][i0 + i] += v * (1.0 - pan)
            chans[1][i0 + i] += v * pan
    return make_loop(chans[0], xf), make_loop(chans[1], xf)


def amb_night(rng):
    xf = n_of(1.5)
    n = n_of(12.0)
    total = n + xf
    left = [0.0] * total
    right = [0.0] * total
    # 低频持续音
    for i in range(total):
        t = i / SR
        trem = 0.6 + 0.4 * math.sin(TAU * 0.13 * t)
        v = (math.sin(TAU * 55.0 * t) + 0.5 * math.sin(TAU * 82.4 * t)) * trem * 0.18
        left[i] += v
        right[i] += v
    # 虫鸣：三只不同音高与方位的"蟋蟀"
    for f, pan, period, phase in ((4300.0, 0.2, 0.93, 0.0), (4750.0, 0.8, 1.27, 0.4), (3900.0, 0.5, 1.71, 0.9)):
        t = phase
        while t < total / SR - 0.3:
            for pulse in range(3):
                i0 = int((t + pulse * 0.055) * SR)
                s = n_of(0.035)
                for i in range(s):
                    if i0 + i >= total:
                        break
                    v = math.sin(TAU * f * (i / SR)) * math.sin(math.pi * i / s) * 0.12
                    left[i0 + i] += v * (1.0 - pan)
                    right[i0 + i] += v * pan
            t += period * (0.85 + rng.random() * 0.3)
    # 远处偶尔的金属吱呀
    for _ in range(3):
        i0 = rng.randrange(n_of(1.0), total - n_of(1.5))
        s = n_of(1.1)
        src = white(s, rng)
        creak = resonate(src, 310 + rng.random() * 120, 14)
        for i in range(s):
            u = i / s
            v = creak[i] * math.sin(math.pi * u) ** 2 * 1.4
            left[i0 + i] += v * 0.5
            right[i0 + i] += v * 0.5
    return make_loop(left, xf), make_loop(right, xf)


_WAVE = [math.sin(TAU * i / 4096.0) + 0.30 * math.sin(2 * TAU * i / 4096.0)
         + 0.12 * math.sin(3 * TAU * i / 4096.0) for i in range(4096)]


def pad_note(left, right, start, dur, freq, amp, rng, fade=3.0):
    n0 = int(start * SR)
    n = int(dur * SR)
    det = 2.0 ** (rng.uniform(-7.0, 7.0) / 1200.0)
    f1 = freq * det / SR
    f2 = freq / det / SR
    p1 = rng.random()
    p2 = rng.random()
    trem_f = rng.uniform(0.07, 0.19)
    trem_p = rng.random() * TAU
    pan = rng.uniform(-0.6, 0.6)
    gl = math.cos((pan + 1.0) * math.pi / 4.0) * amp
    gr = math.sin((pan + 1.0) * math.pi / 4.0) * amp
    w1 = 1.0 / 4096.0
    total = len(left)
    for i in range(n):
        j = n0 + i
        if j >= total:
            break
        t = i / SR
        env = min(1.0, t / fade, (dur - t) / fade)
        if env <= 0.0:
            p1 += f1
            p2 += f2
            if p1 >= 1.0:
                p1 -= 1.0
            if p2 >= 1.0:
                p2 -= 1.0
            continue
        v = env * (0.75 + 0.25 * math.sin(TAU * trem_f * t + trem_p))
        left[j] += _WAVE[int(p1 * 4096.0) & 4095] * v * gl
        right[j] += _WAVE[int(p2 * 4096.0) & 4095] * v * gr
        p1 += f1
        p2 += f2
        if p1 >= 1.0:
            p1 -= 1.0
        if p2 >= 1.0:
            p2 -= 1.0


def pluck(freq, dur, rng, bright=0.5, damp=0.9965):
    """Karplus–Strong 拨弦。"""
    n = int(dur * SR)
    period = max(2, int(SR / freq))
    buf = [rng.random() * 2.0 - 1.0 for _ in range(period)]
    # 预滤波：让起音更暗更像旧吉他
    for _ in range(2):
        buf = [0.5 * (buf[i] + buf[(i + 1) % period]) for i in range(period)]
    out = [0.0] * n
    idx = 0
    for i in range(n):
        cur = buf[idx]
        nxt = buf[(idx + 1) % period]
        out[i] = cur
        buf[idx] = damp * ((1.0 - bright) * cur + bright * nxt) * 1.0
        idx += 1
        if idx >= period:
            idx = 0
    fade = min(n, n_of(0.4))
    for i in range(fade):
        out[n - 1 - i] *= i / fade
    return out


def music_lonely(rng):
    """DayZ 式孤寂环境：缓慢的和弦垫底 + 稀疏的旧吉他拨弦 + 低频持续音。"""
    xf = n_of(4.0)
    n = n_of(64.0)
    total = n + xf
    left = [0.0] * total
    right = [0.0] * total
    chords = [
        (73.42, 110.00, 146.83, 174.61),   # Dm
        (58.27, 87.31, 116.54, 146.83),    # Bb
        (49.00, 73.42, 98.00, 116.54),     # Gm
        (55.00, 82.41, 110.00, 138.59),    # A
    ]
    seg = 16.0
    for k, chord in enumerate(chords):
        for f in chord:
            pad_note(left, right, k * seg, seg + 3.0, f, 0.16, rng)
    # 垫底低通，让音色更闷更远
    left = lowpass(left, 950)
    right = lowpass(right, 950)
    # 低频持续音
    for i in range(total):
        t = i / SR
        v = math.sin(TAU * 36.71 * t) * 0.22 * (0.7 + 0.3 * math.sin(TAU * 0.05 * t))
        left[i] += v
        right[i] += v
    # 拨弦旋律：按当前和弦挑选和弦音，偶尔加一个下方三度
    scale = {
        0: [293.66, 349.23, 440.00, 587.33, 220.00],
        1: [233.08, 293.66, 349.23, 466.16, 440.00],
        2: [196.00, 233.08, 293.66, 392.00, 466.16],
        3: [220.00, 277.18, 329.63, 440.00, 554.37],
    }
    dry_l = [0.0] * total
    dry_r = [0.0] * total
    t = 2.5
    while t < 60.0:
        chord_idx = min(3, int(t / seg))
        notes = scale[chord_idx]
        f = notes[rng.randrange(len(notes))]
        pan = rng.uniform(0.15, 0.85)
        g = 0.20 + rng.random() * 0.14
        p = pluck(f, 5.0, rng, bright=0.5, damp=0.9972)
        i0 = int(t * SR)
        for i in range(len(p)):
            j = i0 + i
            if j >= total:
                break
            dry_l[j] += p[i] * g * (1.0 - pan)
            dry_r[j] += p[i] * g * pan
        if rng.random() < 0.35:
            p2 = pluck(f * 0.794, 4.5, rng, bright=0.5, damp=0.9970)
            i1 = int((t + 0.62) * SR)
            for i in range(len(p2)):
                j = i1 + i
                if j >= total:
                    break
                dry_l[j] += p2[i] * g * 0.7 * pan
                dry_r[j] += p2[i] * g * 0.7 * (1.0 - pan)
        t += 3.4 + rng.random() * 2.8
    wet_l = reverb(dry_l, wet=0.55, tail=1.3)
    wet_r = reverb(dry_r, wet=0.55, tail=1.3, offset=23)
    for i in range(total):
        left[i] += dry_l[i] + wet_l[i]
        right[i] += dry_r[i] + wet_r[i]
    # 风噪底
    for ch in (left, right):
        nz = lowpass(white(total, rng), 480)
        for i in range(total):
            t = i / SR
            ch[i] += nz[i] * 0.55 * (0.6 + 0.4 * math.sin(TAU * 0.09 * t + 1.3))
    return make_loop(left, xf), make_loop(right, xf)


def music_tension(rng):
    """尸潮/紧张：低频脉动 + 不协和音簇 + 远雷式低鼓。"""
    xf = n_of(2.0)
    n = n_of(32.0)
    total = n + xf
    left = [0.0] * total
    right = [0.0] * total
    for f, g in ((36.71, 0.34), (73.42, 0.22)):
        p1 = 0.0
        p2 = 0.37
        f1 = f * 1.004 / SR
        f2 = f * 0.996 / SR
        for i in range(total):
            t = i / SR
            beat = (t * 1.15) % 1.0
            pulse = 0.45 + 0.55 * math.exp(-beat / 0.16) + 0.35 * math.exp(-max(0.0, beat - 0.22) / 0.14) * (1.0 if beat > 0.22 else 0.0)
            v = g * pulse
            left[i] += _WAVE[int(p1 * 4096.0) & 4095] * v
            right[i] += _WAVE[int(p2 * 4096.0) & 4095] * v
            p1 += f1
            p2 += f2
            if p1 >= 1.0:
                p1 -= 1.0
            if p2 >= 1.0:
                p2 -= 1.0
    # 不协和音簇：缓慢起伏
    for f, ph in ((155.56, 0.0), (220.0, 1.3), (233.08, 2.1), (311.13, 0.7)):
        pad_note(left, right, 0.0, total / SR, f, 0.075, rng, fade=2.0)
    left = lowpass(left, 1200)
    right = lowpass(right, 1200)
    # 低鼓
    boom_l = [0.0] * total
    boom_r = [0.0] * total
    for t0 in (0.5, 8.5, 16.5, 24.5):
        s = n_of(1.6)
        th = sweep(s, 82.0, 34.0, 0.09)
        nz = lowpass(white(s, rng), 220)
        i0 = int(t0 * SR)
        for i in range(s):
            j = i0 + i
            if j >= total:
                break
            tt = i / SR
            v = (th[i] * math.exp(-tt / 0.5) + nz[i] * 2.0 * math.exp(-tt / 0.25)) * 0.55
            boom_l[j] += v
            boom_r[j] += v
    wet_l = reverb(boom_l, wet=0.6, tail=1.4)
    wet_r = reverb(boom_r, wet=0.6, tail=1.4, offset=31)
    # 高频细啸
    for i in range(total):
        t = i / SR
        swell = max(0.0, math.sin(TAU * t / 16.0 - 1.2)) ** 3
        v = (math.sin(TAU * 1975.5 * t) + math.sin(TAU * 2093.0 * t)) * 0.012 * swell
        left[i] += v
        right[i] += v
    for i in range(total):
        left[i] += boom_l[i] + wet_l[i]
        right[i] += boom_r[i] + wet_r[i]
    return make_loop(left, xf), make_loop(right, xf)


# ---------------------------------------------------------------- 生成清单

def build_jobs():
    """返回 [(相对路径, 生成函数, 是否立体声)]"""
    jobs = []

    def sfx(name, fn):
        jobs.append((os.path.join("assets", "sounds", name + ".wav"), fn, False))

    def mus(name, fn):
        jobs.append((os.path.join("assets", "music", name + ".wav"), fn, True))

    for i in range(3):
        sfx("pistol_shot_%d" % (i + 1), lambda rng, i=i: gunshot(rng, 0.94 + 0.06 * i))
    sfx("dry_fire", dry_fire)
    sfx("reload", reload)
    for i in range(4):
        sfx("step_dirt_%d" % (i + 1), step_dirt)
        sfx("step_hard_%d" % (i + 1), step_hard)
    for i in range(4):
        sfx("zombie_groan_%d" % (i + 1), lambda rng, i=i: zombie_groan(rng, 70.0 + 9.0 * i))
    for i in range(2):
        sfx("zombie_attack_%d" % (i + 1), zombie_attack)
        sfx("zombie_death_%d" % (i + 1), zombie_death)
        sfx("hurt_%d" % (i + 1), hurt)
    sfx("zombie_scream", zombie_scream)
    sfx("zombie_spit", zombie_spit)
    for i in range(3):
        sfx("hit_flesh_%d" % (i + 1), hit_flesh)
    sfx("impact_dirt", lambda rng: impact(rng, "dirt"))
    sfx("impact_metal", lambda rng: impact(rng, "metal"))
    sfx("impact_wood", lambda rng: impact(rng, "wood"))
    sfx("pickup", pickup)
    sfx("ui_click", ui_click)
    sfx("ui_open", ui_open)
    sfx("ui_close", ui_close)
    sfx("craft", craft)
    sfx("eat", eat)
    sfx("drink", drink)
    sfx("build_place", build_place)
    sfx("build_hit", build_hit)
    sfx("repair", craft)
    sfx("engine_start", engine_start)
    sfx("engine_loop", engine_loop)
    sfx("engine_stall", engine_stall)
    sfx("crash", crash)
    sfx("door", door)
    for i in range(3):
        sfx("thunder_%d" % (i + 1), thunder)
    sfx("heartbeat", heartbeat)
    sfx("radio_static_loop", radio_static_loop)
    sfx("radio_beep", radio_beep)
    sfx("radio_voice", radio_voice)
    sfx("lightning_zap", lightning_zap)
    sfx("horde_horn", horde_horn)
    sfx("perk_select", perk_select)
    sfx("fire_loop", fire_loop)

    mus("amb_wind_loop", amb_wind)
    mus("amb_rain_loop", amb_rain)
    mus("amb_night_loop", amb_night)
    mus("music_lonely_loop", music_lonely)
    mus("music_tension_loop", music_tension)
    return jobs


LOOPS = {"engine_loop", "radio_static_loop", "fire_loop"}


def main():
    only = sys.argv[1] if len(sys.argv) > 1 else ""
    os.makedirs(OUT_SFX, exist_ok=True)
    os.makedirs(OUT_MUSIC, exist_ok=True)
    started = time.time()
    made = 0
    for idx, (rel, fn, stereo) in enumerate(build_jobs()):
        name = os.path.basename(rel)
        if only and only not in name:
            continue
        t0 = time.time()
        rng = random.Random(1000 + idx * 7919)
        path = os.path.join(ROOT, rel)
        if stereo:
            left, right = fn(rng)
            dur = save_stereo(path, left, right)
        else:
            data = fn(rng)
            is_loop = name[:-4] in LOOPS
            dur = save_mono(path, data, fade_in=0.0 if is_loop else 0.002,
                            fade_out=0.0 if is_loop else 0.012)
        made += 1
        print("%-28s %6.2fs  (%4.1fs)" % (name, dur, time.time() - t0))
    print("生成 %d 个文件，总耗时 %.1fs" % (made, time.time() - started))


if __name__ == "__main__":
    main()
