# BitTonic Chime Sounds

Place optional custom royalty-free chime files (`.caf`, `.m4a`, or `.wav`) here using the built-in sound identifiers:

- `chime_soft` — Warm, gentle two-note completion chime (default for **Pip**)
- `chime_bell` — Calm resonant bell tone (default for **Nori**)
- `chime_sparkle` — Light upward sparkle arpeggio (default for **Kibo** & **Sprite**)
- `chime_minimal` — Subtle single harmonic ping (default for **Pebble**)

When no external audio files are bundled, `SoundPlayer` synthesizes these chimes cleanly in-memory using `AVAudioPlayer` (zero downloads, zero network requests, instant offline playback).
