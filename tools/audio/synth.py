"""Synthèse procédurale locale des sons de l'Alpha (T-016). Sans réseau, déterministe (numpy seul).

Usage : python tools/audio/synth.py [--out assets/source/audio] [--only UB_Sfx_X_Y ...]
Écrit un .wav mono 16 bits 44,1 kHz par son, normalisé à un pic de -3 dBFS (PEAK_DBFS), et affiche pic / RMS.
Chaque son porte une graine dérivée de son id : deux exécutions donnent des fichiers identiques.
Boucles : rendues avec une queue repliée sur le début, donc sans clic au bouclage.
Origine : sons 100 % originaux créés par ce script (CTR-PI-03, RG-AUD-04), aucune banque, aucune voix.
"""

from __future__ import annotations

import argparse
import json
import sys
import wave
import zlib
from pathlib import Path

import numpy as np

SR = 44100
PEAK_DBFS = -3.0
ROOT = Path(__file__).resolve().parents[2]
TAU = 2 * np.pi


def n(d: float) -> int:
    return int(round(d * SR))


def tt(d: float) -> np.ndarray:
    return np.arange(n(d)) / SR


def sine(freq, d: float, phase: float = 0.0) -> np.ndarray:
    f = np.full(n(d), float(freq)) if np.isscalar(freq) else np.asarray(freq, dtype=float)
    return np.sin(phase + TAU * np.cumsum(f) / SR)


def sweep(f0: float, f1: float, d: float, curve: float = 1.0) -> np.ndarray:
    """Fréquence de f0 à f1 (curve > 1 : changement tardif, < 1 : précoce)."""
    x = np.linspace(0, 1, n(d)) ** curve
    return f0 + (f1 - f0) * x


def decay(d: float, tau: float, attack: float = 0.002) -> np.ndarray:
    t = tt(d)
    e = np.exp(-t / tau)
    a = np.minimum(1.0, t / max(attack, 1 / SR))
    return e * a


def swell(d: float, power: float = 2.0, release: float = 0.03) -> np.ndarray:
    t = np.linspace(0, 1, n(d)) ** power
    r = np.minimum(1.0, (d - tt(d)) / release)
    return t * r


def bandpass(x: np.ndarray, lo: float, hi: float) -> np.ndarray:
    spec = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1 / SR)
    mask = np.clip((f - lo) / max(lo * 0.3, 1.0), 0, 1) * np.clip((hi - f) / max(hi * 0.3, 1.0), 0, 1)
    return np.fft.irfft(spec * mask, len(x))


def lowpass(x: np.ndarray, hi: float) -> np.ndarray:
    return bandpass(x, 0.0001, hi) if hi < SR / 2 else x


def noise(rng: np.random.Generator, d: float) -> np.ndarray:
    return rng.standard_normal(n(d))


def place(buf: np.ndarray, part: np.ndarray, at: float, gain: float = 1.0) -> None:
    i = n(at)
    if i >= len(buf):
        return
    seg = part[: len(buf) - i]
    buf[i : i + len(seg)] += gain * seg


def silence(d: float) -> np.ndarray:
    return np.zeros(n(d))


def echo(x: np.ndarray, delay: float, gain: float, count: int, total: float) -> np.ndarray:
    out = np.zeros(n(total))
    for k in range(count + 1):
        place(out, x, k * delay, gain**k)
    return out


def tremolo(d: float, rate: float, depth: float) -> np.ndarray:
    return 1 - depth + depth * (0.5 + 0.5 * np.sin(TAU * rate * tt(d)))


# --- Sons -------------------------------------------------------------------------------------------------


def blip(rng):
    return sine(880, 0.12) * decay(0.12, 0.05) * np.minimum(1, (0.12 - tt(0.12)) / 0.01)


def hit_light(rng):
    b = silence(0.16)
    place(b, lowpass(noise(rng, 0.16), 3500) * decay(0.16, 0.025), 0, 0.6)
    place(b, sine(sweep(220, 120, 0.16), 0.16) * decay(0.16, 0.05), 0, 1.0)
    return b


def hit_heavy(rng):
    b = silence(0.5)
    place(b, lowpass(noise(rng, 0.5), 1800) * decay(0.5, 0.07), 0, 0.8)
    place(b, sine(sweep(110, 42, 0.5, 0.5), 0.5) * decay(0.5, 0.16), 0, 1.2)
    place(b, bandpass(noise(rng, 0.05), 2000, 9000) * decay(0.05, 0.01), 0, 0.5)
    return b


