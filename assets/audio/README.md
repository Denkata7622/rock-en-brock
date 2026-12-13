# Music

Drop **one** looping track here as `main.ogg` (or `.mp3` / `.wav`) and it plays automatically.

The game ships with synthesised sound effects only, so it is never silent, but a real track is
the single biggest polish upgrade available. Replacing this folder's contents does not require
any code change.

Adaptive stems (one layer per dial tier) would be the next step: the original project does this
in `scripts/music.gd`, crossfading four stems at dial 1 / 4 / 7 / 10.
