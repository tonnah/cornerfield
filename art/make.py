"""Draws every part of Cornerfield, writes a Tessera scene for each picture and has Tessera build them into ../assets.
    python make.py            all of it
The results open in Tessera (tessera --anim assets/tree.png). What is saved from there is not overwritten without --force."""
import json, os, subprocess, sys
os.chdir(os.path.dirname(os.path.abspath(__file__)))
import animals, casino, city, uptown, crops, space, town, world
from kit import strip
TESSERA = '../../tessera/target/release/tessera.exe'
os.makedirs('parts', exist_ok=True); os.makedirs('../assets', exist_ok=True)

def save(name, im): im.save(f'parts/{name}.png'); return f'parts/{name}.png'

def scene(name, size, frames, layers, clips=(), keys=(), fps=10, **more):
    s = {'size': size, 'fps': fps, 'frames': frames, 'out': f'../assets/{name}.png', 'layers': layers, 'clips': list(clips), 'keys': list(keys), **more}
    json.dump(s, open(f'{name}.json', 'w'), indent=1)
    r = subprocess.run([TESSERA, '--build', f'{name}.json'] + (['--force'] if '--force' in sys.argv else []), capture_output=True, text=True, encoding='utf-8')
    print(f'{name:12}', 'ok' if r.returncode == 0 else 'FAILED\n' + r.stdout + r.stderr)
    return r

def frames(name, ims, clips=(), fps=10, **more):
    if len(ims) == 1: ims = ims * 2         # Tessera leaves no mark in a still, and then won't build over it again
    return scene(name, list(ims[0].size), len(ims), [{'name': name, 'strip': save(name, strip(ims))}], clips, fps=fps, **more)

def split(sheet, w): return [sheet.crop((x, 0, x + w, sheet.height)) for x in range(0, sheet.width, w)]

AGES = ['sprout', 'small', 'half', 'nearly', 'ripe']
for f in crops.CROPS:
    frames(f.__name__, split(crops.sheet(f), 24), [{'name': n, 'from': i, 'to': i} for i, n in enumerate(AGES)])
frames('produce', split(crops.icons(), 14))

base, water, reeds = world.pond()
scene('island', [240, 176], 8, [
    {'name': 'earth', 'image': save('earth', world.island())}, {'name': 'hedge', 'image': save('hedge', world.hedge())},
    {'name': 'shore', 'image': save('shore', base)}, {'name': 'water', 'strip': save('water', strip(water))}, {'name': 'reeds', 'image': save('reeds', reeds)}], fps=6)

names = ['trunk', 'back', 'mid', 'front']
sway = lambda f, a, late: round(a * __import__('math').sin((f - late) / 16 * 6.2832))
scene('tree', [64, 96], 16, [{'name': n, 'image': save(n, im), **({'joint': [30.5, 60.5]} if n != 'trunk' else {})} for n, im in zip(names, world.tree())],
      keys=[{'frame': f, 'ease': 'Hold', 'turns': {'back': [0, sway(f, .6, 0), 0], 'mid': [0, sway(f, .8, 2), 0], 'front': [0, sway(f, 1.2, 4), sway(f, .6, 7)]}} for f in range(16)], fps=6)

tower, blades = world.mill()
scene('mill', [56, 80], 12, [{'name': 'tower', 'image': save('tower', tower)}, {'name': 'blades', 'image': save('blades', blades), 'joint': [28.5, 22.5]}],
      keys=[{'frame': f, 'ease': 'Hold', 'turns': {'blades': [f * 7.5]}} for f in range(12)], fps=12)

frames('stall', [world.stall()])
frames('bed', [world.bed(l, w) for l in range(5) for w in (0, 1)])
frames('mulch', [world.mulch(l) for l in range(1, 5)])
frames('compost', [world.compost(l) for l in range(1, 5)])
frames('wild', [world.wild(v) for v in range(3)])
frames('sprinkler', [world.sprinkler(f) for f in range(4)], fps=10)
frames('cloud', [world.cloud()])
frames('hen', world.hen(), [{'name': 'idle', 'from': 0, 'to': 0}, {'name': 'walk', 'from': 1, 'to': 4}, {'name': 'peck', 'from': 5, 'to': 6}], fps=7)
frames('farmer', world.farmer(), [{'name': n, 'from': a, 'to': b} for n, a, b in (('idle', 0, 1), ('walk', 2, 5), ('water', 6, 7), ('bend', 8, 9), ('sit', 10, 11), ('sleep', 12, 13))], fps=7)
frames('butterfly', [world.butterfly(f) for f in range(3)], [{'name': 'fly', 'from': 0, 'to': 2, 'mode': 'PingPong'}], fps=14)
frames('can', [world.can()])
frames('icons', world.icons())

