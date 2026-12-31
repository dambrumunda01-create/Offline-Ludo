#!/usr/bin/env python3
"""Generate warm, crisp, royalty-free offline WAV sound effects for Offline Ludo.

Uses only Python standard library modules (`math`, `os`, `random`, `struct`, `wave`).
Outputs 16-bit mono 44100 Hz PCM WAV files stored in `assets/sounds/` for cleaner
high-frequency sparkle and woody transients with zero external audio dependencies.
"""

from __future__ import annotations

import math
import os
import random
import struct
import wave

SAMPLE_RATE = 44100
OUT_DIR = os.path.join(os.path.dirname(os.path.dirname(__file__)), "assets", "sounds")


def write_wav(filename: str, samples: list[float]) -> None:
    os.makedirs(OUT_DIR, exist_ok=True)
    path = os.path.join(OUT_DIR, filename)
    peak = max((abs(s) for s in samples), default=1.0)
    scale = 0.90 / max(peak, 1e-6) if peak > 0.90 else 1.0
    frames = bytearray()
    for s in samples:
        clamped = max(-1.0, min(1.0, s * scale))
        frames.extend(struct.pack("<h", int(clamped * 32767)))
    with wave.open(path, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SAMPLE_RATE)
        wf.writeframes(bytes(frames))


def mix_into(buf: list[float], start_sec: float, chunk: list[float], gain: float = 1.0) -> None:
    start_idx = int(start_sec * SAMPLE_RATE)
    for i, val in enumerate(chunk):
        idx = start_idx + i
        if 0 <= idx < len(buf):
            buf[idx] += val * gain


def lowpass(samples: list[float], alpha: float) -> list[float]:
    out: list[float] = []
    prev = 0.0
    for s in samples:
        prev = prev + alpha * (s - prev)
        out.append(prev)
    return out


def env_ad(i: int, total: int, attack_ms: float = 2.5, decay_exp: float = 2.6) -> float:
    attack_n = max(1, int(SAMPLE_RATE * attack_ms / 1000.0))
    if i < attack_n:
        return i / attack_n
    rem = (total - i) / max(1, total - attack_n)
    return max(0.0, rem) ** decay_exp


def synth_tone(
    f0: float,
    f1: float,
    duration_sec: float,
    gain: float = 0.55,
    h2: float = 0.14,
    h3: float = 0.05,
    attack_ms: float = 2.5,
    decay_exp: float = 2.6,
) -> list[float]:
    n = max(1, int(duration_sec * SAMPLE_RATE))
    phase = 0.0
    out: list[float] = []
    for i in range(n):
        t = i / max(1, n - 1)
        # Slight exponential curve feels more musical than linear pitch ramps.
        freq = f0 * ((max(f1, 1.0) / max(f0, 1.0)) ** t)
        phase += 2.0 * math.pi * freq / SAMPLE_RATE
        sig = math.sin(phase) + h2 * math.sin(2.0 * phase) + h3 * math.sin(3.0 * phase)
        out.append(sig * env_ad(i, n, attack_ms=attack_ms, decay_exp=decay_exp) * gain)
    return out


def synth_wood_clack(rng: random.Random, duration_sec: float, freq: float, gain: float) -> list[float]:
    """Short woody cup/die click-clack using dual resonant body tones + filtered transient."""
    n = max(1, int(duration_sec * SAMPLE_RATE))
    raw_noise = [rng.uniform(-1.0, 1.0) for _ in range(n)]
    crisp = lowpass(raw_noise, 0.34)
    p1 = 0.0
    p2 = 0.0
    out: list[float] = []
    for i in range(n):
        t = i / max(1, n - 1)
        p1 += 2.0 * math.pi * (freq * (1.0 - 0.18 * t)) / SAMPLE_RATE
        p2 += 2.0 * math.pi * (freq * 1.92 * (1.0 - 0.24 * t)) / SAMPLE_RATE
        env = env_ad(i, n, attack_ms=1.0, decay_exp=4.2)
        body = 0.58 * math.sin(p1) + 0.26 * math.sin(p2) + 0.35 * crisp[i]
        out.append(body * env * gain)
    return out


