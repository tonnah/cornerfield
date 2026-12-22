# Cornerfield

A tiny farm that sits in the corner of the desktop. Odin, on version 2 of goomengine (`../goomengine-next`), pictures built by Tessera (`../tessera`).

    build.bat                        makes cornerfield.exe (it needs assets/ and sounds/ next to it)
    cornerfield.exe --mute           without sound
    odin test src                    the rules, and a bot that says how long everything takes to earn

To look at it without a window, and without touching the save, from this folder:

    python ../goomengine-next/tools/drive.py "go" "stage night" "wait 30" "shot a" state
    python ../goomengine-next/tools/drive.py "go" "stage grown" "click stall" ui "click deep_soil" "get farm.up"
    python ../goomengine-next/tools/drive.py stages            grown, shop, placing, dusk, night, rain, plain, farmer, farmer.asleep, farmer.hire
    python ../goomengine-next/tools/drive.py places            bed0 to bed14, radish to moonflower, stall, farmer; spot0.. with a sprinkler in hand

## How it plays

- Click a bed to plant the seed in hand, water it, pick it. Hold and drag to do the same to more beds.
- Crops only grow while the soil is wet. Radish seeds are free, so nobody gets stuck.
- Clicking meadow buys it as a bed; a dark pouch, its seeds.
- The stall has a farmer for hire, who waters; with more lessons picks too (and keeps a fifth of it), then plants the seed in hand, then is twice as quick.
  Clicking the farmer means a rest, or back to work. While the game is shut they do one shift of 20 minutes.
- The stall sells soil (deep soil, straw, compost) and watering (a bigger can, sprinklers, a wind pump that runs them more often),
  and has the settings: size, sound, stay on top, close.
- Drag the island by its earth or grass to move it to another corner. Clicks on the sky go to whatever is behind.
- Light follows the clock of the computer. Now and then it rains. The farm goes on growing while the game is shut, up to 8 hours.

## Where things are

| | |
|---|---|
| `src/game.odin` | the rules, no raylib calls. Everything to balance is at the top. `PICS` and `SOUNDS` are the files; `shop` is what is in the stall, for clicking and drawing both |
| `src/farmer.odin` | the farmer: chores, wages, numbers |
| `src/view.odin` | drawing |
| `src/main.odin` | the `App`: window, saving (`cornerfield.sav`, text next to the exe), the moments to look at |
| `art/*.py` | the pictures: `crops.py`, `world.py`, brushes in `kit.py`; `make.py` draws them and has Tessera build `assets/` |
| `art/sheet.py` | captures side by side on a made-up wallpaper |
| `sounds/*.snd` | recipes, see goomengine's `SOUNDS.md` |

`python art/make.py` won't overwrite a picture saved from Tessera; `--force` does. A picture changed by hand in Tessera is loaded as it is:
keep its size, its number of frames and its clip names. Places in `world.py` and `game.odin` have to agree.
