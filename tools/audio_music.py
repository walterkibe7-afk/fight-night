"""Procedural music loops for FIGHT NIGHT (battle theme + menu theme)."""
from __future__ import annotations

import wave
from pathlib import Path

import numpy as np
from scipy import signal

SR = 44100
OUT = Path(__file__).resolve().parent.parent / "assets" / "audio" / "music"


def n_of(dur):
    return int(round(dur * SR))


def saw(freq, n, phase=0.0):
    return 2.0 * ((freq * np.arange(n) / SR + phase) % 1.0) - 1.0


def square(freq, n, duty=0.5, phase=0.0):
    return np.where(((freq * np.arange(n) / SR + phase) % 1.0) < duty, 1.0, -1.0)


def tri(freq, n, phase=0.0):
    p = (freq * np.arange(n) / SR + phase) % 1.0
    return 4.0 * np.abs(p - 0.5) - 1.0


def sine(freq, n, phase=0.0):
    return np.sin(2 * np.pi * freq * np.arange(n) / SR + phase)


def midi(m):
    return 440.0 * 2 ** ((m - 69) / 12.0)


def filt(x, kind, cutoff, order=2):
    nyq = SR / 2
    if isinstance(cutoff, (list, tuple)):
        wn = [max(1e-4, min(0.999, c / nyq)) for c in cutoff]
    else:
        wn = max(1e-4, min(0.999, cutoff / nyq))
    sos = signal.butter(order, wn, btype=kind, output="sos")
    return signal.sosfilt(sos, x, axis=0)


def env(n, a, d, s=0.7, r=0.05, gate=None):
    gate = n if gate is None else gate
    e = np.zeros(n)
    an = max(1, int(a * SR))
    dn = max(1, int(d * SR))
    rn = max(1, int(r * SR))
    e[:min(an, n)] = np.linspace(0, 1, an)[:min(an, n)]
    if n > an:
        seg = np.arange(min(dn, n - an)) / dn
        e[an:an + len(seg)] = 1 - (1 - s) * seg
        if an + dn < n:
            e[an + dn:] = s
    end = min(gate, n)
    if end < n:
        e[end:] *= np.linspace(1, 0, n - end) ** 1.5
    else:
        tail = min(rn, n)
        e[n - tail:] *= np.linspace(1, 0, tail)
    return e


def place(buf, x, t, gain=1.0):
    i = max(0, int(round(t * SR)))
    n = min(len(x), len(buf) - i)
    if n > 0:
        buf[i:i + n] += x[:n] * gain
    return buf


def echo_wrap(buf, loop_len, delay_s, feedback=0.35, mix=0.35, cross=True):
    """Adds ping-pong echo on the whole length, wrapping around the loop point."""
    d = int(round(delay_s * SR))
    out = buf.copy()
    tap = buf.copy()
    for k in range(1, 7):
        tap = np.roll(tap, d, axis=0) * feedback
        if cross and tap.ndim == 2:
            tap = tap[:, ::-1]
        out += tap * mix
        if feedback ** k < 0.015:
            break
    return out


def fold(buf, L):
    out = buf[:L].copy()
    tail = buf[L:]
    if len(tail) == 0:
        return out
    reps = int(np.ceil(len(tail) / L))
    for r in range(reps):
        seg = tail[r * L:(r + 1) * L]
        out[:len(seg)] += seg
    return out


def make_drum_kick():
    n = n_of(0.34)
    tt = np.arange(n) / SR
    f = 48 + 115 * np.exp(-tt / 0.032)
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-tt / 0.14)
    click = np.random.default_rng(1).normal(0, 1, n) * np.exp(-tt / 0.004) * 0.35
    click = filt(click, "bandpass", [1800, 5200])
    x = np.tanh((x * 1.5 + click) * 1.35)
    return x


def make_snare():
    n = n_of(0.3)
    tt = np.arange(n) / SR
    rng = np.random.default_rng(2)
    nz = rng.normal(0, 1, n)
    body = filt(nz, "bandpass", [900, 5200]) * (np.exp(-tt / 0.065) + 0.35 * np.exp(-((tt - 0.022) / 0.02) ** 2))
    tone = np.sin(2 * np.pi * (185 + 40 * np.exp(-tt / 0.02)) * tt) * np.exp(-tt / 0.075)
    return np.tanh((body * 1.1 + tone * 0.75) * 1.2)


