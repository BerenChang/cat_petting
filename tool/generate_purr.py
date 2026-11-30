"""Generate an original, seamless purr loop; requires numpy."""
from pathlib import Path
import wave
import numpy as np

rate, duration = 44100, 8
count = rate * duration
t = np.arange(count) / rate
rng = np.random.default_rng(521)
freq = np.fft.rfftfreq(count, 1 / rate)

def noise_band(low, high):
    phases = rng.uniform(-np.pi, np.pi, len(freq))
    spectrum = np.exp(1j * phases)
    spectrum *= (1 - np.exp(-(freq / low) ** 4)) * np.exp(-(freq / high) ** 4)
    spectrum[0] = 0
    signal = np.fft.irfft(spectrum, n=count)
    return signal / np.std(signal)

# A low laryngeal roll with warm harmonics and filtered breath noise. All slow
# oscillators complete whole cycles over eight seconds, as does the FFT noise.
phase = 2 * np.pi * 24 * t + .16 * np.sin(2 * np.pi * .5 * t)
pulse = (.5 + .5 * np.sin(phase)) ** 3
breath = .65 + .22 * np.sin(2 * np.pi * .25 * t) + .05 * np.sin(2 * np.pi * .5 * t)
body = np.sin(phase) + .32 * np.sin(phase * 2 + .4) + .13 * np.sin(phase * 3 + .8)
texture = noise_band(90, 950)
air = noise_band(450, 1700)
signal = breath * (.22 * body + .34 * texture * (.2 + .8 * pulse) + .025 * air)
# Match the exact endpoints without applying an audible silence at the seam.
signal -= np.linspace(0, signal[-1] - signal[0], count)
signal *= .78 / np.max(np.abs(signal))
encoded = np.round(signal * 32767).astype('<i2')
path = Path('assets/audio/purr.wav')
with wave.open(str(path), 'wb') as output:
    output.setnchannels(1)
    output.setsampwidth(2)
    output.setframerate(rate)
    output.writeframes(encoded.tobytes())
assert abs(int(encoded[-1]) - int(encoded[0])) <= 1
assert np.max(np.abs(encoded.astype(np.int32))) < 32767
print(f'{path}: {duration}s mono PCM, peak {np.max(np.abs(signal)):.2f}, RMS {np.sqrt(np.mean(signal**2)):.3f}, seamless endpoints')
