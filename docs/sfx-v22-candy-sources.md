# Candy crack foley sources

| Layer | Recording | License |
| --- | --- | --- |
| The short crack | [crack some spaghetti, edhutschek](https://freesound.org/people/edhutschek/sounds/214360/) | CC0 1.0 |
| Falling hard crumbs | [Cooking_Raw pasta into empty dish.wav, KaleidacousticsAudio](https://freesound.org/people/KaleidacousticsAudio/sounds/627656/) | CC0 1.0 |

The playback assets linked publicly from the two pages were used as source files: [crack preview](https://cdn.freesound.org/previews/214/214360_2444153-hq.mp3), [pasta into ceramic preview](https://cdn.freesound.org/previews/627/627656_13875907-hq.mp3). The app only ships the brief, edited mixtures, not the full recordings. The main snap comes from a selected real attack; three shifted and faded real ceramic/pasta strikes create its falling crumbs; a short original underlayer adds weight on small speakers.

Rebuild using `python tools/design_v22_candy_sfx.py snap.mp3 chips.mp3` (NumPy and FFmpeg). Results: three mono 48 kHz Ogg Vorbis variants.
