"""Procedural sound effects for FIGHT NIGHT (numpy + scipy, no samples)."""
from __future__ import annotations

import wave
from pathlib import Path

import numpy as np
from scipy import signal

SR = 44100
OUT = Path(__file__).resolve().parent.parent / "assets" / "audio" / "sfx"


def t(dur):
    return np.linspace(0, dur, int(SR * dur), endpoint=False)


def noise(dur, seed=0):
    return np.random.default_rng(seed).uniform(-1, 1, int(SR * dur))


def env_ad(t, attack, decay, power=1.0):
    a = np.clip(t / max(1e-5, attack), 0, 1)
    return (a * np.exp(-np.maximum(0, t - attack) / decay)) ** power


def exp_env(t, decay):
    return np.exp(-t / decay)


def sweep(f0, f1, dur, curve=1.0):
    x = np.linspace(0, 1, int(SR * dur)) ** curve
    f = f0 * (f1 / f0) ** x
    return np.sin(2 * np.pi * np.cumsum(f) / SR)


def filt(x, kind, cutoff, order=2):
    nyq = SR / 2
    if isinstance(cutoff, (list, tuple)):
        wn = [max(1e-4, min(0.999, c / nyq)) for c in cutoff]
    else:
        wn = max(1e-4, min(0.999, cutoff / nyq))
    sos = signal.butter(order, wn, btype=kind, output="sos")
    return signal.sosfilt(sos, x)


def add(buf, x, start=0.0, gain=1.0):
    i = int(start * SR)
    n = min(len(x), len(buf) - i)
    if n > 0:
        buf[i:i + n] += x[:n] * gain
    return buf


def wrap_tail(buf, loop_len):
    out = buf[:loop_len].copy()
    tail = buf[loop_len:]
    for i, v in enumerate(tail):
        out[i % loop_len] += v
    return out


def norm(x, peak=0.92):
    x = np.asarray(x, dtype=np.float64)
    m = np.max(np.abs(x)) or 1.0
    return x / m * peak