def block(rng):
    b = silence(0.25)
    for f, g in ((520, 1.0), (781, 0.7), (1210, 0.4)):
        place(b, sine(f, 0.25) * decay(0.25, 0.05), 0, g)
    place(b, bandpass(noise(rng, 0.03), 1500, 6000) * decay(0.03, 0.006), 0, 0.8)
    return b


def guard_break(rng):
    b = silence(0.9)
    place(b, bandpass(noise(rng, 0.12), 1200, 10000) * decay(0.12, 0.03), 0, 1.0)
    for k, f in enumerate((1400, 1870, 2310, 2790)):
        place(b, sine(sweep(f, f * 0.55, 0.7), 0.7) * decay(0.7, 0.18), 0.015 * k, 0.35)
    place(b, sine(sweep(140, 55, 0.5), 0.5) * decay(0.5, 0.12), 0, 1.0)
    return b


def parry(rng):
    b = silence(0.45)
    for f, g in ((1760, 1.0), (2637, 0.6), (3951, 0.3)):
        place(b, sine(f, 0.45) * decay(0.45, 0.09), 0, g)
    place(b, bandpass(noise(rng, 0.02), 4000, 12000) * decay(0.02, 0.004), 0, 0.9)
    return b


def release(rng):
    d = 0.6
    w = bandpass(noise(rng, d), 300, 6000) * swell(d, 2.2, 0.01)
    b = w.copy()
    place(b, sine(sweep(80, 220, d, 2), d) * swell(d, 2, 0.01), 0, 0.7)
    place(b, sine(sweep(200, 60, 0.25), 0.25) * decay(0.25, 0.07), d - 0.1, 0.0)
    return np.concatenate([b[: n(d)] * 0.8, np.zeros(0)])


def ult_ready(rng):
    b = silence(1.1)
    for k, f in enumerate((523, 659, 784, 1047)):
        part = (sine(f, 0.7) + 0.5 * sine(f * 2.0, 0.7)) * decay(0.7, 0.2)
        place(b, part, 0.1 * k, 0.6)
    place(b, bandpass(noise(rng, 1.1), 5000, 11000) * tremolo(1.1, 14, 0.7) * decay(1.1, 0.4), 0, 0.12)
    return b


def whiff(rng):
    d = 0.22
    return bandpass(noise(rng, d), 500, 4000) * np.sin(np.pi * np.linspace(0, 1, n(d))) ** 2


def wall_impact(rng):
    b = silence(0.6)
    place(b, lowpass(noise(rng, 0.6), 1200) * decay(0.6, 0.09), 0, 0.9)
    place(b, sine(sweep(90, 38, 0.6, 0.4), 0.6) * decay(0.6, 0.2), 0, 1.2)
    place(b, bandpass(noise(rng, 0.12), 300, 2500) * decay(0.12, 0.03), 0.05, 0.5)
    return b


def ko(rng):
    b = silence(1.4)
    place(b, sine(sweep(260, 50, 1.2, 0.7), 1.2) * decay(1.2, 0.5), 0, 1.0)
    place(b, lowpass(noise(rng, 0.5), 900) * decay(0.5, 0.1), 0, 0.7)
    place(b, sine(sweep(130, 30, 1.0), 1.0) * decay(1.0, 0.4), 0.05, 0.8)
    return b


def cd_tick(rng):
    return (sine(1000, 0.1) + 0.3 * sine(2000, 0.1)) * decay(0.1, 0.03)


def cd_fight(rng):
    b = silence(0.6)
    for f, at in ((660, 0.0), (880, 0.1), (1320, 0.2)):
        place(b, (sine(f, 0.4) + 0.4 * sine(f * 2, 0.4)) * decay(0.4, 0.12), at, 0.7)
    place(b, sine(sweep(110, 55, 0.4), 0.4) * decay(0.4, 0.12), 0, 0.8)
    return b


def round_end(rng):
    b = silence(1.3)
    for f, at in ((784, 0.0), (659, 0.18), (523, 0.36)):
        place(b, (sine(f, 0.9) + 0.4 * sine(f * 3, 0.9)) * decay(0.9, 0.25), at, 0.6)
    place(b, sine(65, 1.3) * decay(1.3, 0.5), 0.36, 0.8)
    return b


