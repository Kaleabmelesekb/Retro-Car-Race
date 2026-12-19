"""Original synthwave-flavoured loops for APEX '89. Pure numpy: every note is generated here, nothing sampled."""
import random
import numpy as np
from scipy import signal
from lib.synth import *

SCALES = {
    "major": [0, 2, 4, 5, 7, 9, 11],
    "minor": [0, 2, 3, 5, 7, 8, 10],
    "phryg": [0, 1, 4, 5, 7, 8, 10],
    "pmaj": [0, 2, 4, 7, 9],
    "pmin": [0, 3, 5, 7, 10],
}
CHORDS = {"maj": [0, 4, 7], "min": [0, 3, 7], "maj7": [0, 4, 7, 11], "min7": [0, 3, 7, 10], "sus": [0, 5, 7]}

THEMES = {
    "menu": dict(bpm=108, key=57, scale="minor", prog=[(0, "min7"), (8, "maj7"), (3, "maj"), (10, "maj")], seed=1,
                 kick=[0, 4, 8, 12], snare=[4, 12], hat=list(range(0, 16, 2)), openhat=[6, 14],
                 bass="x.x.xxx.x.x.xx.x", arp=[0, 1, 2, 3, 2, 1, 2, 1], arp_kind="pluck", lead_kind="saw", pad_gain=0.9,
                 lead_from=2, delay=3, sc=0.5),
    "coast": dict(bpm=118, key=50, scale="major", prog=[(0, "maj7"), (7, "maj"), (9, "min7"), (5, "maj7")], seed=2,
                  kick=[0, 4, 8, 12], snare=[4, 12], hat=list(range(0, 16, 2)), openhat=[2, 6, 10, 14],
                  bass="x..xx..xx..xx.xx", arp=[0, 2, 1, 3, 2, 1, 3, 2], arp_kind="pluck", lead_kind="square", pad_gain=0.8,
                  lead_from=1, delay=3, sc=0.55),
    "alpine": dict(bpm=110, key=52, scale="minor", prog=[(0, "min"), (8, "maj"), (3, "maj"), (10, "maj")], seed=3,
                   kick=[0, 6, 8, 14], snare=[4, 12], hat=list(range(0, 16, 4)) + [2, 10], openhat=[14],
                   bass="x...x...x..xx...", arp=[0, 1, 2, 1, 0, 2, 1, 2], arp_kind="bell", lead_kind="saw", pad_gain=1.2,
                   lead_from=2, delay=4, sc=0.35),
    "neon": dict(bpm=124, key=45, scale="pmin", prog=[(0, "min7"), (10, "maj"), (8, "maj"), (7, "min")], seed=4,
                 kick=[0, 4, 8, 12], snare=[4, 12], hat=list(range(0, 16)), openhat=[2, 6, 10, 14],
                 bass="xxoxxxoxxxoxxxox", arp=[0, 1, 2, 3, 2, 1, 3, 2], arp_kind="saw", lead_kind="saw", pad_gain=0.7,
                 lead_from=2, delay=3, sc=0.7),
    "desert": dict(bpm=104, key=50, scale="phryg", prog=[(0, "min"), (1, "maj"), (0, "min"), (10, "maj")], seed=5,
                   kick=[0, 3, 8, 10, 13], snare=[4, 12], hat=list(range(0, 16, 2)) + [15], openhat=[7],
                   bass="x..x..x.x..x.x..", arp=[0, 2, 1, 2, 3, 2, 1, 0], arp_kind="pluck", lead_kind="square", pad_gain=0.7,
                   lead_from=1, delay=3, sc=0.5),
    "country": dict(bpm=126, key=55, scale="pmaj", prog=[(0, "maj"), (7, "maj"), (4, "min"), (5, "maj")], seed=6,
                    kick=[0, 4, 8, 12], snare=[4, 12], hat=list(range(0, 16, 2)), openhat=[6, 14],
                    bass="x.xxx.xxx.xxx.xx", arp=[0, 1, 2, 1, 0, 1, 2, 1], arp_kind="pluck", lead_kind="square", pad_gain=0.6,
                    lead_from=1, delay=2, sc=0.45),
    "midnight": dict(bpm=100, key=48, scale="minor", prog=[(0, "min7"), (8, "maj7"), (3, "maj7"), (10, "maj")], seed=7,
                     kick=[0, 10], snare=[8], hat=[0, 4, 8, 12, 14], openhat=[6], 
                     bass="x...x...x...x.o.", arp=[0, 2, 3, 2, 1, 2, 3, 1], arp_kind="bell", lead_kind="saw", pad_gain=1.4,
                     lead_from=2, delay=3, sc=0.6),
}
BARS = 16