def make_hat(open_=False):
    n = n_of(0.22 if open_ else 0.07)
    tt = np.arange(n) / SR
    nz = np.random.default_rng(3 if open_ else 4).normal(0, 1, n)
    x = filt(nz, "highpass", 6500 if open_ else 8000, 2) * np.exp(-tt / (0.075 if open_ else 0.018))
    return x


def make_crash(dur=1.8):
    n = n_of(dur)
    tt = np.arange(n) / SR
    nz = np.random.default_rng(5).normal(0, 1, n)
    return filt(nz, "highpass", 5200, 2) * (np.exp(-tt / 0.45) * 0.9 + 0.1 * np.exp(-tt / 1.2))


def make_riser(dur):
    n = n_of(dur)
    tt = np.arange(n) / SR
    nz = np.random.default_rng(6).normal(0, 1, n)
    # amplitude and spectral opening
    lo = filt(nz, "bandpass", [300, 1400], 2)
    hi = filt(nz, "highpass", 3500, 2)
    k = (tt / dur) ** 2
    envl = (tt / dur) ** 2.6
    return (lo * (1 - k) + hi * k) * envl


# ---------------------------------------------------------------------------
# BATTLE THEME
# ---------------------------------------------------------------------------
def build_fight():
    bpm = 132.0
    beat = 60.0 / bpm
    bar = beat * 4
    step = beat / 4
    bars = 16
    L = int(round(bar * bars * SR))
    total = L + int(bar * 2 * SR)
    Lch = np.zeros(total)
    Rch = np.zeros(total)
    kick = make_drum_kick()
    snare = make_snare()
    hat_c = make_hat(False)
    hat_o = make_hat(True)
    crash = make_crash()
    rng = np.random.default_rng(7)

    kick_times = []
    # --- drums -------------------------------------------------------------
    for b in range(bars):
        for q in range(4):
            kick_times.append(b * bar + q * beat)
        if b in (3, 7, 11, 15):
            kick_times.append(b * bar + 2.75 * beat)
        if b in (7, 15):
            kick_times.append(b * bar + 3.25 * beat)
    for tt in kick_times:
        g = 0.95 if (tt % beat) < 1e-4 else 0.75
        place(Lch, kick, tt, g * 0.95)
        place(Rch, kick, tt, g * 0.95)
    # kick sidechain envelope
    sc = np.ones(total)
    tgrid = np.arange(total) / SR
    for tt in kick_times:
        i0 = int(round(tt * SR))
        seg = np.arange(total - i0) / SR
        sc[i0:] = np.minimum(sc[i0:], 1.0 - 0.55 * np.exp(-seg / 0.09))
    sc = np.clip(sc, 0.35, 1.0)

    for b in range(bars):
        base = b * bar
        for bt in (1, 3):
            ts = base + bt * beat
            place(Lch, snare, ts, 0.58)
            place(Rch, snare, ts, 0.58)
        if b in (3, 7, 11):
            place(Lch, snare, base + 3.75 * beat, 0.3)
            place(Rch, snare, base + 3.75 * beat, 0.3)
        if b == 15:  # roll into the loop point
            for k in range(8):
                ts = base + 2 * beat + k * step * 0.25 * 2  # 32nds across beats 2..4
                gain = 0.16 + 0.05 * k
                place(Lch, snare, ts, gain)
                place(Rch, snare, ts, gain)
        for s in range(16):
            ts = base + s * step
            vel = 0.32 if s % 4 == 0 else (0.2 if s % 2 == 0 else 0.42)
            pan = 0.5 + 0.22 * (1 if s % 2 else -1)
            place(Lch, hat_c, ts, vel * (1 - pan) * 0.9)
            place(Rch, hat_c, ts, vel * pan * 0.9)
            if s % 4 == 2:
                place(Lch, hat_o, ts, 0.24 * (1 - pan))
                place(Rch, hat_o, ts, 0.24 * pan)
    for ts, g in [(0.0, 0.45), (8 * bar, 0.5)]:
        place(Lch, crash, ts, g)
        place(Rch, crash, ts, g)
    # risers into bar 9 and loop
    for ts in (8 * bar - bar * 0.5, 16 * bar - bar * 0.5):
        r = make_riser(bar * 0.5)
        place(Lch, r, ts, 0.28)
        place(Rch, r, ts, 0.28)

    # --- harmony ----------------------------------------------------------
    CH = {
        "Dm": [50, 57, 62, 65, 69],   # D3 A3 D4 F4 A4
        "Bb": [46, 53, 58, 62, 65],
        "C": [48, 55, 60, 64, 67],
        "Gm": [43, 50, 55, 58, 62],
        "A": [45, 52, 57, 61, 64],
        "F": [41, 48, 53, 57, 60],
    }
    prog = ["Dm", "Dm", "Bb", "C", "Dm", "Dm", "Gm", "A",
            "Dm", "F", "Bb", "C", "Dm", "Bb", "C", "Dm"]
    roots = [38, 38, 34, 36, 38, 38, 31, 33, 38, 41, 34, 36, 38, 34, 36, 38]

    # pad (stereo, sidechained)
    padL = np.zeros(total)
    padR = np.zeros(total)
    for b, name in enumerate(prog):
        notes = CH[name]
        dur = bar * 1.02 + 0.7
        n = n_of(dur)
        gate = n_of(bar * 1.02)
        e = env(n, 0.14, 0.6, 0.78, 0.7, gate=gate)
        for j, m in enumerate(notes):
            f = midi(m)
            for det, pan in [(-0.006, 0.25), (0.005, 0.75), (0.011, 0.5)]:
                v = saw(f * (1 + det), n, phase=rng.random()) * 0.5
                v = filt(v, "lowpass", 1050, 2) * e * (0.12 if j > 0 else 0.15)
                place(padL, v, b * bar, (1 - pan) * 1.6)
                place(padR, v, b * bar, pan * 1.6)
    padL *= sc
    padR *= sc

    # bass: driving 16ths with octave jumps
    bass = np.zeros(total)
    bass_pattern = [0, 0, 12, 0, 0, 12, 0, 0, 12, 0, 0, 12, 0, 7, 12, 0]
    for b, root in enumerate(roots):
        for s in range(16):
            m = root + bass_pattern[s]
            f = midi(m)
            dur = step * 0.92
            n = n_of(dur + 0.03)
            tt = np.arange(n) / SR
            v = 0.55 * saw(f, n) + 0.45 * square(f * 0.5, n, 0.5)
            v = filt(v, "lowpass", 520 if s % 4 else 900, 2)
            v += 0.5 * sine(f * 0.5, n)
            e = (1 - np.exp(-tt / 0.004)) * np.exp(-tt / 0.095)
            place(bass, v * e, b * bar + s * step, 0.6 if s % 4 == 0 else 0.45)
    bass *= 0.62 * sc + 0.38

    # arp pluck: 16th notes
    arpL = np.zeros(total)
    arpR = np.zeros(total)
    arp_idx = [0, 2, 1, 3, 2, 4, 3, 1, 0, 2, 4, 3, 2, 1, 3, 2]
    for b, name in enumerate(prog):
        notes = CH[name]
        for s in range(16):
            idx = arp_idx[(s + (b % 2) * 3) % 16]
            m = notes[idx] + 24
            f = midi(m)
            dur = step * 1.35
            n = n_of(dur + 0.25)
            tt = np.arange(n) / SR
            v = 0.6 * saw(f * 1.002, n) + 0.35 * tri(f, n) + 0.25 * square(f * 0.5, n, 0.3)
            v = filt(v, "lowpass", 3200, 2)
            e = (1 - np.exp(-tt / 0.003)) * np.exp(-tt / 0.085)
            g = 0.22 if s % 4 else 0.28
            pan = 0.25 + 0.5 * ((s * 5 + b) % 4) / 3
            place(arpL, v * e, b * bar + s * step, g * (1 - pan) * 1.4)
            place(arpR, v * e, b * bar + s * step, g * pan * 1.4)

    # lead motif bars 9-16
    leadL = np.zeros(total)
    leadR = np.zeros(total)
    lead_events = [
        (8, 0, 74, 4), (8, 4, 77, 4), (8, 8, 76, 2), (8, 10, 74, 4), (8, 14, 69, 2),
        (9, 0, 72, 4), (9, 4, 74, 4), (9, 8, 69, 6), (9, 14, 72, 2),
        (10, 0, 70, 4), (10, 4, 74, 4), (10, 8, 77, 4), (10, 12, 76, 4),
        (11, 0, 76, 8), (11, 8, 72, 4), (11, 12, 67, 4),
        (12, 0, 74, 4), (12, 4, 77, 4), (12, 8, 81, 6), (12, 14, 79, 2),
        (13, 0, 77, 4), (13, 4, 74, 4), (13, 8, 70, 4), (13, 12, 74, 4),
        (14, 0, 76, 4), (14, 4, 79, 4), (14, 8, 76, 4), (14, 12, 72, 4),
        (15, 0, 74, 12),
    ]
    for (b, s, m, l) in lead_events:
        dur = step * l * 0.95
        n = n_of(dur + 0.18)
        tt = np.arange(n) / SR
        f = midi(m)
        vib = 1 + 0.006 * np.sin(2 * np.pi * 5.4 * tt) * np.clip(tt / 0.18, 0, 1)
        ph = np.cumsum(f * vib) / SR
        v = 0.55 * (2 * (ph % 1) - 1) + 0.35 * np.where((ph % 1) < 0.5, 1, -1) + 0.25 * np.sin(2 * np.pi * ph * 2)
        v = filt(v, "lowpass", 2600, 2)
        e = (1 - np.exp(-tt / 0.008)) * np.exp(-tt / 0.9) * np.clip((dur + 0.16 - tt) / 0.14, 0, 1)
        g = 0.3
        place(leadL, v * e, b * bar + s * step, g * 1.1)
        place(leadR, v * e, b * bar + s * step, g * 0.9)

    # assemble stereo
    mixL = Lch + (padL + arpL + leadL * 0) * 1.0
    mixR = Rch + (padR + arpR + leadR * 0) * 1.0
    # drums are already in Lch/Rch; add bass, pad, arp, lead
    bass2 = np.tanh(bass * 1.25)
    mixL = Lch * 0.9 + padL * 1.05 + bass2 * 0.78 + arpL * 0.95 + leadL * 0.9
    mixR = Rch * 0.9 + padR * 1.05 + bass2 * 0.78 + arpR * 0.95 + leadR * 0.9
    stereo = np.stack([mixL, mixR], axis=1)
    stereo = echo_wrap(stereo, L, step * 3, feedback=0.38, mix=0.22, cross=True)
    stereo = fold(stereo, L)
    # gentle high-pass + glue
    stereo = filt(stereo, "highpass", 28, 2)
    stereo = np.tanh(stereo * 1.25) / 1.25
    peak = np.max(np.abs(stereo))
    stereo = stereo / peak * 0.92
    save_wav("fight_theme", stereo)
    print("fight_theme", f"{L / SR:.3f}s, {bars} bars @ {bpm} BPM")