def save(name, x, peak=0.92, fade=0.004):
    OUT.mkdir(parents=True, exist_ok=True)
    x = np.asarray(x, dtype=np.float64)
    if x.ndim == 1:
        x = x[:, None]
    x = x / (np.max(np.abs(x)) or 1.0) * peak
    nf = min(int(fade * SR), len(x) // 4)
    if nf > 0:
        ramp = np.linspace(0, 1, nf)[:, None]
        x[:nf] *= ramp
        x[-nf:] *= ramp[::-1]
    pcm = np.int16(np.clip(x, -1, 1) * 32767)
    with wave.open(str(OUT / f"{name}.wav"), "wb") as w:
        w.setnchannels(pcm.shape[1])
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    print("sfx", name, f"{len(x) / SR:.2f}s")


def whoosh(dur, f0, f1, seed, bright=1.0):
    tt = t(dur)
    n = noise(dur, seed)
    # crossfade between two bandpassed layers to fake a moving filter
    a = filt(n, "bandpass", [f0 * 0.7, f0 * 2.2], 2)
    b = filt(n, "bandpass", [f1 * 0.7, f1 * 2.4], 2)
    x = np.linspace(0, 1, len(tt)) ** bright
    env = np.sin(np.pi * np.clip(tt / dur, 0, 1)) ** 1.6
    return (a * (1 - x) + b * x) * env


def hit(dur, f0, f1, body_decay, crack=0.5, seed=1, drive=2.0):
    tt = t(dur)
    body = sweep(f0, f1, dur, 0.55) * exp_env(tt, body_decay) * 1.1
    crackle = noise(dur, seed) * env_ad(tt, 0.002, 0.018) * crack
    crackle = filt(crackle, "bandpass", [900, 5200], 2)
    low = np.sin(2 * np.pi * f1 * tt) * exp_env(tt, body_decay * 1.4) * 0.55
    x = np.tanh((body + crackle + low) * drive)
    return filt(x, "lowpass", 7000, 2)


def make_all():
    # movement
    save("whoosh_light", whoosh(0.16, 1600, 3600, 3, 0.8))
    save("whoosh_heavy", whoosh(0.27, 600, 2000, 4, 0.9))
    tt = t(0.2)
    jump = sweep(260, 720, 0.2, 0.7) * env_ad(tt, 0.01, 0.08) * 0.6 + whoosh(0.2, 900, 2400, 5) * 0.6
    save("jump", jump)
    tt = t(0.18)
    land = sweep(120, 46, 0.18, 0.5) * exp_env(tt, 0.05) + filt(noise(0.18, 6), "lowpass", 800) * env_ad(tt, 0.002, 0.03) * 0.7
    save("land", land)
    save("step", filt(noise(0.09, 8), "bandpass", [80, 420], 2) * env_ad(t(0.09), 0.002, 0.02) * 0.8, peak=0.5)

    # strikes
    save("hit_light", hit(0.2, 210, 78, 0.034, 0.75, seed=11, drive=2.2))
    save("hit_heavy", hit(0.36, 150, 42, 0.075, 0.9, seed=12, drive=2.8))
    save("hit_air", hit(0.24, 170, 60, 0.05, 0.8, seed=13, drive=2.3))

    # block / clash
    tt = t(0.22)
    clank = (np.sin(2 * np.pi * 742 * tt) + 0.6 * np.sin(2 * np.pi * 1183 * tt + 0.3)) * exp_env(tt, 0.032)
    clank += filt(noise(0.22, 21), "bandpass", [1400, 5200], 2) * env_ad(tt, 0.001, 0.02) * 1.3
    clank += np.sin(2 * np.pi * 130 * tt) * exp_env(tt, 0.05) * 0.7
    save("block", np.tanh(clank * 1.6))
    tt = t(0.4)
    clash = hit(0.4, 260, 70, 0.06, 1.2, seed=22, drive=1.8) + whoosh(0.4, 2400, 500, 23) * 0.7
    save("clash", clash)

    # energy casts
    for name, base_f, top_f, seed, dur in [("cast_fire", 160, 640, 31, 0.48), ("cast_bolt", 520, 2100, 32, 0.34),
                                           ("cast_blade", 900, 2800, 33, 0.3), ("cast_magma", 90, 340, 34, 0.55)]:
        tt = t(dur)
        sw = sweep(base_f, top_f, dur, 0.55) * 0.35
        sw += sweep(base_f * 0.5, top_f * 0.6, dur, 0.6) * 0.3
        n = filt(noise(dur, seed), "bandpass", [base_f * 2, top_f * 2.4], 2) * 0.55
        if name == "cast_bolt":
            n *= (np.random.default_rng(seed).uniform(0, 1, len(tt)) > 0.35)
            n = np.round(n * 8) / 8
        x = (sw + n) * env_ad(tt, dur * 0.55, dur * 0.35) * 0.9
        save(name, np.tanh(x * 1.4))
    tt = t(0.7)
    x = sweep(70, 520, 0.7, 0.55) * 0.5 + whoosh(0.7, 500, 3200, 41, 0.7) * 0.9
    x += filt(noise(0.7, 42), "highpass", 3000) * env_ad(tt, 0.4, 0.12) * 0.3
    save("cast_super", x)

    # projectile impacts
    tt = t(0.45)
    boom = sweep(160, 38, 0.45, 0.5) * exp_env(tt, 0.09) * 1.2 + filt(noise(0.45, 51), "lowpass", 2200) * env_ad(tt, 0.002, 0.06) * 0.9
    save("explode", np.tanh(boom * 1.6))
    tt = t(0.5)
    ph = hit(0.5, 220, 44, 0.09, 1.2, seed=52, drive=2.0)
    ph += np.sin(2 * np.pi * 58 * tt) * exp_env(tt, 0.16) * 0.7
    save("super_hit", np.tanh(ph * 1.7))

    # KO boom
    dur = 1.9
    tt = t(dur)
    boom = sweep(95, 28, dur, 0.45) * exp_env(tt, 0.32) * 1.3
    crash = filt(noise(dur, 61), "lowpass", 3200) * env_ad(tt, 0.004, 0.12) * 0.9
    sub = np.sin(2 * np.pi * 36 * tt) * np.exp(-tt / 0.55) * 0.55
    tail = filt(noise(dur, 62), "bandpass", [300, 1400], 2) * np.exp(-tt / 0.65) * 0.25
    save("ko", np.tanh((boom + crash + sub + tail) * 1.5), peak=0.95, fade=0.05)

    # round bell: inharmonic metallic partials
    dur = 1.5
    tt = t(dur)
    bell = np.zeros_like(tt)
    for f, a, d in [(174, 1.0, 0.55), (347, 0.5, 0.38), (523, 0.35, 0.28), (788, 0.22, 0.2), (1046, 0.16, 0.14), (1392, 0.1, 0.1)]:
        bell += a * np.sin(2 * np.pi * f * tt + f * 0.01) * np.exp(-tt / d)
    bell *= np.clip(tt / 0.004, 0, 1)
    save("bell", bell, peak=0.85, fade=0.05)

    # super meter ready chime
    dur = 0.55
    out = np.zeros(int(SR * dur))
    for i, f in enumerate([659, 880, 1319, 1760]):
        tt2 = t(0.34)
        tone = (np.sin(2 * np.pi * f * tt2) + 0.3 * np.sin(2 * np.pi * f * 2 * tt2)) * np.exp(-tt2 / 0.11)
        add(out, tone, 0.055 * i, 0.5)
    save("super_ready", out)

    # UI
    tt = t(0.085)
    ui_move = np.sin(2 * np.pi * 1180 * tt) * np.exp(-tt / 0.016) + 0.3 * np.sin(2 * np.pi * 2360 * tt) * np.exp(-tt / 0.01)
    save("ui_move", ui_move, peak=0.55)
    tt = t(0.25)
    ui_sel = (np.sin(2 * np.pi * 520 * tt) + 0.5 * np.sin(2 * np.pi * 780 * tt + 0.5)) * exp_env(tt, 0.07)
    ui_sel += sweep(260, 1040, 0.25, 0.6) * 0.5 * exp_env(tt, 0.08)
    save("ui_select", ui_sel, peak=0.75)
    tt = t(0.18)
    ui_back = sweep(640, 180, 0.18, 0.7) * exp_env(tt, 0.06)
    save("ui_back", ui_back, peak=0.65)
    tt = t(0.16)
    deny = np.sign(np.sin(2 * np.pi * 110 * tt)) * 0.35 + np.sin(2 * np.pi * 104 * tt) * 0.5
    deny *= np.clip(tt / 0.003, 0, 1) * exp_env(tt, 0.06)
    deny = filt(deny, "lowpass", 900)
    save("deny", deny, peak=0.7)


if __name__ == "__main__":
    make_all()
