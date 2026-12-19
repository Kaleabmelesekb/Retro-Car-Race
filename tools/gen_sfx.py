"""Engine loops and sound effects. Everything is synthesised; engines loop on exact cycle boundaries."""
import numpy as np
from lib.synth import *

F0 = 110.0   # base pitch of every engine sample (exactly 110 cycles per 1 s loop)
LOOP_N = SR  # 1 second


def periodic_noise(n, fc, seed, tilt=1.0):
    """Noise that is exactly periodic over n samples (random phases, shaped magnitude)."""
    rng = np.random.RandomState(seed)
    freqs = np.fft.rfftfreq(n, 1.0 / SR)
    mag = 1.0 / (1.0 + (freqs / fc) ** (2 * tilt))
    mag[0] = 0
    ph = rng.uniform(0, 2 * np.pi, len(freqs))
    x = np.fft.irfft(mag * np.exp(1j * ph), n)
    return x / np.max(np.abs(x))


RECIPES = {
    # amplitude by harmonic number, AM (division of F0), AM depth, noise level, whine (ratio, level), pops
    "aurelia": dict(h=lambda k: 1.0 / k ** 0.9 * (1.4 if k in (2, 3) else 1.0), am=(2, 0.18), noise=0.10, whine=None, pops=0),
    "hikari": dict(h=lambda k: 1.0 / k ** 0.8 * (1.6 if k in (2, 4) else 0.8), am=(10, 0.08), noise=0.08, whine=(7.0, 0.16), pops=0),
    "thunder": dict(h=lambda k: 1.0 / k ** 1.05 * (1.8 if k in (1, 2, 4) else 1.0), am=(2, 0.38), noise=0.16, whine=None, pops=0),
    "wisp": dict(h=lambda k: 1.0 / k ** 0.65 * (0.4 if k == 1 else 1.0), am=(11, 0.05), noise=0.07, whine=None, pops=0),
    "vortex": dict(h=lambda k: 1.0 / k ** 0.7 * (1.6 if k in (3, 5, 7, 9) else 0.8), am=(22, 0.03), noise=0.05, whine=(9.0, 0.12), pops=0),
    "ridge": dict(h=lambda k: 1.0 / k ** 0.9 * (1.3 if k in (2, 3, 5) else 1.0), am=(5, 0.3), noise=0.14, whine=(6.0, 0.10), pops=7),
}


def engine(recipe, layer, seed=0):
    r = RECIPES[recipe]
    n = LOOP_N
    t = t_arr(n)
    x = np.zeros(n)
    rng = np.random.RandomState(seed + 5)
    nh = 8 if layer == "low" else 22
    for k in range(1, nh + 1):
        a = r["h"](k)
        if layer == "low":
            a *= 1.0 if k <= 4 else 0.45
        else:
            a *= 0.7 if k <= 2 else 1.0
        x += a * np.sin(TAU * k * F0 * t + rng.uniform(0, TAU))
    div, depth = r["am"]
    x *= 1.0 - depth + depth * np.sin(TAU * (F0 / div) * t + 0.3)
    nz = periodic_noise(n, 1400 if layer == "low" else 3200, seed + 1)
    x = x / np.max(np.abs(x)) * 0.8 + r["noise"] * nz * (1.0 + 0.6 * np.sin(TAU * (F0 / 2) * t))
    if r["whine"] and layer == "high":
        ratio, lvl = r["whine"]
        x += lvl * np.sin(TAU * ratio * F0 * t) * (0.7 + 0.3 * np.sin(TAU * 3 * t))
    if r["pops"]:
        pr = np.random.RandomState(seed + 9)
        for _ in range(r["pops"]):
            s = pr.randint(0, n - 600)
            seg = periodic_noise(600, 900, pr.randint(0, 9999)) * np.exp(-np.arange(600) / 90)
            x[s:s + 600] += seg * 0.35
    x = soft_clip(x * (1.1 if layer == "low" else 1.3))
    return x / np.max(np.abs(x)) * 0.8


def wind_loop():
    n = SR * 2
    x = periodic_noise(n, 900, 31, 1.5)
    x += 0.5 * periodic_noise(n, 260, 32, 1.0)
    return x / np.max(np.abs(x)) * 0.7


def rumble_loop():
    n = SR
    x = periodic_noise(n, 180, 41, 1.0)
    x *= 0.7 + 0.5 * np.sin(TAU * 13 * t_arr(n))
    return soft_clip(x * 1.6) * 0.7


def squeal_loop():
    n = SR
    t = t_arr(n)
    f = 1750 + 90 * np.sin(TAU * 3 * t) + 40 * np.sin(TAU * 11 * t)
    tone = np.sin(np.cumsum(TAU * f / SR))
    nz = bp(periodic_noise(n, 3000, 51), 1100, 3600)
    x = 0.55 * tone + 0.6 * nz / max(1e-6, np.max(np.abs(nz)))
    x *= 0.8 + 0.2 * np.sin(TAU * 17 * t)
    return soft_clip(x * 1.2) * 0.6


def skid_loop():
    n = SR
    t = t_arr(n)
    nz = bp(periodic_noise(n, 2500, 61), 400, 2600)
    nz = nz / np.max(np.abs(nz))
    x = nz * (0.75 + 0.25 * np.sin(TAU * 23 * t))
    x += 0.25 * np.sin(np.cumsum(TAU * (900 + 60 * np.sin(TAU * 5 * t)) / SR))
    return soft_clip(x * 1.2) * 0.6