# ---------------------------------------------------------------- instruments
def i_kick():
    n = int(0.30 * SR)
    t = t_arr(n)
    f = 48 + 120 * np.exp(-t * 30)
    x = np.sin(np.cumsum(TAU * f / SR)) * np.exp(-t * 9)
    click = hp(noise(n, 1), 2500) * np.exp(-t * 180) * 0.25
    return soft_clip((x + click) * 1.5)


def i_snare():
    n = int(0.26 * SR)
    t = t_arr(n)
    body = bp(noise(n, 2), 1200, 7500) * np.exp(-t * 20)
    tone = np.sin(TAU * 185 * t) * np.exp(-t * 28) * 0.6
    return soft_clip((body * 1.1 + tone))


def i_clap():
    n = int(0.3 * SR)
    t = t_arr(n)
    x = np.zeros(n)
    for k, off in enumerate((0, 0.010, 0.021)):
        s = int(off * SR)
        seg = bp(noise(n - s, 10 + k), 900, 6000) * np.exp(-np.arange(n - s) / (0.012 * SR))
        x[s:] += seg
    x += bp(noise(n, 20), 900, 6000) * np.exp(-t * 18) * 0.6
    return x


def i_hat(open_=False):
    n = int((0.32 if open_ else 0.06) * SR)
    t = t_arr(n)
    return hp(noise(n, 5 if open_ else 6), 6500, 1) * np.exp(-t * (11 if open_ else 70))


def i_bass(f, dur):
    n = int(dur * SR)
    x = saw(f, n, 14) * 0.8 + sine(f / 2, n) * 0.6 + square(f, n, 0.3, 10) * 0.2
    x = lp(x, 520 + 900 * 0.0, 2)
    return x * adsr(n, 0.004, 0.06, 0.7, min(0.05, dur * 0.4))


def i_arp(f, dur, kind):
    n = int(dur * SR)
    if kind == "bell":
        t = t_arr(n)
        x = (np.sin(TAU * f * t) + 0.5 * np.sin(TAU * f * 2.0 * t) * np.exp(-t * 14) + 0.35 * np.sin(TAU * f * 3.01 * t) * np.exp(-t * 20))
        return x * np.exp(-t * 5.5) * 0.7
    if kind == "saw":
        x = saw(f, n, 12)
        return lp(x, 2600, 2) * expdecay(n, 0.11)
    x = square(f, n, 0.35, 12) + 0.4 * saw(f * 1.004, n, 8)
    return lp(x, 3000, 2) * expdecay(n, 0.13) * 0.7


def i_pad(freqs, dur):
    n = int(dur * SR)
    x = np.zeros(n)
    for f in freqs:
        for det in (-0.006, 0.0, 0.007):
            x += saw(f * (1 + det), n, 10)
    x = lp(x, 1500, 2)
    return x * adsr(n, 0.35, 0.2, 0.85, 0.5) / (len(freqs) * 1.6)


def i_lead(f, dur, kind, seed=0):
    n = int(dur * SR)
    t = t_arr(n)
    vib = 1 + 0.004 * np.sin(TAU * 5.3 * t) * np.minimum(1, t / 0.25)
    ph = np.cumsum(TAU * f * vib / SR)
    if kind == "square":
        x = np.zeros(n)
        for k in range(1, 12, 2):
            if f * k > SR / 2 - 300:
                break
            x += np.sin(k * ph) / k
        x = x * 0.9 + 0.3 * np.sin(2 * ph)
    else:
        x = np.zeros(n)
        for k in range(1, 18):
            if f * k > SR / 2 - 300:
                break
            x += np.sin(k * ph) / k
        x = x * 0.6 + 0.4 * np.sin(ph * 1.003)
    x = lp(x, 3600, 2)
    return x * adsr(n, 0.01, 0.1, 0.75, min(0.12, dur * 0.4))


# ---------------------------------------------------------------- composition
def chord_notes(key, off, qual, octave=0):
    return [key + off + iv + 12 * octave for iv in CHORDS[qual]]


