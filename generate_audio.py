#!/usr/bin/env python3
"""Generate WILDBOUND's ambient beds and sound effects procedurally.

All audio is synthesized with numpy and encoded to Ogg Vorbis with ffmpeg, so
the repository contains no third-party samples. Re-run this script to tweak or
replace any sound:

    python3 tools/generate_audio.py
"""
from __future__ import annotations

import os
import subprocess
import wave

import numpy as np

SR = 44100
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "audio")
RNG = np.random.default_rng(20261212)


def fft_filter(x: np.ndarray, low: float | None = None, high: float | None = None) -> np.ndarray:
    spec = np.fft.rfft(x)
    freqs = np.fft.rfftfreq(len(x), 1.0 / SR)
    gain = np.ones_like(freqs)
    if low is not None:
        gain *= 1.0 / np.sqrt(1.0 + (freqs / low) ** 4)
    if high is not None:
        gain *= 1.0 / np.sqrt(1.0 + (high / np.maximum(freqs, 1e-6)) ** 4)
    return np.fft.irfft(spec * gain, n=len(x))


def env(n: int, attack: float, decay: float) -> np.ndarray:
    t = np.arange(n) / SR
    a = np.clip(t / max(attack, 1e-4), 0, 1)
    d = np.exp(-np.maximum(t - attack, 0) / max(decay, 1e-4))
    return a * d


def noise(seconds: float) -> np.ndarray:
    return RNG.standard_normal(int(seconds * SR))


def normalize(x: np.ndarray, peak: float = 0.85) -> np.ndarray:
    m = np.max(np.abs(x)) + 1e-9
    return (x / m) * peak


def fade_edges(x: np.ndarray, ms: float = 8.0) -> np.ndarray:
    n = int(SR * ms / 1000.0)
    if n * 2 >= len(x):
        return x
    ramp = np.linspace(0, 1, n)
    x[:n] *= ramp
    x[-n:] *= ramp[::-1]
    return x


def seamless(x: np.ndarray, seconds: float = 0.6) -> np.ndarray:
    """Cross-fade the end into the beginning for click-free looping."""
    n = int(SR * seconds)
    if n * 2 >= len(x):
        return x
    head = x[:n].copy()
    tail = x[-n:].copy()
    blend = np.linspace(0, 1, n)
    x = x[:-n]
    x[:n] = head * (1 - blend) + tail * blend
    return x