# Rubber Brawler : twangs élastiques, caoutchouc.


def twang(f0: float, f1: float, d: float, vib: float = 18.0, depth: float = 0.05) -> np.ndarray:
    base = sweep(f0, f1, d, 0.6)
    f = base * (1 + depth * np.sin(TAU * vib * tt(d)) * np.exp(-tt(d) / (d * 0.5)))
    return (sine(f, d) + 0.3 * sine(f * 2, d)) * decay(d, d * 0.35)


def rb_heavy_charge(rng):
    d = 1.0
    f = sweep(90, 420, d, 1.6) * (1 + 0.04 * np.sin(TAU * 9 * tt(d)))
    creak = bandpass(noise(rng, d), 600, 2200) * (0.5 + 0.5 * np.sin(TAU * 23 * tt(d))) ** 3
    return (sine(f, d) * 0.8 + 0.5 * sine(f * 1.5, d) * 0.5 + 0.35 * creak) * swell(d, 1.5, 0.05)


def rb_sling_stretch(rng):
    d = 0.7
    b = twang(140, 700, 0.5, 14, 0.08)
    out = silence(d)
    place(out, b, 0, 1.0)
    place(out, bandpass(noise(rng, 0.25), 800, 3000) * swell(0.25, 1.5, 0.02) * 0.2, 0, 1.0)
    return out


def rb_grapple_stretch(rng):
    d = 1.0
    out = silence(d)
    place(out, twang(160, 600, 0.4, 16, 0.07), 0.0, 0.9)
    place(out, twang(220, 900, 0.45, 20, 0.07), 0.38, 1.0)
    return out


def rb_meteor_compress(rng):
    d = 0.9
    out = silence(d)
    place(out, sine(sweep(500, 110, 0.55, 0.8) * (1 + 0.03 * np.sin(TAU * 25 * tt(0.55))), 0.55) * decay(0.55, 0.4), 0, 0.9)
    place(out, bandpass(noise(rng, 0.55), 400, 1800) * (0.5 + 0.5 * np.sin(TAU * 30 * tt(0.55))) * decay(0.55, 0.3), 0, 0.4)
    place(out, twang(120, 380, 0.35, 22, 0.06), 0.55, 0.9)
    return out


def rb_colossus_inflate(rng):
    d = 2.6
    t = tt(d)
    f = sweep(45, 150, d, 1.3)
    creak = bandpass(noise(rng, d), 300, 2500) * (0.5 + 0.5 * np.sin(TAU * (6 + 14 * t / d) * t)) ** 2
    strain = sine(sweep(300, 900, d, 2.0) * (1 + 0.02 * np.sin(TAU * 11 * t)), d)
    return (sine(f, d) * 0.9 + 0.5 * creak + 0.25 * strain) * swell(d, 1.4, 0.05)


def rb_m1_swing(rng):
    d = 0.2
    return bandpass(noise(rng, d), 400, 3500) * np.sin(np.pi * np.linspace(0, 1, n(d))) ** 1.5 * 0.7 + 0.3 * sine(
        sweep(300, 180, d), d
    ) * decay(d, 0.08)


def rb_m1_twang(rng):
    d = 0.5
    out = silence(d)
    place(out, twang(320, 160, d, 24, 0.06), 0, 1.0)
    place(out, bandpass(noise(rng, 0.05), 800, 5000) * decay(0.05, 0.01), 0, 0.5)
    return out


def rb_dash_twang(rng):
    d = 0.35
    out = twang(450, 220, d, 30, 0.05)
    return out + 0.3 * bandpass(noise(rng, d), 600, 3000) * np.sin(np.pi * np.linspace(0, 1, n(d)))


def rb_sling_snap(rng):
    out = silence(0.55)
    place(out, lowpass(noise(rng, 0.2), 4000) * decay(0.2, 0.03), 0, 0.9)
    place(out, sine(sweep(170, 75, 0.4), 0.4) * decay(0.4, 0.1), 0, 1.0)
    place(out, twang(500, 250, 0.35, 28, 0.04), 0.02, 0.5)
    return out