# ---------------------------------------------------------------------------
# MENU THEME
# ---------------------------------------------------------------------------
def build_menu():
    bpm = 84.0
    beat = 60.0 / bpm
    bar = beat * 4
    step = beat / 4
    bars = 8
    L = int(round(bar * bars * SR))
    total = L + int(bar * 3 * SR)
    rng = np.random.default_rng(17)
    Lb = np.zeros(total)
    Rb = np.zeros(total)

    CH = {
        "Dm9": [38, 50, 57, 60, 64, 65],
        "Bbmaj7": [34, 46, 53, 57, 62, 65],
        "Gm9": [43, 50, 55, 58, 62, 65],
        "A7sus": [33, 45, 52, 57, 62, 64],
        "Fmaj7": [41, 48, 53, 57, 60, 64],
        "Cadd9": [36, 48, 55, 62, 64, 67],
    }
    prog = ["Dm9", "Bbmaj7", "Gm9", "A7sus", "Dm9", "Bbmaj7", "Fmaj7", "Cadd9"]
    for b, name in enumerate(prog):
        notes = CH[name]
        n = n_of(bar + 1.2)
        gate = n_of(bar * 1.02)
        e = env(n, 0.5, 1.0, 0.8, 1.1, gate=gate)
        for j, m in enumerate(notes):
            f = midi(m)
            for det, pan in [(-0.004, 0.2), (0.003, 0.8), (0.009, 0.5)]:
                v = saw(f * (1 + det), n, phase=rng.random()) * 0.4 + tri(f, n) * 0.3
                v = filt(v, "lowpass", 780, 2) * e * (0.15 if j == 0 else 0.085)
                place(Lb, v, b * bar, (1 - pan) * 2.0)
                place(Rb, v, b * bar, pan * 2.0)
        # sub drone root
        root = notes[0]
        n2 = n_of(bar * 1.03)
        tt = np.arange(n2) / SR
        sub = (sine(midi(root), n2) + 0.35 * tri(midi(root), n2)) * np.clip(tt / 0.25, 0, 1) * np.clip((bar * 1.03 - tt) / 0.25, 0, 1)
        place(Lb, sub, b * bar, 0.38)
        place(Rb, sub, b * bar, 0.38)

    # soft heartbeat pulse
    kick = make_drum_kick()
    pulse = np.zeros(total)
    for b in range(bars):
        place(pulse, kick, b * bar, 0.32)
        place(pulse, kick, b * bar + 2.5 * beat, 0.2)
        place(pulse, kick, b * bar + 3.0 * beat, 0.13)
    pulse = filt(pulse, "lowpass", 180, 2)

    # sparse pluck melody with long delay
    plL = np.zeros(total)
    plR = np.zeros(total)
    motif = [74, 77, 81, 84, 81, 77, 76, 72, 74, 70, 74, 77, 79, 76, 72, 69]
    for b in range(bars):
        name = prog[b]
        for s in [0, 3, 6, 8, 11, 14]:
            if (b * 3 + s) % 5 == 0 and b < 4:
                continue
            m = motif[(b * 2 + s) % len(motif)]
            f = midi(m)
            n = n_of(0.9)
            tt = np.arange(n) / SR
            v = 0.55 * tri(f, n) + 0.28 * saw(f * 1.003, n) + 0.12 * sine(f * 2, n)
            v = filt(v, "lowpass", 2400, 2)
            e = (1 - np.exp(-tt / 0.004)) * np.exp(-tt / 0.18)
            pan = 0.3 + 0.4 * ((s * 7 + b) % 5) / 4
            place(plL, v * e, b * bar + s * step, 0.22 * (1 - pan) * 1.6)
            place(plR, v * e, b * bar + s * step, 0.22 * pan * 1.6)

    # airy wind / noise bed
    nz = rng.normal(0, 1, total)
    wind = filt(nz, "bandpass", [240, 1200], 2)
    tt = np.arange(total) / SR
    wind *= (0.04 + 0.025 * np.sin(2 * np.pi * 0.07 * tt + 0.5)) * 0.2
    Lw = wind * 1.0
    Rw = np.roll(wind, 400) * 1.0

    mix_l = Lb + pulse + plL + Lw
    mix_r = Rb + pulse + plR + Rw
    stereo = np.stack([mix_l, mix_r], axis=1)
    stereo = echo_wrap(stereo, L, bar / 2 + step * 3, feedback=0.45, mix=0.3, cross=True)
    stereo = fold(stereo, L)
    stereo = filt(stereo, "highpass", 24, 2)
    stereo = np.tanh(stereo * 0.9) / 0.9
    stereo = stereo / np.max(np.abs(stereo)) * 0.86
    save_wav("menu_theme", stereo)
    print("menu_theme", f"{L / SR:.3f}s, {bars} bars @ {bpm} BPM")


def save_wav(name, stereo, peak=0.9):
    OUT.mkdir(parents=True, exist_ok=True)
    x = np.asarray(stereo, dtype=np.float64)
    x = np.clip(x, -1, 1)
    pcm = np.int16(x * 32767)
    with wave.open(str(OUT / f"{name}.wav"), "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())


if __name__ == "__main__":
    build_fight()
    build_menu()