def save(name: str, x: np.ndarray, loop: bool = False) -> None:
    os.makedirs(OUT, exist_ok=True)
    x = normalize(x, 0.7 if loop else 0.9)
    x = fade_edges(x) if not loop else seamless(x)
    wav_path = os.path.join(OUT, name + ".wav")
    ogg_path = os.path.join(OUT, name + ".ogg")
    pcm = (np.clip(x, -1, 1) * 32767).astype(np.int16)
    with wave.open(wav_path, "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(SR)
        f.writeframes(pcm.tobytes())
    subprocess.run(
        ["ffmpeg", "-y", "-loglevel", "error", "-i", wav_path, "-c:a", "libvorbis", "-q:a", "4", ogg_path],
        check=True,
    )
    os.remove(wav_path)
    print(f"wrote {ogg_path} ({len(x) / SR:.1f}s)")


def chirp(start: np.ndarray, at: float, f0: float, f1: float, dur: float, amp: float = 0.25) -> None:
    n = int(dur * SR)
    t = np.arange(n) / SR
    f = np.linspace(f0, f1, n)
    phase = 2 * np.pi * np.cumsum(f) / SR
    tone = np.sin(phase) * env(n, 0.01, dur * 0.45) * amp
    i = int(at * SR)
    if i + n < len(start):
        start[i:i + n] += tone


def forest_day(seconds: float = 32.0) -> np.ndarray:
    x = fft_filter(noise(seconds), low=500) * 0.18
    x *= 0.7 + 0.3 * np.sin(np.linspace(0, 6 * np.pi, len(x)))
    for _ in range(46):
        at = RNG.uniform(0, seconds - 0.6)
        base = RNG.uniform(2200, 3800)
        notes = RNG.integers(2, 5)
        for k in range(notes):
            chirp(x, at + k * 0.09, base * RNG.uniform(0.92, 1.08), base * RNG.uniform(0.75, 1.2), 0.07, 0.16)
    # A distant woodpecker pattern.
    for _ in range(3):
        at = RNG.uniform(1, seconds - 2)
        for k in range(6):
            chirp(x, at + k * 0.07, 900, 700, 0.04, 0.12)
    return x


def forest_night(seconds: float = 32.0) -> np.ndarray:
    x = fft_filter(noise(seconds), low=280) * 0.12
    # Crickets: repeating high pulses in a few stereo-less "individuals".
    for _ in range(7):
        at = RNG.uniform(0, seconds - 4)
        rate = RNG.uniform(2.2, 3.6)
        freq = RNG.uniform(3800, 5200)
        for k in range(int(4 * rate)):
            chirp(x, at + k / rate, freq, freq * 0.98, 0.035, 0.08)
    # Occasional owl-like low call.
    chirp(x, seconds * 0.55, 380, 300, 0.5, 0.12)
    chirp(x, seconds * 0.55 + 0.6, 360, 290, 0.45, 0.09)
    return x


def river(seconds: float = 24.0) -> np.ndarray:
    brown = np.cumsum(noise(seconds))
    brown -= np.linspace(brown[0], brown[-1], len(brown))
    x = fft_filter(brown, low=1400, high=90) * 0.5
    x += fft_filter(noise(seconds), low=4000, high=600) * 0.12
    x *= 0.8 + 0.2 * np.sin(np.linspace(0, 18 * np.pi, len(x)) + 1.3)
    for _ in range(14):
        at = RNG.uniform(0, seconds - 0.2)
        chirp(x, at, RNG.uniform(500, 1100), RNG.uniform(250, 500), 0.05, 0.04)
    return x


def wind(seconds: float = 24.0) -> np.ndarray:
    x = fft_filter(noise(seconds), low=240) * 0.9
    t = np.linspace(0, 1, len(x))
    x *= 0.55 + 0.45 * np.sin(2 * np.pi * 2.0 * t + 0.8) * 0.5 + 0.2
    return x


def rain(seconds: float = 20.0) -> np.ndarray:
    x = fft_filter(noise(seconds), low=9000, high=300) * 0.75
    x *= 0.9 + 0.1 * np.sin(np.linspace(0, 40 * np.pi, len(x)))
    return x


def fire(seconds: float = 16.0) -> np.ndarray:
    x = fft_filter(noise(seconds), low=900, high=80) * 0.25
    for _ in range(90):
        at = RNG.uniform(0, seconds - 0.15)
        n = int(RNG.uniform(0.01, 0.06) * SR)
        i = int(at * SR)
        crackle = RNG.standard_normal(n) * np.exp(-np.linspace(0, 6, n)) * RNG.uniform(0.1, 0.5)
        x[i:i + n] += crackle
    return x


def footstep(seed: int) -> np.ndarray:
    r = np.random.default_rng(seed)
    n = int(0.2 * SR)
    x = fft_filter(r.standard_normal(n), low=1200, high=70) * env(n, 0.004, 0.05)
    return x


def water_step() -> np.ndarray:
    n = int(0.32 * SR)
    x = fft_filter(RNG.standard_normal(n), low=4200, high=250) * env(n, 0.01, 0.09)
    x += np.sin(2 * np.pi * 260 * np.arange(n) / SR) * env(n, 0.005, 0.05) * 0.3
    return x


def pluck(freq: float, seconds: float = 0.35) -> np.ndarray:
    n = int(seconds * SR)
    t = np.arange(n) / SR
    x = np.sin(2 * np.pi * freq * t) * env(n, 0.003, 0.12)
    x += np.sin(2 * np.pi * freq * 2.01 * t) * env(n, 0.003, 0.06) * 0.35
    return x


def make_sfx() -> None:
    for i in range(4):
        save(f"footstep_grass_{i + 1}", footstep(100 + i))
    save("footstep_water", water_step())
    n = int(0.25 * SR)
    t = np.arange(n) / SR
    sweep = np.sin(2 * np.pi * np.cumsum(np.linspace(420, 160, n)) / SR)
    save("jump", sweep * env(n, 0.005, 0.08) + fft_filter(RNG.standard_normal(n), low=800) * 0.15)
    n = int(0.32 * SR)
    thud = np.sin(2 * np.pi * 85 * np.arange(n) / SR) * env(n, 0.002, 0.06)
    save("land", thud + fft_filter(RNG.standard_normal(n), low=600) * env(n, 0.002, 0.04) * 0.4)
    save("pickup", np.concatenate([pluck(880, 0.18), pluck(1320, 0.28)]) * 0.8)
    n = int(0.3 * SR)
    crunch = np.zeros(n)
    for k in range(4):
        at = int(k * 0.06 * SR)
        seg = RNG.standard_normal(int(0.035 * SR)) * np.exp(-np.linspace(0, 5, int(0.035 * SR)))
        crunch[at:at + len(seg)] += seg * 0.4
    save("eat", fft_filter(crunch, low=3000, high=200))
    n = int(0.35 * SR)
    hurt = np.sin(2 * np.pi * 130 * np.arange(n) / SR) * env(n, 0.005, 0.1)
    save("hurt", hurt + fft_filter(RNG.standard_normal(n), low=500) * 0.25)
    n = int(0.8 * SR)
    whoosh = fft_filter(RNG.standard_normal(n), low=1600, high=200) * env(n, 0.05, 0.2)
    save("fire_light", whoosh + fft_filter(fire(0.8), low=2000) * 0.4)
    chime = np.zeros(int(1.6 * SR))
    for k, f in enumerate([660, 880, 1100, 1320]):
    	tone = pluck(f, 1.4) * (0.8 - k * 0.12)
    	start = int(k * 0.12 * SR)
    	end = min(len(chime), start + len(tone))
    	chime[start:end] += tone[:end - start]
    save("discover", chime)
    n = int(0.25 * SR)
    save("error", np.sign(np.sin(2 * np.pi * 150 * np.arange(n) / SR)) * env(n, 0.002, 0.08) * 0.3)
    n = int(1.4 * SR)
    t = np.arange(n) / SR
    pad = (np.sin(2 * np.pi * 320 * t) + 0.6 * np.sin(2 * np.pi * 240 * t)) * env(n, 0.15, 0.5) * 0.3
    save("sleep", fft_filter(pad, low=800))
    n = int(0.07 * SR)
    click = np.sin(2 * np.pi * 1200 * np.arange(n) / SR) * env(n, 0.001, 0.012)
    save("ui_click", click)
    n = int(0.06 * SR)
    hover = np.sin(2 * np.pi * 800 * np.arange(n) / SR) * env(n, 0.001, 0.015) * 0.5
    save("ui_hover", hover)


if __name__ == "__main__":
    save("forest_day", forest_day(), loop=True)
    save("forest_night", forest_night(), loop=True)
    save("river_loop", river(), loop=True)
    save("wind_loop", wind(), loop=True)
    save("rain_loop", rain(), loop=True)
    save("fire_loop", fire(), loop=True)
    make_sfx()
