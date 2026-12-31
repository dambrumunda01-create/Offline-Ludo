#!/usr/bin/env python3
"""Generate clean, royalty-free offline WAV sound effects for Offline Ludo.

Uses only Python standard library modules (`math`, `os`, `random`, `struct`, `wave`).
All outputs are 16-bit mono 22050 Hz PCM WAV files stored in `assets/sounds/`.
"""

from __future__ import annotations

import math
import os
import random
import struct
import wave

SAMPLE_RATE = 22050
OUT_DIR = os.path.join(os.path.dirname(os.path.dirname(__file__)), "assets", "sounds")


def write_wav(filename: str, samples: list[float]) -> None:
    os.makedirs(OUT_DIR, exist_ok=True)
    path = os.path.join(OUT_DIR, filename)
    peak = max((abs(s) for s in samples), default=1.0)
    scale = 0.88 / max(peak, 1e-6) if peak > 0.88 else 1.0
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


def make_env(i: int, total: int, attack_ms: float = 4.0, release_exp: float = 2.2) -> float:
    attack_n = max(1, int(SAMPLE_RATE * attack_ms / 1000.0))
    if i < attack_n:
        return i / attack_n
    rem = (total - i) / max(1, total - attack_n)
    return max(0.0, rem) ** release_exp


def synth_tone(
    freq_start: float,
    freq_end: float,
    duration_sec: float,
    gain: float = 0.6,
    harmonic: float = 0.18,
    attack_ms: float = 3.0,
    release_exp: float = 2.4,
) -> list[float]:
    n = max(1, int(duration_sec * SAMPLE_RATE))
    phase = 0.0
    out: list[float] = []
    for i in range(n):
        t = i / max(1, n - 1)
        freq = freq_start + (freq_end - freq_start) * t
        phase += 2.0 * math.pi * freq / SAMPLE_RATE
        sample = math.sin(phase) + harmonic * math.sin(2.0 * phase)
        env = make_env(i, n, attack_ms=attack_ms, release_exp=release_exp)
        out.append(sample * env * gain)
    return out


def synth_click(rng: random.Random, duration_sec: float, center_freq: float, gain: float) -> list[float]:
    n = max(1, int(duration_sec * SAMPLE_RATE))
    out: list[float] = []
    phase = 0.0
    for i in range(n):
        t = i / max(1, n - 1)
        phase += 2.0 * math.pi * center_freq * (1.0 - 0.35 * t) / SAMPLE_RATE
        noise = rng.uniform(-1.0, 1.0)
        env = make_env(i, n, attack_ms=1.5, release_exp=3.6)
        out.append((0.65 * math.sin(phase) + 0.35 * noise) * env * gain)
    return out


def generate_dice_roll() -> list[float]:
    rng = random.Random(42)
    buf = [0.0] * int(0.34 * SAMPLE_RATE)
    hits = [
        (0.00, 0.032, 920.0, 0.45),
        (0.055, 0.030, 1180.0, 0.55),
        (0.115, 0.035, 860.0, 0.62),
        (0.180, 0.032, 1320.0, 0.52),
        (0.245, 0.042, 740.0, 0.72),
    ]
    for start, dur, freq, gain in hits:
        mix_into(buf, start, synth_click(rng, dur, freq, gain))
    return buf


def generate_step_hop() -> list[float]:
    # Warm marimba/woodblock hop blip.
    return synth_tone(540.0, 390.0, 0.068, gain=0.48, harmonic=0.12, attack_ms=2.0, release_exp=3.0)


def generate_token_unlock() -> list[float]:
    # Rising cheerful pop/bubble sweep.
    buf = [0.0] * int(0.20 * SAMPLE_RATE)
    mix_into(buf, 0.0, synth_tone(290.0, 760.0, 0.14, gain=0.65, harmonic=0.15, attack_ms=2.5, release_exp=2.1))
    mix_into(buf, 0.08, synth_tone(784.0, 1046.5, 0.11, gain=0.35, harmonic=0.2, attack_ms=3.0, release_exp=2.5))
    return buf


