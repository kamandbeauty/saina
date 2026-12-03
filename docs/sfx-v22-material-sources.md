# Saina v22 wood and ice sound effects

All material voices use the following real-world foley recordings, each listed under [CC0 1.0 Universal](https://creativecommons.org/publicdomain/zero/1.0/) on the linked creator page:

| Creator | Recording | Use |
| --- | --- | --- |
| thatjoelthere | [Wood crack Record.wav](https://freesound.org/people/thatjoelthere/sounds/221174/) | Close-miked twig snaps provide the primary wood impacts and fragments. |
| timbreknight | [Ice cracking](https://freesound.org/people/timbreknight/sounds/342546/) | Cracked ice provides the main brittle transient and secondary fragments. |
| Oldome | [Ice, break, crack, squeak, close-up, small, tray, cubes 2](https://freesound.org/people/Oldome/sounds/855118/) | Ice-tray close-up recording provides extra crunch and brittle texture. |

The shipping effects cut and layer hits from the public high-quality previews. Onsets, pitch variation, material EQ, short reflections, fades and soft peak control are edited for the duration and scale of game actions. No synthesized bleeps, noise bursts, or raw recordings are shipped. Rebuild with `python3 tools/design_v22_material_sfx.py [source-cache]` (NumPy, SciPy, FFmpeg; fetches only the above public previews if missing).
