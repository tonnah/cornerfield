# Notes on Cornerfield

How it works and where things are. This gives everything away, space too: play first. Paths are from the top folder.

Odin, on goomengine (`../goomengine`), pictures built by Tessera (`../tessera`).

    build.bat                        makes cornerfield.exe (it needs assets/ and sounds/ next to it)
    cornerfield.exe --mute           without sound
    odin test src                    the rules, and a bot that says how long everything takes to earn

To look at it without a window, and without touching the save, from this folder:

    python ../goomengine/tools/drive.py "go" "stage night" "wait 30" "shot a" state
    python ../goomengine/tools/drive.py "go" "stage grown" "click stall" ui "click deep_soil" "get farm.up"
    python ../goomengine/tools/drive.py stages            grown, shop, placing, noon, morning, dusk, night, crescent, cloudy, wet, storm, snow, snow.night, fog, rain, plain, farmer, farmer.asleep, farmer.hire, car, town, town.new, town.night, town.snow, town.firm, town.good, town.bad, choice, pasture, pasture.new, pasture.all, pasture.snow, fox, coyote, fox.farm, rocket, rocket.half, rocket.town, rocket.ready, space.new, space, space.build, space.world, space.all, lift, city.new, city, city.all, hotel, diner, docks, museum, bazaar, bazaar.buy, lift.half, uptown, uptown.new, theatre, clinic, vault, embassy, tower, dome, casino, roulette, blackjack, poker, star
    python ../goomengine/tools/drive.py places            bed0 to bed14, radish to moonflower, stall, farmer; spot0.. with a sprinkler in hand

## How it plays

- Click a bed to plant the seed in hand, water it, pick it. Hold and drag to do the same to more beds.
- Crops only grow while the soil is wet. Radish seeds are free, so nobody gets stuck.
- Clicking meadow buys it as a bed; a dark pouch, its seeds.
- The stall has a farmer for hire, who waters; with more lessons picks too (and keeps a fifth of it), then plants the seed in hand, then is twice as quick.
  Clicking the farmer means a rest, or back to work. While the game is shut they do one shift of 20 minutes.
- The stall sells soil (deep soil, straw, compost) and watering (a bigger can, sprinklers, a wind pump that runs them more often),
  and has the settings: size, sound, stay on top, hide, close.
- **Ctrl+Alt+F** hides the farm, whatever program is in front, and brings it back; so does the shut eye in the stall and starting the game again.
  Hidden it goes on in full (the farmer too, not only one shift), without a sound; raids and break-ins wait. If another program has that key it is K, H or J: the stall says which.
- Drag the island by its earth or grass to move it to another corner. Clicks on the sky go to whatever is behind.
- Sun, moon (in its real phase), stars and light follow the clock. The farm goes on growing while the game is shut, up to 8 hours.
- The stall's weather button takes a town ("Portland, Oregon"). From then on sunrise, sunset, clouds, rain, snow, fog, thunder and wind are that town's,
  asked for every 15 minutes. Rain waters the beds; nothing else changes the rules. Without a town, or without news for 3 hours, a made-up shower comes by now and then.
  An emptied line forgets the town.