def rb_grapple_snap(rng):
    out = silence(0.45)
    place(out, bandpass(noise(rng, 0.1), 500, 6000) * decay(0.1, 0.02), 0, 1.0)
    place(out, sine(sweep(240, 90, 0.3), 0.3) * decay(0.3, 0.08), 0, 0.9)
    place(out, twang(400, 700, 0.15, 30, 0.03), 0, 0.4)
    return out


def rb_barrage_loop(rng):
    """Boucle 1,6 s : 8 coups caoutchouteux réguliers (période 0,2 s divisant la durée)."""
    d, tail = 1.6, 0.4
    out = silence(d + tail)
    for k in range(8):
        hit = silence(0.2)
        place(hit, sine(sweep(200 + 30 * (k % 2), 110, 0.2), 0.2) * decay(0.2, 0.04), 0, 1.0)
        place(hit, lowpass(noise(rng, 0.2), 2500) * decay(0.2, 0.02), 0, 0.5)
        place(out, hit, 0.2 * k, 0.9 if k % 2 else 1.0)
        place(out, twang(380 + 40 * (k % 3), 260, 0.15, 30, 0.04), 0.2 * k, 0.15)
    return fold(out, d)


def rb_meteor_impact(rng):
    out = silence(1.0)
    place(out, lowpass(noise(rng, 1.0), 1500) * decay(1.0, 0.15), 0, 0.9)
    place(out, sine(sweep(95, 30, 1.0, 0.4), 1.0) * decay(1.0, 0.3), 0, 1.4)
    place(out, twang(180, 90, 0.5, 14, 0.06), 0.05, 0.4)
    place(out, bandpass(noise(rng, 0.08), 1000, 9000) * decay(0.08, 0.015), 0, 0.7)
    return out


def rb_colossus_impact(rng):
    out = silence(1.8)
    place(out, lowpass(noise(rng, 1.8), 1200) * decay(1.8, 0.25), 0, 1.0)
    place(out, sine(sweep(80, 26, 1.8, 0.4), 1.8) * decay(1.8, 0.5), 0, 1.6)
    place(out, bandpass(noise(rng, 0.15), 1000, 10000) * decay(0.15, 0.03), 0, 0.9)
    place(out, twang(150, 60, 0.9, 10, 0.05), 0.08, 0.5)
    return out


def rb_spawn_bounce(rng):
    out = silence(1.4)
    for k, (at, f) in enumerate(((0.0, 150), (0.45, 170), (0.8, 200), (1.05, 230))):
        g = 1.0 / (1 + 0.6 * k)
        place(out, sine(sweep(f * 1.6, f * 0.6, 0.18), 0.18) * decay(0.18, 0.06), at, g)
        place(out, twang(f * 2, f * 1.2, 0.2, 26, 0.05), at, 0.3 * g)
    return out


def rb_death(rng):
    out = silence(1.5)
    out_f = sweep(400, 70, 1.3, 0.6) * (1 + 0.05 * np.sin(TAU * 10 * tt(1.3)))
    place(out, sine(out_f, 1.3) * decay(1.3, 0.6), 0, 0.9)
    place(out, bandpass(noise(rng, 1.3), 300, 2000) * decay(1.3, 0.35), 0, 0.35)
    for at, f in ((0.9, 120), (1.2, 100)):
        place(out, sine(sweep(f * 1.5, f * 0.6, 0.15), 0.15) * decay(0.15, 0.05), at, 0.6)
    return out


# Void Sorcerer : basses profondes, zips spatiaux, résonance cristalline.


def crystal(f: float, d: float) -> np.ndarray:
    return (sine(f, d) + 0.5 * sine(f * 2.76, d) + 0.25 * sine(f * 5.4, d)) * decay(d, d * 0.3)


def vs_heavy_charge(rng):
    d = 1.0
    out = silence(d)
    place(out, sine(sweep(60, 120, d, 1.5), d) * swell(d, 1.5, 0.05), 0, 0.9)
    for k in range(6):
        f0 = 3200 - 280 * k
        place(out, sine(sweep(f0, 700, d - 0.1 * k, 1.8), d - 0.1 * k) * swell(d - 0.1 * k, 2.0, 0.03), 0.1 * k, 0.12)
    return out


