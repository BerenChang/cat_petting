# Real purr recordings

The shipped WAV files use real animal recordings. Both sources were released into
the public domain by their authors:

- **Purring Cat — Bertie**, Jim Mowatt, 2007 (PDSounds recording 33).
  [Source and public-domain declaration](https://commons.wikimedia.org/wiki/File:Purring_cat_bertie.ogg)
  Original: `source/bertie.ogg`.
- **Whiskers' purr**, Adam Cuerden, 22 July 2009, a cat purring while petted.
  [Source and public-domain declaration](https://commons.wikimedia.org/wiki/File:Whiskers%27_purr.ogg)
  Original: `source/whiskers.ogg`.

`tool/prepare_recorded_purr.py` decodes, trims, filters low rumble/high hiss,
matches levels and crossfades loop seams. Three mixes combine different offsets
and proportions of the recordings; a quiet bandpass-filtered layer from Whiskers
adds recorded breath texture. The original inhale/exhale variation remains.
No oscillator, generated noise or synthetic purr is used in these mixes.

Outputs `purr.wav`, `purr-2.wav`, `purr-3.wav`: each 15.55 seconds, mono,
44.1 kHz, 16-bit PCM. A different variation is selected on each fresh playback;
recontact during fade-out keeps the playing variation uninterrupted. All media
is bundled offline. Credits are also available from the app's settings panel.

To reproduce: install `numpy scipy soundfile imageio-ffmpeg`, then run
`python tool/prepare_recorded_purr.py`. The older `tool/generate_purr.py` is
historical and should not be used to regenerate current audio.
