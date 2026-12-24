# Cornerfield

A tiny farm that sits in the corner of the desktop. Odin, on goomengine (`../goomengine`), pictures built by Tessera (`../tessera`).

    build.bat                        makes cornerfield.exe (it needs assets/ and sounds/ next to it)
    cornerfield.exe --mute           without sound
    odin test src                    the rules, and a bot that says how long everything takes to earn

To look at it without a window, and without touching the save, from this folder:

    python ../goomengine/tools/drive.py "go" "stage night" "wait 30" "shot a" state
    python ../goomengine/tools/drive.py "go" "stage grown" "click stall" ui "click deep_soil" "get farm.up"
    python ../goomengine/tools/drive.py stages            grown, shop, placing, noon, morning, dusk, night, crescent, cloudy, wet, storm, snow, snow.night, fog, rain, plain, farmer, farmer.asleep, farmer.hire
    python ../goomengine/tools/drive.py places            bed0 to bed14, radish to moonflower, stall, farmer; spot0.. with a sprinkler in hand

## How it plays

- Click a bed to plant the seed in hand, water it, pick it. Hold and drag to do the same to more beds.
- Crops only grow while the soil is wet. Radish seeds are free, so nobody gets stuck.
- Clicking meadow buys it as a bed; a dark pouch, its seeds.
- The stall has a farmer for hire, who waters; with more lessons picks too (and keeps a fifth of it), then plants the seed in hand, then is twice as quick.
  Clicking the farmer means a rest, or back to work. While the game is shut they do one shift of 20 minutes.
- The stall sells soil (deep soil, straw, compost) and watering (a bigger can, sprinklers, a wind pump that runs them more often),
  and has the settings: size, sound, stay on top, close.
- Drag the island by its earth or grass to move it to another corner. Clicks on the sky go to whatever is behind.
- Sun, moon (in its real phase), stars and light follow the clock. The farm goes on growing while the game is shut, up to 8 hours.
- The stall's weather button takes a town ("Portland, Oregon"). From then on sunrise, sunset, clouds, rain, snow, fog, thunder and wind are that town's,
  asked for every 15 minutes. Rain waters the beds; nothing else changes the rules. Without a town, or without news for 3 hours, a made-up shower comes by now and then.
  An emptied line forgets the town.
- [Weather data by Open-Meteo.com](https://open-meteo.com/) (CC BY 4.0, free for non-commercial use, no key). It is sent the town's name once, then its
  position to a tenth of a degree. Nothing is asked for before a town was typed.

## Where things are

| | |
|---|---|
| `src/game.odin` | the rules, no raylib calls. Everything to balance is at the top. `PICS` and `SOUNDS` are the files; `shop` is what is in the stall, for clicking and drawing both |
| `src/farmer.odin` | the farmer: chores, wages, numbers |
| `src/weather.odin` | the hours of sun and moon, what the weather does, reading Open-Meteo's answers |
| `src/net.odin` | asking for them, in the background (Windows' own WinHTTP) |
| `src/view.odin` | drawing |
| `src/main.odin` | the `App`: window, saving (`cornerfield.sav`, text next to the exe), the moments to look at |
| `art/*.py` | the pictures: `crops.py`, `world.py`, brushes in `kit.py`; `make.py` draws them and has Tessera build `assets/` |
| `art/sheet.py` | captures side by side on a made-up wallpaper |
| `sounds/*.snd` | recipes, see goomengine's `SOUNDS.md` |

`python art/make.py` won't overwrite a picture saved from Tessera; `--force` does. A picture changed by hand in Tessera is loaded as it is:
keep its size, its number of frames and its clip names. Places in `world.py` and `game.odin` have to agree.
