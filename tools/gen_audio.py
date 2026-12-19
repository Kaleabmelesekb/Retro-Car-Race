#!/usr/bin/env python3
"""Render every audio asset: python3 tools/gen_audio.py"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, HERE)

import zlib
import numpy as np
import gen_music
import gen_sfx
from lib.synth import write_wav, SR

OUT = os.path.join(ROOT, "assets", "audio")


def main():
    for d in ("music", "sfx", "engine"):
        os.makedirs(os.path.join(OUT, d), exist_ok=True)
    for name in gen_music.THEMES:
        mix, n = gen_music.compose(name)
        write_wav(os.path.join(OUT, "music", f"{name}.wav"), mix, loop=True)
        print("music", name, round(n / SR, 1), "s")
    for kind in ("win", "lose", "unlock"):
        write_wav(os.path.join(OUT, "music", f"jingle_{kind}.wav"), gen_music.jingle(kind), loop=False)
    for recipe in gen_sfx.RECIPES:
        for layer in ("low", "high"):
            write_wav(os.path.join(OUT, "engine", f"{recipe}_{layer}.wav"), gen_sfx.engine(recipe, layer, seed=zlib.crc32(recipe.encode()) % 1000), loop=True)
    write_wav(os.path.join(OUT, "sfx", "wind_loop.wav"), gen_sfx.wind_loop(), loop=True)
    write_wav(os.path.join(OUT, "sfx", "rumble_loop.wav"), gen_sfx.rumble_loop(), loop=True)
    write_wav(os.path.join(OUT, "sfx", "squeal_loop.wav"), gen_sfx.squeal_loop(), loop=True)
    write_wav(os.path.join(OUT, "sfx", "skid_loop.wav"), gen_sfx.skid_loop(), loop=True)
    for name, sig in gen_sfx.sfx_all().items():
        sig = np.asarray(sig, dtype=float)
        pk = np.max(np.abs(sig))
        if pk > 0:
            sig = sig / pk * 0.85
        write_wav(os.path.join(OUT, "sfx", f"{name}.wav"), sig, loop=False)
    print("done")


if __name__ == "__main__":
    main()
