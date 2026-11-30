# Purr audio

`purr.wav` is an original synthesized purr generated for Little Purr by
`tool/generate_purr.py`. No third-party recording is included.

Eight seconds, mono, 44.1 kHz, signed 16-bit PCM. The 24 Hz laryngeal pulse,
warm harmonics, periodic filtered breath noise and slow breathing envelope
are constructed to loop without a hard discontinuity. Playback fades in/out
with contact. This is a synthesized purr, not a recorded animal.

Regenerate with Python and numpy installed:
`python tool/generate_purr.py`