def generate_safe_star() -> list[float]:
    # Gentle dual-harmonic bell chime (A5 + E6).
    buf = [0.0] * int(0.30 * SAMPLE_RATE)
    mix_into(buf, 0.0, synth_tone(880.0, 880.0, 0.28, gain=0.42, harmonic=0.10, attack_ms=4.0, release_exp=2.2))
    mix_into(buf, 0.03, synth_tone(1318.5, 1318.5, 0.25, gain=0.30, harmonic=0.06, attack_ms=4.0, release_exp=2.4))
    return buf


def generate_capture() -> list[float]:
    # Downward whoosh noise sweep + punchy low thud.
    rng = random.Random(7)
    duration = 0.34
    n = int(duration * SAMPLE_RATE)
    buf = [0.0] * n
    prev = 0.0
    for i in range(n):
        t = i / max(1, n - 1)
        alpha = 0.55 * (1.0 - 0.8 * t) + 0.08
        raw = rng.uniform(-1.0, 1.0)
        prev = prev + alpha * (raw - prev)
        env = math.sin(math.pi * min(1.0, t / 0.85)) * ((1.0 - t) ** 1.3)
        buf[i] += prev * env * 0.42
    mix_into(buf, 0.09, synth_tone(155.0, 52.0, 0.22, gain=0.78, harmonic=0.22, attack_ms=2.0, release_exp=2.0))
    return buf


def generate_home_entry() -> list[float]:
    # Ascending C major arpeggio chime (C5 - E5 - G5 - C6).
    buf = [0.0] * int(0.52 * SAMPLE_RATE)
    notes = [
        (0.00, 523.25, 0.24, 0.44),
        (0.08, 659.25, 0.24, 0.46),
        (0.16, 783.99, 0.26, 0.48),
        (0.24, 1046.50, 0.28, 0.54),
    ]
    for start, freq, dur, gain in notes:
        mix_into(buf, start, synth_tone(freq, freq, dur, gain=gain, harmonic=0.14, attack_ms=3.0, release_exp=2.3))
    return buf


def generate_undo() -> list[float]:
    # Soft reverse-feel descending blip.
    return synth_tone(640.0, 310.0, 0.18, gain=0.52, harmonic=0.08, attack_ms=10.0, release_exp=2.0)


def generate_button_tap() -> list[float]:
    # Subtle crisp UI tick.
    return synth_tone(780.0, 520.0, 0.042, gain=0.32, harmonic=0.05, attack_ms=1.5, release_exp=3.5)


def generate_invalid_move() -> list[float]:
    # Low muted double-tick.
    buf = [0.0] * int(0.14 * SAMPLE_RATE)
    mix_into(buf, 0.0, synth_tone(195.0, 155.0, 0.055, gain=0.45, harmonic=0.18, attack_ms=2.0, release_exp=3.0))
    mix_into(buf, 0.068, synth_tone(165.0, 130.0, 0.062, gain=0.42, harmonic=0.18, attack_ms=2.0, release_exp=3.0))
    return buf


def generate_match_win() -> list[float]:
    # Uplifting 5-note victory chime jingle (C5 - E5 - G5 - B5 - C6 chord).
    buf = [0.0] * int(1.12 * SAMPLE_RATE)
    melody = [
        (0.00, 523.25, 0.22, 0.45),
        (0.13, 659.25, 0.22, 0.46),
        (0.26, 783.99, 0.22, 0.48),
        (0.39, 987.77, 0.24, 0.45),
        (0.52, 1046.50, 0.56, 0.58),
    ]
    for start, freq, dur, gain in melody:
        mix_into(buf, start, synth_tone(freq, freq, dur, gain=gain, harmonic=0.18, attack_ms=4.0, release_exp=2.0))
    # Soft supporting harmony under final note.
    mix_into(buf, 0.52, synth_tone(523.25, 523.25, 0.56, gain=0.25, harmonic=0.08, attack_ms=8.0, release_exp=2.2))
    mix_into(buf, 0.52, synth_tone(659.25, 659.25, 0.56, gain=0.25, harmonic=0.08, attack_ms=8.0, release_exp=2.2))
    mix_into(buf, 0.52, synth_tone(783.99, 783.99, 0.56, gain=0.22, harmonic=0.08, attack_ms=8.0, release_exp=2.2))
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
    print(f"Generated {len(generators)} WAV files in {OUT_DIR}")


if __name__ == "__main__":
    main()