# the town
frames('town', [town.street()])
frames('snow_town', world.snowed(town.street(), 240, True))
for f in (town.bakery, town.cannery, town.garage, town.steelworks, town.bank): frames(f.__name__, town.frames_of(f))
frames('car', [town.car(look, turn) for look in range(4) for turn in (0, 1)])
frames('folk', town.folk())

# the pasture
FOUR = [{'name': 'idle', 'from': 0, 'to': 1}, {'name': 'walk', 'from': 2, 'to': 5}, {'name': 'eat', 'from': 6, 'to': 7}]
frames('pasture', [animals.ground()])
frames('snow_pasture', world.snowed(animals.ground(), 240, True))
for n, w, h in (('shed', 46, 46), ('barn', 64, 66)):       # over the hedge, and there
    frames(n, [animals.barn(w, h)] + world.snowed(animals.barn(w, h), w))
frames('fence', [animals.fence(l) for l in range(4)])
frames('snow_fence', [world.snowed(animals.fence(l), 240)[0] for l in range(4)])
frames('coop', [animals.coop()] + world.snowed(animals.coop(), 34))
frames('kennel', [animals.kennel()] + world.snowed(animals.kennel(), 22))
frames('goat', animals.set_of(animals.goat), FOUR, fps=5)
frames('sheep', animals.sheep(1), FOUR, fps=5)
frames('shorn', animals.sheep(0), FOUR, fps=5)
frames('cow', animals.set_of(animals.cow), FOUR, fps=4)
for f in (animals.fox, animals.coyote): frames(f.__name__, f(), [{'name': 'walk', 'from': 0, 'to': 3}, {'name': 'run', 'from': 4, 'to': 5}, {'name': 'low', 'from': 6, 'to': 6}], fps=9)
frames('dog', animals.dog(), [{'name': 'idle', 'from': 0, 'to': 1}, {'name': 'run', 'from': 2, 'to': 5}, {'name': 'bark', 'from': 6, 'to': 7}], fps=7)
frames('goods', animals.goods())
frames('cards', animals.cards())

# space
frames('rocket', [space.rocket(k) for k in range(4)] + [space.rocket_part(y) for y in (49, 43, 37, 31, 25, 19, 14, 8, 2)])
for n, f in (('planet', space.planet), ('pools', space.pools), ('flora', space.flora)): frames(n, [f(l) for l in range(5)])
frames('engine', [space.engine(t) for t in range(4)], fps=5)
frames('homeworld', [space.earth()])
for n in ('tiles', 'buildings', 'settler', 'critter'): frames(n, getattr(space, n)())
frames('space_cards', space.cards())
frames('world_icons', space.icons())
frames('space_produce', space.produce())
for f in space.CROPS: frames(f.__name__, space.ages(f), [{'name': n, 'from': i, 'to': i} for i, n in enumerate(AGES)])

# the city over it
frames('city', [city.deck(), city.deck(77)])
for f in (city.hotel, city.diner, city.docks, city.museum, city.bazaar): frames(f.__name__, [city.ghost(f()), f()])
for n in ('lift', 'aliens', 'rooms', 'ships', 'trips', 'finds', 'wares'): frames(n, getattr(city, n)())

for f in (uptown.theatre, uptown.clinic, uptown.vault, uptown.embassy, uptown.tower): frames(f.__name__, [city.ghost(f()), f()])
for n in ('tram', 'acts', 'cures', 'floors'): frames(n, getattr(uptown, n)())

# and the casino under it
frames('dome', casino.dome()); frames('casino', [casino.room(), casino.felt()])
for n in ('tables', 'wheel', 'playing'): frames(n, getattr(casino, n)())

# snow, over pictures that are finished by now
from PIL import Image
for name, w in (('island', 240), ('tree', 64), ('mill', 56), ('stall', 50)):
    sheet = Image.open(f'../assets/{name}.png').convert('RGBA')
    frames(f'snow_{name}', world.snowed(sheet, w, name == 'island'), fps=6)