def generate_dice_roll() -> list[float]:
    # Lively wooden dice rattle with natural irregular bounces settling to a firm final tap.
    rng = random.Random(108)
    buf = [0.0] * int(0.40 * SAMPLE_RATE)
    hits = [
        (0.000, 0.036, 760.0, 0.42),
        (0.048, 0.032, 1080.0, 0.54),
        (0.095, 0.038, 690.0, 0.62),
        (0.145, 0.030, 1240.0, 0.50),
        (0.198, 0.036, 840.0, 0.66),
        (0.258, 0.034, 1020.0, 0.56),
        (0.312, 0.052, 610.0, 0.80),
    ]
    for start, dur, freq, gain in hits:
        mix_into(buf, start, synth_wood_clack(rng, dur, freq, gain))
    return buf


def generate_step_hop() -> list[float]:
    # Warm wooden marimba tap with delicate upper harmonic.
    buf = [0.0] * int(0.082 * SAMPLE_RATE)
    mix_into(buf, 0.0, synth_tone(520.0, 392.0, 0.072, gain=0.52, h2=0.18, h3=0.04, attack_ms=1.5, decay_exp=3.4))
    mix_into(buf, 0.0, synth_tone(1040.0, 880.0, 0.025, gain=0.22, h2=0.0, h3=0.0, attack_ms=1.0, decay_exp=4.2))
    return buf


def generate_token_unlock() -> list[float]:
    # Bright elastic pop + joyful ascending sparkle.
    buf = [0.0] * int(0.24 * SAMPLE_RATE)
    mix_into(buf, 0.00, synth_tone(260.0, 820.0, 0.12, gain=0.62, h2=0.16, attack_ms=1.8, decay_exp=2.3))
    mix_into(buf, 0.07, synth_tone(783.99, 1174.66, 0.14, gain=0.40, h2=0.14, attack_ms=2.5, decay_exp=2.4))
    return buf


def generate_safe_star() -> list[float]:
    # Crystalline two-tone safe-star bell chime (A5 + E6 + airy overtone).
    buf = [0.0] * int(0.36 * SAMPLE_RATE)
    mix_into(buf, 0.00, synth_tone(880.0, 880.0, 0.34, gain=0.40, h2=0.12, h3=0.05, attack_ms=2.5, decay_exp=2.4))
    mix_into(buf, 0.035, synth_tone(1318.5, 1318.5, 0.30, gain=0.34, h2=0.08, h3=0.03, attack_ms=2.5, decay_exp=2.6))
    mix_into(buf, 0.070, synth_tone(1760.0, 1760.0, 0.24, gain=0.16, h2=0.0, h3=0.0, attack_ms=3.0, decay_exp=3.0))
    return buf


def generate_capture() -> list[float]:
    # Punchy sub-bass thud + crisp slap crack + downward air whoosh.
    rng = random.Random(21)
    n = int(0.38 * SAMPLE_RATE)
    raw = [rng.uniform(-1.0, 1.0) for _ in range(n)]
    whoosh = lowpass(raw, 0.22)
    buf = [0.0] * n
    for i in range(n):
        t = i / max(1, n - 1)
        env = math.sin(math.pi * min(1.0, t / 0.78)) * ((1.0 - t) ** 1.4)
        buf[i] += whoosh[i] * env * 0.44
    mix_into(buf, 0.00, synth_wood_clack(rng, 0.035, 1480.0, 0.55))
    mix_into(buf, 0.03, synth_tone(195.0, 48.0, 0.26, gain=0.82, h2=0.28, h3=0.08, attack_ms=1.5, decay_exp=2.0))
    return buf


