#!/usr/bin/env python3
"""Numeric sanity checks for generated audio (we cannot listen in CI): levels, clipping, loop seams, smpl chunk."""
import glob
import os
import struct
import sys
import wave

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
bad = 0


def read(path):
    with wave.open(path) as w:
        n, ch, sr = w.getnframes(), w.getnchannels(), w.getframerate()
        raw = np.frombuffer(w.readframes(n), dtype="<i2").astype(float) / 32768.0
    return (raw.reshape(-1, ch) if ch > 1 else raw), sr, ch


def has_smpl(path):
    d = open(path, "rb").read()
    i = d.find(b"smpl")
    if i < 0:
        return None
    start, end = struct.unpack_from("<II", d, i + 8 + 36 + 8)
    return start, end


for path in sorted(glob.glob(os.path.join(ROOT, "assets/audio/**/*.wav"), recursive=True)):
    x, sr, ch = read(path)
    mono = x.mean(axis=1) if ch > 1 else x
    peak = float(np.max(np.abs(x)))
    rms = float(np.sqrt(np.mean(mono ** 2)))
    dur = len(x) / sr
    clipped = int(np.sum(np.abs(x) >= 0.999))
    dc = float(abs(np.mean(mono)))
    loop = has_smpl(path)
    seam = ""
    if loop is not None:
        # a click-free loop has |x[0]-x[-1]| similar to a normal neighbouring-sample step
        step = float(np.mean(np.abs(np.diff(mono)))) + 1e-9
        jump = float(abs(mono[0] - mono[-1]))
        ratio = jump / step
        seam = f" seam={ratio:.1f}x loop={loop}"
        if ratio > 12:
            seam += " <-- AUDIBLE CLICK?"
            bad += 1
        if loop[1] != len(x) - 1:
            seam += " <-- loop end mismatch"
            bad += 1
    flag = ""
    if peak < 0.05 or rms < 0.005:
        flag = " <-- TOO QUIET"
        bad += 1
    if clipped > 3:
        flag += " <-- CLIPPING"
        bad += 1
    if dc > 0.05:
        flag += " <-- DC OFFSET"
        bad += 1
    print(f"{os.path.relpath(path, ROOT):42s} {dur:5.1f}s ch={ch} peak={peak:.2f} rms={rms:.3f}{seam}{flag}")

print("\nissues:", bad)
sys.exit(1 if bad else 0)