def gen_melody(th, rng):
    """4-bar phrase: list of (step, dur_steps, midi). Rhythm A A' A B, sequence-repeats the interval walk."""
    scale = SCALES[th["scale"]]
    key = th["key"] + 24
    ladder = [key + 12 * o + iv for o in range(0, 3) for iv in scale]
    rhythms = [[0, 3, 6, 8, 11, 14], [0, 4, 8, 10, 12], [0, 2, 4, 6, 8, 12], [0, 6, 8, 12, 14], [0, 3, 8, 11, 14], [0, 4, 6, 8, 12]]
    ra = rng.choice(rhythms)
    rb = rng.choice(rhythms)
    rhy = [ra, ra, ra, rb]
    prog = th["prog"]
    lo, hi = key + 2, key + 19
    cur = None
    notes = []
    walk_a = [rng.choice([-2, -1, -1, 0, 1, 1, 2]) for _ in range(len(ra))]
    for bar in range(4):
        off, qual = prog[bar % len(prog)]
        ctones = [m + 12 * o for m in chord_notes(th["key"], off, qual) for o in (1, 2, 3) if lo <= m + 12 * o <= hi]
        starts = rhy[bar]
        first = min(ctones, key=lambda m: abs(m - (cur if cur else (lo + hi) // 2)))
        idx = min(range(len(ladder)), key=lambda i: abs(ladder[i] - first))
        for k, st in enumerate(starts):
            if k == 0:
                midi = ladder[idx]
            else:
                step = walk_a[k % len(walk_a)] if bar in (0, 2) else rng.choice([-2, -1, -1, 0, 1, 1, 2])
                idx = max(0, min(len(ladder) - 1, idx + step))
                while not (lo <= ladder[idx] <= hi):
                    idx += 1 if ladder[idx] < lo else -1
                midi = ladder[idx]
            nxt = starts[k + 1] if k + 1 < len(starts) else 16
            dur = max(2, nxt - st)
            if k == len(starts) - 1:
                dur = min(dur, 3)
            notes.append((bar * 16 + st, dur, midi))
            cur = midi
    # land on the chord root of the last bar
    off, qual = prog[3 % len(prog)]
    root = th["key"] + off
    root = min([root + 12 * o for o in (2, 3, 4)], key=lambda m: abs(m - notes[-1][2]))
    s, d, _ = notes[-1]
    notes[-1] = (s, d, root)
    return notes


def compose(name):
    th = THEMES[name]
    rng = random.Random(th["seed"] * 77)
    step = 60.0 / th["bpm"] / 4.0
    step_n = step * SR
    n_loop = int(round(BARS * 16 * step_n))
    drums = Bus(n_loop)
    music = Bus(n_loop)
    leadb = Bus(n_loop)
    kick_t = []
    kick, snare, clap = i_kick(), i_snare(), i_clap()
    hat_c, hat_o = i_hat(False), i_hat(True)
    mel = [gen_melody(th, rng) for _ in range(2)]
    arp_p = th["arp"]
    bass_p = th["bass"]
    prog = th["prog"]

    for bar in range(BARS):
        off, qual = prog[bar % len(prog)]
        base = bar * 16
        section = bar // 4  # 0 intro, 1 verse, 2 chorus, 3 breakdown/outro
        # drums
        if section != 0 or bar % 2 == 1:
            for s in th["kick"]:
                if section == 3 and bar % 4 < 2 and s not in (0, 8):
                    continue
                st = (base + s) * step_n
                drums.add(kick, st, 0.95)
                kick_t.append(st)
            for s in th["snare"]:
                if section == 0:
                    continue
                st = (base + s) * step_n
                drums.add(snare, st, 0.55, 0.05)
                drums.add(clap, st, 0.28, -0.05)
        for s in th["hat"]:
            if section == 3 and bar % 4 >= 2 and s % 4:
                pass
            drums.add(hat_c, (base + s) * step_n, 0.2 if s % 4 else 0.28, 0.25 if (s // 2) % 2 else -0.25)
        if section >= 1:
            for s in th["openhat"]:
                drums.add(hat_o, (base + s) * step_n, 0.14, 0.3)
        # bass (not in the very first bars of the intro)
        root = th["key"] + off - 12
        for s, ch in enumerate(bass_p):
            if ch == ".":
                continue
            if section == 0 and bar < 2:
                continue
            m = root + (12 if ch == "o" else 0)
            dur = step * (1.6 if ch == "x" else 1.2)
            music.add(i_bass(midi_hz(m), dur), (base + s) * step_n, 0.62, 0.0)
        # pad
        pad_notes = chord_notes(th["key"], off, qual, 1)
        music.add(i_pad([midi_hz(m) for m in pad_notes], step * 16 * 1.02), base * step_n, 0.33 * th["pad_gain"], 0.0)
        # arpeggio
        if section >= 1 or bar >= 2:
            ct = chord_notes(th["key"], off, qual, 2)
            for s in range(16):
                idx = arp_p[s % len(arp_p)]
                m = ct[idx % len(ct)] + (12 if idx >= len(ct) else 0)
                g = 0.2 if s % 2 == 0 else 0.14
                pan = -0.35 if s % 2 == 0 else 0.35
                music.add(i_arp(midi_hz(m), step * 2.2, th["arp_kind"]), (base + s) * step_n, g, pan)
        # lead melody: sections >= lead_from (phrase repeats every 4 bars)
        if section >= th["lead_from"] - 1 and bar % 4 == 0 and section >= 1:
            phrase = mel[0] if section in (1, 3) else mel[1]
            for st, d, m in phrase:
                f = midi_hz(m)
                note = i_lead(f, step * d * 1.0, th["lead_kind"])
                note = echo(note, step * th["delay"], 0.38, 3, 2400)
                leadb.add(note, (base + st) * step_n, 0.28, 0.12)

    kick_t = np.array(kick_t)
    drums_m = drums.render()
    music_m = music.render()
    lead_m = leadb.render()
    # side-chain pump on harmonic content
    sc = np.ones(n_loop)
    tt = np.arange(n_loop)
    for k in kick_t:
        k = int(k)
        seg_n = min(int(0.22 * SR), n_loop - k)
        if seg_n > 0:
            env = np.exp(-np.arange(seg_n) / (0.07 * SR))
            sc[k:k + seg_n] = np.minimum(sc[k:k + seg_n], 1 - th["sc"] * env)
        # loop wrap
    music_m = music_m * sc[:, None]
    mix = drums_m * 0.9 + music_m * 1.0 + lead_m * 1.0
    # circular reverb so the loop tail wraps cleanly
    tile = np.concatenate([mix, mix, mix])
    wet = np.zeros_like(tile)
    for ch in range(2):
        wet[:, ch] = signal.fftconvolve(tile[:, ch], reverb_ir(1.3, 11 + ch, 3000))[: len(tile)]
    mix = mix * 0.82 + wet[n_loop:2 * n_loop] * 0.20
    mix = soft_clip(mix * 1.15, 1.0)
    peak = np.max(np.abs(mix))
    mix = mix / peak * 0.86
    return mix, n_loop


def jingle(kind):
    """One-shot fanfares (not looped)."""
    notes = {
        "win": [(0, 60, 0.18), (0.16, 64, 0.18), (0.32, 67, 0.18), (0.48, 72, 0.5), (0.48, 76, 0.5), (0.48, 79, 0.5), (1.1, 74, 0.25), (1.3, 79, 0.9), (1.3, 83, 0.9), (1.3, 76, 0.9)],
        "lose": [(0, 67, 0.22), (0.24, 63, 0.22), (0.48, 60, 0.22), (0.72, 55, 0.8)],
        "unlock": [(0, 72, 0.1), (0.1, 76, 0.1), (0.2, 79, 0.1), (0.3, 84, 0.12), (0.45, 79, 0.1), (0.55, 84, 0.12), (0.7, 88, 0.7), (0.7, 84, 0.7)],
    }[kind]
    total = max(s + d for s, _, d in notes) + 1.5
    n = int(total * SR)
    bus = Bus(n, tail=0)
    for s, m, d in notes:
        kindw = "square" if kind != "lose" else "saw"
        sig = i_lead(midi_hz(m), d, kindw)
        bus.add(sig, s * SR, 0.45, 0.0)
        bus.add(i_arp(midi_hz(m - 12), d, "saw") * 0.5, s * SR, 0.3, -0.2)
    out = bus.buf[:n]
    tile = np.concatenate([out, np.zeros_like(out)])
    wet = np.zeros_like(tile)
    for ch in range(2):
        wet[:, ch] = signal.fftconvolve(tile[:, ch], reverb_ir(1.2, 21 + ch))[: len(tile)]
    out = out * 0.85 + wet[:n] * 0.3
    out = soft_clip(out * 1.2)
    out = out / np.max(np.abs(out)) * 0.85
    fade = int(0.4 * SR)
    out[-fade:] *= np.linspace(1, 0, fade)[:, None]
    return out