def vs_hum_loop(rng):
    """Boucle 4 s : fréquences multiples de 0,25 Hz donc cycles entiers."""
    d = 4.0
    t = tt(d)
    x = sine(55.0, d) + 0.6 * sine(110.25, d) + 0.35 * sine(165.0, d) + 0.25 * sine(330.5, d)
    x *= 1 + 0.25 * np.sin(TAU * 0.5 * t)
    return x * 0.5


def vs_zip(rng):
    d = 0.7
    out = silence(d)
    z = sine(sweep(260, 3600, 0.16, 2.2), 0.16) * np.sin(np.pi * np.linspace(0, 1, n(0.16))) ** 0.7
    place(out, z, 0, 1.0)
    place(out, bandpass(noise(rng, 0.16), 2000, 9000) * np.sin(np.pi * np.linspace(0, 1, n(0.16))), 0, 0.25)
    place(out, echo(z, 0.12, 0.5, 2, 0.5), 0.1, 0.4)
    place(out, crystal(1760, 0.5), 0.15, 0.18)
    return out


def vs_crackle(rng):
    d = 1.0
    out = silence(d)
    # impacts de craquement dont la densité augmente, tirés de la graine
    t = 0.0
    while t < d - 0.08:
        dens = 8 + 40 * (t / d) ** 1.5
        t += rng.exponential(1 / dens)
        if t >= d - 0.08:
            break
        f = rng.uniform(1800, 6500)
        click = bandpass(noise(rng, 0.03), f * 0.6, f * 1.4) * decay(0.03, 0.006)
        place(out, click, t, rng.uniform(0.3, 0.9))
    place(out, crystal(2093, 0.8), 0.0, 0.1)
    place(out, sine(70, d) * swell(d, 1.2, 0.05), 0, 0.3)
    return out


def vs_implosion_charge(rng):
    d = 2.8
    t = tt(d)
    out = sine(sweep(32, 170, d, 2.0), d) * 0.9
    out += 0.5 * sine(sweep(64, 340, d, 2.0), d)
    out += 0.3 * bandpass(noise(rng, d), 80, 1200) * swell(d, 2.5, 0.01)
    out += 0.15 * crystal(1568, d) * (t / d)
    return out * swell(d, 1.3, 0.05)


def vs_m1_swing(rng):
    d = 0.2
    return bandpass(noise(rng, d), 600, 5000) * np.sin(np.pi * np.linspace(0, 1, n(d))) ** 2 * 0.6 + 0.3 * sine(
        sweep(900, 400, d), d
    ) * decay(d, 0.06)


def vs_dash_zip(rng):
    d = 0.4
    out = silence(d)
    z = sine(sweep(500, 2800, 0.12, 1.8), 0.12) * np.sin(np.pi * np.linspace(0, 1, n(0.12)))
    place(out, z, 0, 0.8)
    place(out, echo(z, 0.09, 0.45, 2, 0.35), 0.06, 0.3)
    return out


def vs_repulse_blast(rng):
    out = silence(0.9)
    place(out, sine(sweep(120, 36, 0.9, 0.5), 0.9) * decay(0.9, 0.22), 0, 1.3)
    place(out, lowpass(noise(rng, 0.9), 1600) * decay(0.9, 0.1), 0, 0.8)
    place(out, bandpass(noise(rng, 0.5), 300, 5000) * swell(0.5, 0.5, 0.02)[::-1] * 0.4, 0, 1.0)
    return out


def vs_fracture_shatter(rng):
    out = silence(1.2)
    place(out, bandpass(noise(rng, 0.15), 2000, 12000) * decay(0.15, 0.03), 0, 1.0)
    for k, f in enumerate((1568, 2349, 3136, 4186, 5274)):
        place(out, crystal(f, 0.9), 0.02 * k, 0.3)
    place(out, sine(sweep(100, 45, 0.5), 0.5) * decay(0.5, 0.12), 0, 0.9)
    return out


def vs_implosion_release(rng):
    out = silence(2.2)
    place(out, sine(sweep(90, 28, 1.6, 0.5), 1.6) * decay(1.6, 0.4), 0, 1.5)
    place(out, lowpass(noise(rng, 1.0), 1500) * decay(1.0, 0.12), 0, 0.8)
    for k, f in enumerate((880, 1318, 1760, 2637)):
        place(out, crystal(f, 1.8), 0.05 + 0.03 * k, 0.28)
    return out


