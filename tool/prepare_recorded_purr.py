"""Prepare three seamless mixes of public-domain recordings (no synthesis).

Requires numpy, scipy, soundfile. See assets/audio/README.md for provenance.
"""
from pathlib import Path
import numpy as np
import soundfile as sf
import imageio_ffmpeg
import subprocess
from scipy.signal import butter, sosfiltfilt, resample_poly
from math import gcd

ROOT = Path(__file__).resolve().parents[1]
RATE = 44100

def load(name):
    source = ROOT / 'assets/audio/source' / name
    decoded = subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), '-v', 'error', '-i', str(source),
        '-f', 'f32le', '-ac', '1', '-ar', str(RATE), '-'], check=True, capture_output=True).stdout
    data, rate = np.frombuffer(decoded, dtype='<f4').astype(float), RATE
    if data.ndim > 1:
        data = data.mean(axis=1)
    divisor = gcd(rate, RATE)
    data = resample_poly(data, RATE // divisor, rate // divisor)
    data -= data.mean()
    data = sosfiltfilt(butter(3, [35, 4500], fs=RATE, btype='bandpass', output='sos'), data)
    return data / max(np.sqrt(np.mean(data ** 2)), .0001)

def loop(data):
    # Overlap the recording end and beginning rather than silencing the seam.
    overlap = int(RATE * .45)
    blend = np.linspace(0, 1, overlap)
    cross = data[-overlap:] * (1 - blend) + data[:overlap] * blend
    return np.concatenate([cross, data[overlap:-overlap]])

bertie = loop(load('bertie.ogg')[int(.5 * RATE):int(8.1 * RATE)])
whiskers = loop(load('whiskers.ogg')[int(.7 * RATE):int(10.1 * RATE)])
# Quiet breath texture extracted from the real Whiskers recording, with its
# natural inhalation/exhalation envelope retained. It is not generated noise.
breath = sosfiltfilt(butter(3, [650, 2400], fs=RATE, btype='bandpass', output='sos'), whiskers)
breath /= max(np.sqrt(np.mean(breath ** 2)), .0001)
for i, (main, secondary) in enumerate([(bertie, whiskers), (whiskers, bertie), (bertie, whiskers)]):
    n = RATE * 16
    primary = np.resize(np.roll(main, i * RATE), n)
    accent = np.resize(np.roll(secondary, (i + 1) * RATE), n)
    air = np.resize(np.roll(breath, i * RATE // 2), n)
    mix = primary + accent * [.13, .1, .24][i] + air * .055
    mix = loop(mix)
    mix *= min(.82 / max(abs(mix)), .13 / np.sqrt(np.mean(mix ** 2)))
    target = ROOT / 'assets/audio' / ('purr.wav' if i == 0 else f'purr-{i+1}.wav')
    sf.write(target, mix, RATE, subtype='PCM_16')
    print(target.name, f'{len(mix)/RATE:.2f}s peak={max(abs(mix)):.3f} rms={np.sqrt(np.mean(mix**2)):.3f}')