- [Weather data by Open-Meteo.com](https://open-meteo.com/) (CC BY 4.0, free for non-commercial use, no key). It is sent the town's name once, then its
  position to a tenth of a degree. Nothing is asked for before a town was typed.

### The town

- The wreck by the pond can be bought and mended. Clicking the car drives to town, and back.
- Five businesses: bakery, cannery, garage, steelworks, bank. Each earns into its own till until that is full; clicking the building empties it.
  Tills fill while the game is shut too. Each has three upgrades of its own: earning more, a till that fills for longer, and one that only it has.
- Every 7 to 11 minutes somebody wants something decided. The good answer costs money, the bad one pays; which is which is for the player to see.
  It waits for as long as it takes, also over closing the game, and the farm goes on meanwhile. Amounts follow what the businesses earn.
- Morality goes from -100 to 100, with a change at 20, 50 and 80 either way (`STANDINGS` in `src/town.odin`). Good: harvests sell for more, tills hold more,
  neighbours water, crops grow faster, but businesses earn less. Bad: businesses earn more and all in town gets cheaper, but harvests sell for less,
  and there are break-ins and strikes (only while the game is on). The scale in town says what each mark brings.

### The pasture

- The barn over the hedge leads to the pasture, and from there back. The rail below sells hens, goats, sheep and cows, each one more of a kind dearer than the last,
  and clover (they give more often), a fence (longer between raids) and a dog (chases what gets in).
- Each animal makes something over time, up to three; clicking it, or dragging over several, sells that like a harvest, so morality counts here too.
  This goes on while the game is shut.
- Every 5 to 9 minutes, longer with a better fence and sooner at night, a fox comes for the hens or a coyote for the goats and sheep. Cows are too big for them.
  It prowls outside the fence for 9 seconds, with a mark over the barn on the farm, then comes in: a fox takes up to three, a coyote two.
  One click drives off a fox, three a coyote, and what it was dragging gets away. The dog does the same by itself, if it is quick enough.
  Nobody comes while the game is shut, or once the mouse has been away from the farm for 3 minutes.

### Space

- The rocket behind the hedge is built in ten parts, 60,000 to 395,000 coins each and 2.5 million in all. Each part also wants more of the farm, town and pasture finished: 60% for the first, 95% for the last. The bar over the rocket shows how far that is, and the car hops when a click is refused and the town still has something to buy. It lands on a dead little planet, where everything begins again from nothing and in other money: crubels.
  Coins buy nothing there and crubels nothing on the farm. The farm stays and goes on; clicking the rocket flies back.
- 36 tiles, claimed one by one from the edge of what is claimed. Crops (seven of them) only grow where there is air: next to a bubble, until the whole world has it.
- The hammer turns the rail over to the buildings: bubble (air), mister (water; stands where four tiles meet, and reaches twice as far by ice), sun lamp (faster crops), drone hive (picks and replants),
  mine (best on crystal), home (pays for each of: crops, water, light, another home next door), beacon (crops sell for more). Dragging one moves it, for nothing.
- The engine on the right brings the planet to life: air, water, soil and life, four steps each, and each step shows.
- Every 3 to 6 minutes a star falls; clicking it pays. Only while somebody is there. Raids, choices, break-ins and strikes wait while you are in space.

### The casino

- Half buried on the planet; digging it out costs 2,500 crubels. Roulette is there already, the blackjack and poker tables cost 7,000 and 18,000.
- The highest stake goes by the best crop you have, from 100 to 20,000, so that luck never outruns the farm. No single bet at roulette brings more than twice that.
- **Roulette:** one zero, usual pays. **Blackjack:** a fresh pack every hand, the bank stands on 17, a natural pays three for two, doubling on two cards, no splitting.
- **Poker:** Texas hold'em with fixed bets against two aliens. Each kind plays in its own way, and some faces tell what they hold.
- Hands wait while you are away or hidden, and are kept in the save; money on a rolling ball is never lost by closing.

### The city's other street

- A tram (150,000 crubels) leads to five more buildings, 200,000 to 600,000 each, with three upgrades each.
- **Theatre:** three acts offer themselves; each is loved by two kinds of alien. Read the crowd, pay the act, take what the show brings.
- **Clinic:** what ails somebody can be seen, and each ill has one cure. A wrong one halves the pay; after three they leave.
- **Vault:** money put away for 15, 45 or 120 minutes comes back with 4, 14 or 42% more.
- **Embassy:** five gifts for each kind of alien; every one makes two buildings earn more.
- **Tower:** ten floors, each flats for rent, a garden for the whole city, or a studio that brings aliens sooner.

### The city

- On the planet a lift is built in five parts, 155,000 crubels in all, the last one when 92% of the planet is finished. It goes up to a city with five buildings to buy; each has three upgrades. Clicking a building takes what waits there and opens its panel.
- **Hotel:** saucers bring four kinds of aliens, each at home in one kind of room: hot, wet, dark or without weight. Pick a guest, then a room. The right room pays in full, a wrong one less than half; guests with a crown pay three times as much. A night takes a minute, and nobody loses patience. Six more rooms can be bought.
- **Diner:** wants a number of one crop. What is harvested on the planet counts and is still sold as usual; the dish pays on top. The cross sends an order away.
- **Docks:** ships go out for 5, 20 or 60 minutes, also while the game is shut, and bring crubels and sometimes a find.
- **Museum:** twelve finds, from ships, falling stars and the trader. Each makes the city earn 6% more, and visitors fill the box.
- **Bazaar:** a trader comes by with something that helps for ten minutes, or a find that is missing. Haggling makes it cheaper until they have had enough and leave.
- With the game shut: crops grow for 8 hours, homes and mines hold 20 minutes' worth, drones work for 20 minutes.

## Where things are

| | |
|---|---|
| `src/game.odin` | the rules, no raylib calls. Everything to balance is at the top. `PICS` and `SOUNDS` are the files; `shop` is what is in the stall, for clicking and drawing both |
| `src/farmer.odin` | the farmer: chores, wages, numbers |
| `src/town.odin` | the car, businesses, choices, morality; everything to balance is at the top |
| `src/town_view.odin` | drawing those |
| `src/animals.odin` | the pasture: animals, raids, dog; everything to balance is at the top |
| `src/animals_view.odin` | drawing that |
| `src/hide.odin` | the key that hides it, and time while hidden |
| `src/arc_test.odin` | plays all of it on Earth and lists the levels by the half hour: run it after changing a price |
| `src/space.odin` | the rocket and the planet; everything to balance is at the top |
| `src/space_view.odin` | drawing that |
| `src/casino.odin` | the three games, their odds and limits |
| `src/casino_view.odin` | drawing them |
| `src/city.odin` | the city over it; everything to balance is at the top |
| `src/city_view.odin` | drawing that |
| `src/uptown.odin`, `src/uptown_view.odin` | its other street, by tram |
| `src/gates.odin` | what the rocket and the lift cost, and how much must be finished first |
| `src/weather.odin` | the hours of sun and moon, what the weather does, reading Open-Meteo's answers |
| `src/net.odin` | asking for them, in the background (Windows' own WinHTTP) |
| `src/view.odin` | drawing |
| `src/main.odin` | the `App`: window, saving (`cornerfield.sav`, text next to the exe), the moments to look at |
| `art/*.py` | the pictures: `crops.py`, `world.py`, `town.py`, `animals.py`, `space.py`, `city.py`, `uptown.py`, `casino.py`, brushes in `kit.py`; `make.py` draws them and has Tessera build `assets/` |
| `art/readme.py` | takes the README's pictures again, into `docs/` |
| `art/sheet.py` | captures side by side on a made-up wallpaper |
| `sounds/*.snd` | recipes, see goomengine's `SOUNDS.md` |

`python art/make.py` won't overwrite a picture saved from Tessera; `--force` does. A picture changed by hand in Tessera is loaded as it is:
keep its size, its number of frames and its clip names. Places in `world.py` and `game.odin` have to agree.