def vs_spawn_rift(rng):
    out = silence(1.5)
    d = 1.3
    place(out, bandpass(noise(rng, d), 200, 3000) * swell(d, 1.2, 0.2) * 0.6, 0, 1.0)
    place(out, sine(sweep(70, 180, d, 1.3), d) * swell(d, 1.3, 0.15), 0, 0.7)
    place(out, crystal(1318, 0.8), 0.9, 0.3)
    place(out, sine(sweep(1800, 400, 0.3), 0.3) * decay(0.3, 0.1), 0.9, 0.25)
    return out


def vs_death(rng):
    out = silence(1.5)
    for k, f in enumerate((2093, 1568, 1175, 880, 659)):
        place(out, crystal(f, 0.7) * np.minimum(1, (0.7 - tt(0.7)) / 0.05), 0.08 * k, 0.25)
    place(out, sine(sweep(900, 60, 1.2, 0.7), 1.2) * decay(1.2, 0.35), 0.25, 0.9)
    place(out, bandpass(noise(rng, 0.9), 400, 4000) * swell(0.9, 0.6, 0.02)[::-1] * 0.4, 0.0, 1.0)
    return out


def fold(x: np.ndarray, d: float) -> np.ndarray:
    """Replie la queue au-delà de d sur le début : boucle sans coupure."""
    head = x[: n(d)].copy()
    tail = x[n(d) :]
    head[: len(tail)] += tail
    return head


# id -> (fonction, boucle)
SOUNDS = {
    "UB_Sfx_Placeholder_Blip": (blip, False),
    "UB_Sfx_CommonHit_Light": (hit_light, False),
    "UB_Sfx_CommonHit_Heavy": (hit_heavy, False),
    "UB_Sfx_CommonBlock_Default": (block, False),
    "UB_Sfx_CommonGuardBreak_Default": (guard_break, False),
    "UB_Sfx_CommonParry_Default": (parry, False),
    "UB_Sfx_CommonRelease_Default": (release, False),
    "UB_Sfx_UltReady_Default": (ult_ready, False),
    "UB_Sfx_CommonWhiff_Default": (whiff, False),
    "UB_Sfx_CommonWallImpact_Default": (wall_impact, False),
    "UB_Sfx_CommonKO_Default": (ko, False),
    "UB_Sfx_MatchCountdown_Tick": (cd_tick, False),
    "UB_Sfx_MatchCountdown_Fight": (cd_fight, False),
    "UB_Sfx_MatchRound_End": (round_end, False),
    "UB_Sfx_RubberBrawlerHeavy_Charge": (rb_heavy_charge, False),
    "UB_Sfx_RubberBrawlerSlingFist_Stretch": (rb_sling_stretch, False),
    "UB_Sfx_RubberBrawlerElasticGrapple_Stretch": (rb_grapple_stretch, False),
    "UB_Sfx_RubberBrawlerMeteorSpring_Compress": (rb_meteor_compress, False),
    "UB_Sfx_RubberBrawlerColossusFist_Inflate": (rb_colossus_inflate, False),
    "UB_Sfx_RubberBrawlerM1_Swing": (rb_m1_swing, False),
    "UB_Sfx_RubberBrawlerM1_FinisherTwang": (rb_m1_twang, False),
    "UB_Sfx_RubberBrawlerDash_Twang": (rb_dash_twang, False),
    "UB_Sfx_RubberBrawlerSlingFist_Snap": (rb_sling_snap, False),
    "UB_Sfx_RubberBrawlerElasticGrapple_Snap": (rb_grapple_snap, False),
    "UB_Sfx_RubberBrawlerSpringBarrage_Loop": (rb_barrage_loop, True),
    "UB_Sfx_RubberBrawlerMeteorSpring_Impact": (rb_meteor_impact, False),
    "UB_Sfx_RubberBrawlerColossusFist_Impact": (rb_colossus_impact, False),
    "UB_Sfx_RubberBrawlerSpawn_Bounce": (rb_spawn_bounce, False),
    "UB_Sfx_RubberBrawlerDeath_Default": (rb_death, False),
    "UB_Sfx_VoidSorcererHeavy_Charge": (vs_heavy_charge, False),
    "UB_Sfx_VoidSorcererPullOrb_Hum": (vs_hum_loop, True),
    "UB_Sfx_VoidSorcererVoidStep_Zip": (vs_zip, False),
    "UB_Sfx_VoidSorcererFracture_Crackle": (vs_crackle, False),
    "UB_Sfx_VoidSorcererImplosion_Charge": (vs_implosion_charge, False),
    "UB_Sfx_VoidSorcererM1_Swing": (vs_m1_swing, False),
    "UB_Sfx_VoidSorcererDash_Zip": (vs_dash_zip, False),
    "UB_Sfx_VoidSorcererRepulseWave_Blast": (vs_repulse_blast, False),
    "UB_Sfx_VoidSorcererFracture_Shatter": (vs_fracture_shatter, False),
    "UB_Sfx_VoidSorcererImplosion_Release": (vs_implosion_release, False),
    "UB_Sfx_VoidSorcererSpawn_Rift": (vs_spawn_rift, False),
    "UB_Sfx_VoidSorcererDeath_Default": (vs_death, False),
}

