"""Small offline synth toolkit (numpy + scipy). 22.05 kHz: lo-fi on purpose, keeps the repo small."""
import struct
import numpy as np
from scipy import signal

SR = 22050
TAU = 2 * np.pi


def t_arr(n):
    return np.arange(n) / SR


def adsr(n, a, d, s, r):
    a_n, d_n, r_n = int(a * SR), int(d * SR), int(r * SR)
    env = np.zeros(n)
    sus_n = max(0, n - a_n - d_n - r_n)
    pos = 0
    if a_n:
        env[:a_n] = np.linspace(0, 1, a_n, endpoint=False)
        pos = a_n
    if d_n:
        end = min(n, pos + d_n)
        env[pos:end] = np.linspace(1, s, end - pos, endpoint=False)
        pos = end
    end = min(n, pos + sus_n)
    env[pos:end] = s
    pos = end
    if r_n and pos < n:
        env[pos:] = np.linspace(s, 0, n - pos)
    return env


def expdecay(n, tau):
    return np.exp(-np.arange(n) / (tau * SR))


def saw(f, n, maxh=28, phase=0.0):
    t = t_arr(n)
    out = np.zeros(n)
    nh = max(1, min(maxh, int((SR / 2 - 200) / max(f, 1.0))))
    for k in range(1, nh + 1):
        out += np.sin(TAU * k * f * t + phase) / k
    return out * (2 / np.pi)


def square(f, n, duty=0.5, maxh=28):
    t = t_arr(n)
    out = np.zeros(n)
    nh = max(1, min(maxh, int((SR / 2 - 200) / max(f, 1.0))))
    for k in range(1, nh + 1):
        out += np.sin(np.pi * k * duty) * np.cos(TAU * k * f * t - np.pi * k * duty) / k
    return out * (2 / np.pi) * 1.0


def tri(f, n):
    t = t_arr(n)
    return 2 / np.pi * np.arcsin(np.sin(TAU * f * t))


def sine(f, n, phase=0.0):
    return np.sin(TAU * f * t_arr(n) + phase)


def noise(n, seed=None):
    rng = np.random.RandomState(seed)
    return rng.uniform(-1, 1, n)


def lp(x, fc, order=2):
    fc = min(fc, SR / 2 - 100)
    sos = signal.butter(order, fc / (SR / 2), "low", output="sos")
    return signal.sosfilt(sos, x)


def hp(x, fc, order=2):
    sos = signal.butter(order, fc / (SR / 2), "high", output="sos")
    return signal.sosfilt(sos, x)


def bp(x, f0, f1, order=2):
    sos = signal.butter(order, [f0 / (SR / 2), min(f1, SR / 2 - 100) / (SR / 2)], "band", output="sos")
    return signal.sosfilt(sos, x)


def lp_sweep(x, f_start, f_end, block=256):
    """Low-pass whose cutoff glides from f_start to f_end (log) across the signal."""
    n = len(x)
    out = np.zeros(n)
    zi = None
    nb = max(1, n // block)
    for b in range(nb + 1):
        s, e = b * block, min(n, (b + 1) * block)
        if s >= e:
            break
        fc = f_start * (f_end / f_start) ** (b / max(1, nb))
        sos = signal.butter(2, min(fc, SR / 2 - 100) / (SR / 2), "low", output="sos")
        if zi is None:
            zi = np.zeros((sos.shape[0], 2))
        out[s:e], zi = signal.sosfilt(sos, x[s:e], zi=zi)
    return out


def midi_hz(m):
    return 440.0 * 2 ** ((m - 69) / 12.0)


def soft_clip(x, drive=1.0):
    return np.tanh(x * drive)


def reverb_ir(length=1.1, seed=1, damp=3500):
    n = int(length * SR)
    rng = np.random.RandomState(seed)
    ir = rng.randn(n) * np.exp(-np.arange(n) / (0.22 * SR))
    ir = lp(ir, damp, 1)
    ir[: int(0.012 * SR)] *= np.linspace(0, 1, int(0.012 * SR))
    return ir / np.sqrt(np.sum(ir ** 2))


def stereo_reverb(stereo, mix=0.2, length=1.1):
    out = np.zeros_like(stereo)
    for ch in range(2):
        ir = reverb_ir(length, seed=3 + ch)
        wet = signal.fftconvolve(stereo[:, ch], ir)[: len(stereo)]
        out[:, ch] = wet
    return stereo * (1 - mix * 0.6) + out * mix


def fold_tail(buf, n_loop):
    """Fold anything beyond n_loop back onto the start so the loop is seamless."""
    out = buf[:n_loop].copy()
    tail = buf[n_loop:]
    k = 0
    while k < len(tail):
        seg = tail[k:k + n_loop]
        out[: len(seg)] += seg
        k += n_loop
    return out


class Bus:
    """Stereo accumulation buffer with room for tails past the loop point."""

    def __init__(self, n_loop, tail=SR * 3):
        self.n = n_loop
        self.buf = np.zeros((n_loop + tail, 2))

    def add(self, sig, start, gain=1.0, pan=0.0):
        start = int(start)
        end = min(len(self.buf), start + len(sig))
        if end <= start:
            return
        s = sig[: end - start] * gain
        l = np.cos((pan + 1) * np.pi / 4)
        r = np.sin((pan + 1) * np.pi / 4)
        self.buf[start:end, 0] += s * l
        self.buf[start:end, 1] += s * r

    def render(self):
        return fold_tail(self.buf, self.n)


def echo(sig, delay_s, fb=0.4, taps=4, lowpass=2500):
    d = int(delay_s * SR)
    out = np.zeros(len(sig) + d * taps)
    out[: len(sig)] += sig
    g = fb
    cur = sig
    for k in range(1, taps + 1):
        cur = lp(cur, lowpass, 1)
        out[d * k: d * k + len(sig)] += cur * g
        g *= fb
    return out


def to_int16(x):
    return np.clip(np.round(x * 32767), -32768, 32767).astype("<i2")


def write_wav(path, data, loop=False, rate=SR):
    """data: float array, shape (n,) mono or (n,2) stereo. Optionally embeds a 'smpl' forward-loop chunk."""
    data = np.asarray(data)
    ch = 1 if data.ndim == 1 else data.shape[1]
    pcm = to_int16(data).tobytes()
    n_frames = len(data)
    fmt = struct.pack("<HHIIHH", 1, ch, rate, rate * ch * 2, ch * 2, 16)
    chunks = b"fmt " + struct.pack("<I", len(fmt)) + fmt
    chunks += b"data" + struct.pack("<I", len(pcm)) + pcm
    if len(pcm) % 2:
        chunks += b"\x00"
    if loop:
        smpl = struct.pack("<IIIIIIIII", 0, 0, int(1e9 / rate), 60, 0, 0, 0, 1, 0)
        smpl += struct.pack("<IIIIII", 0, 0, 0, n_frames - 1, 0, 0)
        chunks += b"smpl" + struct.pack("<I", len(smpl)) + smpl
    riff = b"RIFF" + struct.pack("<I", 4 + len(chunks)) + b"WAVE" + chunks
    with open(path, "wb") as f:
        f.write(riff)
