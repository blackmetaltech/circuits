# Assets and licences

Every third-party file in the repo, where it came from and its licence. Anything not listed is our own code or procedural geometry.

## LOOK2 workbench (`godot/look2/assets/`)
| File | Source | Author | Licence |
|---|---|---|---|
| `hdri/artist_workshop_1k.hdr` | https://polyhaven.com/a/artist_workshop | Oliksiy Yakovlyev | CC0 |
| `tex/wood_table_001_{diff,nor_gl,arm}_2k.jpg` | https://polyhaven.com/a/wood_table_001 | Poly Haven | CC0 |
| `tex/painted_plaster_wall_{diff,nor_gl,arm}_1k.jpg` | https://polyhaven.com/a/painted_plaster_wall | Poly Haven | CC0 |
| `fonts/Inter-{Regular,Medium,SemiBold}.ttf` | https://github.com/rsms/inter (v4.1) | Rasmus Andersson | SIL OFL 1.1 (`fonts/OFL-Inter.txt`) |
| `fonts/JetBrainsMono-{Regular,Medium}.ttf` | https://github.com/JetBrains/JetBrainsMono (v2.304) | JetBrains | SIL OFL 1.1 (`fonts/OFL-JetBrainsMono.txt`) |
| `models/portable_cassette_player/portable_cassette_player_2k.gltf`, `.bin`, `textures/portable_cassette_player_{diff,nor_gl,arm}_2k.jpg` | https://polyhaven.com/a/portable_cassette_player (files via https://api.polyhaven.com/files/portable_cassette_player, glTF 2k) | Mateusz Sadek | CC0. Modified: the maker's marks on the diffuse and normal maps painted out (the cassette's maker name, the speaker badge, the model plate), no other change |
| `models/television_02/television_02_2k.gltf`, `.bin`, `textures/television_02_{diff,nor_gl,arm}_2k.jpg` | https://polyhaven.com/a/television_02 (files via https://api.polyhaven.com/files/television_02, glTF 2k) | Benny Weimer | CC0. Modified: the brand name on the bezel painted out of the diffuse and normal maps |

Procedural (code in `godot/look2/`, no external files): every component, the perfboard, the jumper wires, the instruments, the fan, the ESD mat texture, the parts cabinet, the lamp, the pegboard, the smoke and the scorch decal. Chapter 9 (`godot/look2/repairs/`), 11-30 second pass: Poly Haven's model list (https://api.polyhaven.com/assets?t=models) was searched for
television, CRT, radio, cassette, walkman, CD, boombox and stereo. Used: the portable cassette player (R-1) and the CRT television
(R-3) above; the boombox was not a fit; no portable CD player exists there, so R-2's CD player is procedural. Procedural (our code):
the CD player and its disc (an iridescent shader), the service tray, the headphones, the cassette hubs, capstan, pinch roller,
flywheel and belt added to the cassette model, the tube, neck, yoke, neck board and anode cap inside the set, the bench mirror, the
test card (a shader) and the discharge tools. Kenney and Quaternius packs were not searched.

## Earlier stall look (`godot/fonts/`)
| File | Source | Licence |
|---|---|---|
| `Kalam-Regular.ttf` | Google Fonts | SIL OFL 1.1 (`OFL-Kalam.txt`) |
| `ShareTechMono-Regular.ttf` | Google Fonts | SIL OFL 1.1 (`OFL-ShareTechMono.txt`) |

## Rooms (`godot/look2/rooms.gd`, branch claude/3d-pass)
Made for this game by scripts in `tools/forge/`; nothing downloaded.
| File | Source |
|---|---|
| `look2/assets/rooms/*.glb` | modelled by `tools/forge/room_props.py` (Blender as a Python module) |
| `look2/assets/views/neon.jpg`, `orbit.jpg` | painted by `tools/forge/views.py` |
| `look2/assets/views/valley.jpg`, `lagoon.jpg` | screenshots of our own game GRID (levels L04 and L01) |
| `look2/assets/tex/pine_diff_1k.jpg` | the CC0 `wood_table_001` picture recoloured |

## Sound (both looks, `godot/stall/stall_sfx.gd`)
No audio files. Every cue is synthesised at run time from a short recipe of sine, triangle, square and noise sweeps (`StallSfx.RECIPES`),
written for this game; nothing is sampled or downloaded, so there is no third-party licence. The new look (0.4.0) plays the same
recipes on its own events: OUTPUT click, part thunk, wire zip, part removed clack, resistor pop, LED crack, failed-test buzz, pass
chime, pay ring, case clack, hand-back page, VOLTAGE tick. Title keys "Sound on/off"; `CB_MUTE=1` silences it for harness runs.
**No human has listened to the new look's sounds.** Levels and timing were set by reading the recipes, not by ear.
