#!/usr/bin/env python3
"""Synthesize the original critical-alert tones bundled with ntfy.

The tones are generated from first principles (sine oscillators, envelopes, and
simple modulation). They contain no third-party samples, so they can be
redistributed under this project's MIT license.

Output is Core Audio Format (.caf) with 16-bit little-endian linear PCM, mono,
44100 Hz, and a duration of about two seconds — all within Apple's custom
notification sound limits (supported codec, .caf/.aiff/.wav, under 30 seconds).

Usage:
    python3 scripts/generate-critical-alert-tones.py
"""

from __future__ import annotations

import math
import os
import struct

SAMPLE_RATE = 44100
AMPLITUDE = 0.72
OUTPUT_DIR = os.path.join(os.path.dirname(__file__), "..", "ntfy", "Sounds")


def clamp_sample(value: float) -> int:
    value = max(-1.0, min(1.0, value))
    return int(round(value * 32767.0))


def envelope(index: int, total: int, attack: float = 0.01, release: float = 0.08) -> float:
    t = index / SAMPLE_RATE
    duration = total / SAMPLE_RATE
    if t < attack:
        return t / attack
    remaining = duration - t
    if remaining < release:
        return max(0.0, remaining / release)
    return 1.0


def write_caf(path: str, samples: list[float]) -> None:
    """Write a CAF file with 16-bit little-endian linear PCM."""
    pcm = b"".join(struct.pack("<h", clamp_sample(s)) for s in samples)
    # CAF integers are big-endian. Linear PCM in CAF is big-endian unless the
    # little-endian flag is set; that flag layout is not the same as
    # AudioStreamBasicDescription.
    desc = struct.pack(">d", float(SAMPLE_RATE))
    desc += b"lpcm"
    desc += struct.pack(">I", 2)  # kCAFLinearPCMFormatFlagIsLittleEndian
    desc += struct.pack(">I", 2)  # bytes per packet
    desc += struct.pack(">I", 1)  # frames per packet
    desc += struct.pack(">I", 1)  # channels per frame
    desc += struct.pack(">I", 16)  # bits per channel
    data = struct.pack(">I", 0) + pcm  # mEditCount + audio
    with open(path, "wb") as caf:
        caf.write(b"caff" + struct.pack(">HH", 1, 0))
        caf.write(b"desc" + struct.pack(">q", len(desc)) + desc)
        caf.write(b"data" + struct.pack(">q", len(data)) + data)


def tone_chime() -> list[float]:
    """Two-note chime: C6 then G6, each with a short decay."""
    notes = [(1046.50, 0.0, 0.85), (1567.98, 0.55, 1.15)]
    total = int(SAMPLE_RATE * 1.8)
    samples = [0.0] * total
    for freq, start, length in notes:
        start_i = int(start * SAMPLE_RATE)
        length_i = int(length * SAMPLE_RATE)
        for i in range(length_i):
            idx = start_i + i
            if idx >= total:
                break
            t = i / SAMPLE_RATE
            decay = math.exp(-3.2 * t)
            samples[idx] += AMPLITUDE * decay * math.sin(2.0 * math.pi * freq * t)
    return [s * envelope(i, total) for i, s in enumerate(samples)]


def tone_alarm() -> list[float]:
    """Four short mid-high beeps with gaps, like a classic alarm."""
    total = int(SAMPLE_RATE * 2.0)
    samples = [0.0] * total
    beep = int(SAMPLE_RATE * 0.18)
    gap = int(SAMPLE_RATE * 0.14)
    freq = 880.0
    cursor = int(SAMPLE_RATE * 0.05)
    for _ in range(4):
        for i in range(beep):
            idx = cursor + i
            if idx >= total:
                break
            t = i / SAMPLE_RATE
            samples[idx] = AMPLITUDE * envelope(i, beep, 0.008, 0.03) * math.sin(2.0 * math.pi * freq * t)
        cursor += beep + gap
    return samples


def tone_pulse() -> list[float]:
    """Low pulse: 440 Hz carrier amplitude-modulated at 6 Hz."""
    total = int(SAMPLE_RATE * 2.0)
    samples = []
    for i in range(total):
        t = i / SAMPLE_RATE
        mod = 0.35 + 0.65 * (0.5 + 0.5 * math.sin(2.0 * math.pi * 6.0 * t))
        samples.append(AMPLITUDE * envelope(i, total) * mod * math.sin(2.0 * math.pi * 440.0 * t))
    return samples


def tone_siren() -> list[float]:
    """Two-tone siren alternating 700 Hz and 980 Hz."""
    total = int(SAMPLE_RATE * 2.0)
    samples = []
    for i in range(total):
        t = i / SAMPLE_RATE
        freq = 700.0 if int(t * 4.0) % 2 == 0 else 980.0
        samples.append(AMPLITUDE * envelope(i, total, 0.02, 0.08) * math.sin(2.0 * math.pi * freq * t))
    return samples


def tone_bell() -> list[float]:
    """Struck bell: fundamental plus decaying harmonics."""
    total = int(SAMPLE_RATE * 2.2)
    partials = [(523.25, 1.0, 2.4), (1046.50, 0.45, 3.4), (1569.75, 0.22, 4.6), (2093.00, 0.12, 6.0)]
    samples = []
    for i in range(total):
        t = i / SAMPLE_RATE
        value = 0.0
        for freq, amp, decay in partials:
            value += amp * math.exp(-decay * t) * math.sin(2.0 * math.pi * freq * t)
        samples.append(AMPLITUDE * envelope(i, total, 0.004, 0.12) * value / 1.4)
    return samples


TONES = {
    "ntfy-chime": tone_chime,
    "ntfy-alarm": tone_alarm,
    "ntfy-pulse": tone_pulse,
    "ntfy-siren": tone_siren,
    "ntfy-bell": tone_bell,
}


def main() -> None:
    os.makedirs(OUTPUT_DIR, exist_ok=True)
    for name, factory in TONES.items():
        samples = factory()
        caf_path = os.path.normpath(os.path.join(OUTPUT_DIR, f"{name}.caf"))
        write_caf(caf_path, samples)
        duration = len(samples) / SAMPLE_RATE
        print(f"wrote {caf_path} ({duration:.2f}s, {len(samples)} frames)")


if __name__ == "__main__":
    main()