def generate_home_entry() -> list[float]:
    # Lush ascending C major-9th bell arpeggio (C5 - E5 - G5 - B5 - D6).
    buf = [0.0] * int(0.62 * SAMPLE_RATE)
    notes = [
        (0.00, 523.25, 0.28, 0.40),
        (0.07, 659.25, 0.28, 0.42),
        (0.14, 783.99, 0.30, 0.44),
        (0.21, 987.77, 0.32, 0.42),
        (0.28, 1174.66, 0.34, 0.48),
    ]
    for start, freq, dur, gain in notes:
        mix_into(buf, start, synth_tone(freq, freq, dur, gain=gain, h2=0.14, h3=0.04, attack_ms=2.5, decay_exp=2.3))
    return buf


def generate_undo() -> list[float]:
    # Smooth velvet reverse-sweep blip.
    n = int(0.21 * SAMPLE_RATE)
    buf = synth_tone(660.0, 290.0, 0.18, gain=0.52, h2=0.08, h3=0.02, attack_ms=14.0, decay_exp=2.2)
    if len(buf) < n:
        buf.extend([0.0] * (n - len(buf)))
    mix_into(buf, 0.03, synth_tone(480.0, 240.0, 0.14, gain=0.20, h2=0.0, h3=0.0, attack_ms=8.0, decay_exp=2.5))
    return buf


def generate_button_tap() -> list[float]:
    # Warm tactile pop-click for chunky glossy buttons.
    return synth_tone(720.0, 440.0, 0.046, gain=0.34, h2=0.10, h3=0.0, attack_ms=1.2, decay_exp=3.6)


def generate_invalid_move() -> list[float]:
    # Soft double woody knock.
    rng = random.Random(9)
    buf = [0.0] * int(0.16 * SAMPLE_RATE)
    mix_into(buf, 0.00, synth_wood_clack(rng, 0.052, 260.0, 0.50))
    mix_into(buf, 0.072, synth_wood_clack(rng, 0.058, 210.0, 0.48))
    return buf


def generate_match_win() -> list[float]:
    # Joyful upbeat celebratory chime fanfare.
    buf = [0.0] * int(1.25 * SAMPLE_RATE)
    melody = [
        (0.00, 523.25, 0.20, 0.44),
        (0.11, 659.25, 0.20, 0.44),
        (0.22, 783.99, 0.20, 0.46),
        (0.33, 1046.50, 0.24, 0.50),
        (0.47, 783.99, 0.16, 0.36),
        (0.58, 1046.50, 0.64, 0.58),
    ]
    for start, freq, dur, gain in melody:
        mix_into(buf, start, synth_tone(freq, freq, dur, gain=gain, h2=0.18, h3=0.06, attack_ms=3.0, decay_exp=2.0))
    # Shimmering C major chord under the final note.
    for chord_freq, gain in [(523.25, 0.24), (659.25, 0.24), (783.99, 0.22), (1318.51, 0.18)]:
        mix_into(buf, 0.58, synth_tone(chord_freq, chord_freq, 0.64, gain=gain, h2=0.08, h3=0.02, attack_ms=6.0, decay_exp=2.1))
    return buf


def main() -> None:
    generators = {
        "dice_roll.wav": generate_dice_roll,
        "step_hop.wav": generate_step_hop,
        "token_unlock.wav": generate_token_unlock,
        "safe_star.wav": generate_safe_star,
        "capture.wav": generate_capture,
        "home_entry.wav": generate_home_entry,
        "undo.wav": generate_undo,
        "button_tap.wav": generate_button_tap,
        "invalid_move.wav": generate_invalid_move,
        "match_win.wav": generate_match_win,
    }
    for filename, fn in generators.items():
        write_wav(filename, fn())
    print(f"Generated {len(generators)} upgraded 44.1kHz WAV files in {OUT_DIR}")


if __name__ == "__main__":
    main()