# Sons P1 (alpha-assets.md) : télégraphie et lisibilité, bloquants pour la sortie de l'Alpha.
P1 = {
    "UB_Sfx_Placeholder_Blip", "UB_Sfx_CommonHit_Light", "UB_Sfx_CommonHit_Heavy", "UB_Sfx_CommonBlock_Default",
    "UB_Sfx_CommonGuardBreak_Default", "UB_Sfx_CommonParry_Default", "UB_Sfx_CommonRelease_Default",
    "UB_Sfx_UltReady_Default", "UB_Sfx_RubberBrawlerHeavy_Charge", "UB_Sfx_RubberBrawlerSlingFist_Stretch",
    "UB_Sfx_RubberBrawlerElasticGrapple_Stretch", "UB_Sfx_RubberBrawlerMeteorSpring_Compress",
    "UB_Sfx_RubberBrawlerColossusFist_Inflate", "UB_Sfx_VoidSorcererHeavy_Charge", "UB_Sfx_VoidSorcererPullOrb_Hum",
    "UB_Sfx_VoidSorcererVoidStep_Zip", "UB_Sfx_VoidSorcererFracture_Crackle", "UB_Sfx_VoidSorcererImplosion_Charge",
}  # fmt: skip


def render(sound_id: str) -> np.ndarray:
    fn, loop = SOUNDS[sound_id]
    rng = np.random.default_rng(zlib.crc32(sound_id.encode()))
    x = np.asarray(fn(rng), dtype=float)
    # fondus de 3 ms (pas de clic) ; pas de fondu d'entrée sur une boucle pour garder la continuité
    ramp = n(0.003)
    if not loop:
        x[:ramp] *= np.linspace(0, 1, ramp)
        x[-ramp:] *= np.linspace(1, 0, ramp)
    x = x - (0.0 if loop else np.mean(x))
    peak = np.max(np.abs(x))
    return x / peak * 10 ** (PEAK_DBFS / 20) if peak > 0 else x


def write_wav(path: Path, x: np.ndarray) -> None:
    data = (np.clip(x, -1, 1) * 32767).astype("<i2").tobytes()
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data)


def stats(x: np.ndarray) -> dict:
    return {
        "duree_s": round(len(x) / SR, 3),
        "pic_dbfs": round(float(20 * np.log10(np.max(np.abs(x)))), 2),
        "rms_dbfs": round(float(20 * np.log10(np.sqrt(np.mean(x**2)))), 2),
    }


def main(argv=None) -> int:
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--out", default=str(ROOT / "assets" / "source" / "audio"))
    p.add_argument("--only", nargs="*")
    p.add_argument("--report", help="écrit les mesures en JSON")
    args = p.parse_args(argv)
    out = Path(args.out)
    out.mkdir(parents=True, exist_ok=True)
    report = {}
    for sound_id in args.only or SOUNDS:
        x = render(sound_id)
        write_wav(out / f"{sound_id}.wav", x)
        report[sound_id] = stats(x) | {"boucle": SOUNDS[sound_id][1], "priorite": "P1" if sound_id in P1 else "P2"}
        print(f"{sound_id:48s} {report[sound_id]}")
    if args.report:
        Path(args.report).write_text(json.dumps(report, indent=1, sort_keys=True), encoding="utf-8")
    return 0


if __name__ == "__main__":
    sys.exit(main())