# ---------------------------------------------------------------- one-shots
def blip(f, dur=0.06, kind="square", slide=0.0, gain=0.6):
    n = int(dur * SR)
    t = t_arr(n)
    ph = np.cumsum(TAU * (f + slide * t / dur * f) / SR)
    x = np.sign(np.sin(ph)) * 0.6 + np.sin(ph) * 0.4 if kind == "square" else np.sin(ph)
    return lp(x, 6000, 1) * adsr(n, 0.002, 0.02, 0.8, min(0.03, dur / 2)) * gain


def seq(parts, gap=0.0):
    out = []
    for p in parts:
        out.append(p)
        if gap:
            out.append(np.zeros(int(gap * SR)))
    return np.concatenate(out)


def bell(f, dur=0.5, gain=0.6):
    n = int(dur * SR)
    t = t_arr(n)
    x = np.sin(TAU * f * t) + 0.5 * np.sin(TAU * 2.76 * f * t) * np.exp(-t * 9) + 0.3 * np.sin(TAU * 5.4 * f * t) * np.exp(-t * 16)
    return x * np.exp(-t * 6) * gain


def thump(dur=0.35, f0=95, gain=0.9):
    n = int(dur * SR)
    t = t_arr(n)
    f = 38 + (f0 - 38) * np.exp(-t * 26)
    x = np.sin(np.cumsum(TAU * f / SR)) * np.exp(-t * 11)
    return x * gain


def crash(dur=0.55, gain=0.9):
    n = int(dur * SR)
    t = t_arr(n)
    body = thump(dur, 110, 0.9)[:n]
    grit = bp(noise(n, 77), 500, 6000) * np.exp(-t * 9)
    metal = np.sin(TAU * 410 * t) * np.exp(-t * 22) * 0.25 + np.sin(TAU * 1130 * t) * np.exp(-t * 30) * 0.15
    return soft_clip((body + grit * 0.9 + metal) * 1.2) * gain


def whoosh(dur=0.6, f_from=300, f_to=3500, gain=0.55, seed=3):
    n = int(dur * SR)
    t = t_arr(n)
    x = noise(n, seed)
    x = lp_sweep(x, f_from, f_to, 128) if f_to > f_from else lp_sweep(x, f_from, f_to, 128)
    x = hp(x, 200, 1)
    env = np.sin(np.pi * np.clip(t / dur, 0, 1)) ** 1.5
    return x * env * gain / max(1e-6, np.max(np.abs(x)))


def riser(dur=0.7, gain=0.6):
    n = int(dur * SR)
    t = t_arr(n)
    f = 200 * (6 ** (t / dur))
    x = np.sin(np.cumsum(TAU * f / SR)) * 0.5 + np.sign(np.sin(np.cumsum(TAU * f * 1.005 / SR))) * 0.2
    x = lp(x, 5000, 1)
    return x * (t / dur) ** 1.2 * np.exp(-((t / dur) ** 8) * 0) * gain * adsr(n, 0.02, 0.0, 1.0, 0.08)


def sfx_all():
    out = {}
    out["ui_move"] = blip(880, 0.045)
    out["ui_select"] = seq([blip(660, 0.05), blip(990, 0.09)])
    out["ui_back"] = seq([blip(660, 0.05), blip(440, 0.09)])
    out["ui_error"] = blip(140, 0.18, "square", -0.25, 0.6)
    out["ui_slider"] = blip(1200, 0.025, gain=0.4)
    out["countdown"] = blip(440, 0.22, "square", 0, 0.7)
    out["go"] = np.concatenate([blip(880, 0.55, "square", 0, 0.75)])
    out["checkpoint"] = np.concatenate([bell(1318, 0.3, 0.55), np.zeros(int(0.05 * SR)), bell(1976, 0.5, 0.5)])
    out["lap"] = seq([blip(523, 0.07), blip(659, 0.07), blip(784, 0.07), blip(1047, 0.2)])
    out["overtake"] = np.concatenate([whoosh(0.35, 400, 4000, 0.4), blip(1320, 0.12, gain=0.35)])[: int(0.5 * SR)]
    out["nearmiss"] = whoosh(0.28, 3800, 500, 0.5, 8)
    out["collision"] = crash(0.6)
    out["bump"] = soft_clip(thump(0.22, 130, 0.9) + bp(noise(int(0.22 * SR), 9), 300, 2500) * expdecay(int(0.22 * SR), 0.05) * 0.5)
    out["scrape"] = bp(noise(int(0.4 * SR), 4), 800, 6000) * expdecay(int(0.4 * SR), 0.2) * 0.6
    out["boost"] = riser(0.6, 0.6)
    out["drift_start"] = whoosh(0.25, 800, 2500, 0.35, 12)
    out["score_tick"] = blip(1568, 0.03, gain=0.35)
    out["pause"] = blip(500, 0.14, "square", -0.4, 0.5)
    out["resume"] = blip(400, 0.14, "square", 0.5, 0.5)
    out["shift"] = soft_clip(thump(0.08, 160, 0.7) + bp(noise(int(0.08 * SR), 5), 1500, 5000) * expdecay(int(0.08 * SR), 0.02) * 0.3)
    out["pop"] = bp(noise(int(0.12 * SR), 6), 120, 1800) * expdecay(int(0.12 * SR), 0.03) * 0.8
    out["brake"] = hp(noise(int(0.5 * SR), 14), 3500, 1) * adsr(int(0.5 * SR), 0.03, 0.1, 0.6, 0.3) * 0.25
    out["stars"] = np.concatenate([bell(f, 0.22, 0.5) for f in (1047, 1319, 1568)])
    return out
