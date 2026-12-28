// Space: a rocket, and at the other end a dead little planet to begin again on, with other money, other crops, things to build
// and a world to bring to life. Coins are worth nothing there, nor crubels on the farm. No raylib calls here either.
package cornerfield

import "core:math"
import "core:math/rand"
import goom "../../goomengine/goom"
import rl "vendor:raylib"

// ---------------------------------------------------------------- numbers to balance with

ROCKET_TOPS := [10]f32{56, 49, 43, 37, 31, 25, 19, 14, 8, 2} // the row of the picture up to which it is done, by parts (art/space.py)

SPACE_CROPS := [7]Crop {
	{"Moonmoss", 0, 3, 25, 0},
	{"Glowcap", 5, 17, 60, 40},
	{"Starbean", 14, 50, 130, 260},
	{"Prism wheat", 40, 150, 260, 1300},
	{"Void melon", 110, 430, 480, 7000},
	{"Comet pepper", 300, 1250, 840, 32000},
	{"Nebula rose", 850, 3700, 1500, 130000},
}

Building :: enum {
	Bubble, // air for what is round it
	Mister, // water
	Lamp, // light: crops grow faster
	Hive, // drones that pick and plant again
	Mine, // crubels out of the ground, best on crystal
	Home, // settlers, who pay for living well
	Beacon, // traders: all crops sell for more
}
Building_Info :: struct {
	name, says: string,
	cost:       int, // the first one
	most:       int,
}
BUILDINGS := [Building]Building_Info {
	.Bubble = {"Bubble", "Air for all around it", 40, 6},
	.Mister = {"Mister", "Waters around it, twice as far by ice", 60, 6},
	.Lamp   = {"Sun lamp", "Crops around it grow faster", 200, 6},
	.Hive   = {"Drone hive", "Picks and replants around it", 900, 4},
	.Mine   = {"Mine", "Digs crubels, best on crystal", 120, 6},
	.Home   = {"Home", "Likes crops, water, light, neighbours", 1500, 8},
	.Beacon = {"Beacon", "Traders pay more for crops", 6000, 3},
}
BUILD_DEARER :: 1.45 // each one more of a kind
LAMP_GIVES :: .35 // each lamp next to a crop
BEACON_GIVES :: .15
MINE_PAYS := [Ground]f32{.Plain = .25, .Ice = .25, .Crystal = 1} // crubels a second
HOME_PAYS :: 1.5 // and as much again for each thing it likes
LIKES :: 4
STORE_SECS :: 20 * 60 // homes and mines go on until they hold this much
MIST_EVERY, MIST_SECS :: 14, 3
DRONE_SECS :: 2.5 // for one thing, by each hive
DRONE_SHIFT :: 20 * 60 // how long they go on with the game shut
SPACE_DRY :: 40
CLAIM_FIRST, CLAIM_DEARER :: 12, 1.34 // the first new tile, and each one after it

World_Up :: enum {
	Air,
	Water,
	Soil,
	Life,
}
WORLD_UPS := [World_Up]Upgrade_Info {
	.Air   = {"Air", "Crops grow faster", {100, 1800, 24000, 220000}},
	.Water = {"Water", "Stays wet, and pours further", {80, 1400, 18000, 170000}},
	.Soil  = {"Soil", "Double harvests", {150, 2400, 30000, 260000}},
	.Life  = {"Life", "Homes and mines give more", {300, 4500, 55000, 450000}},
}
AIR_LAST :: "And no more need of bubbles" // what the last step of it does
STEPS_WORLD :: 4
AIR_GROWS := [5]f32{1, 1.3, 1.6, 2, 2.5}
WATER_KEEPS := [5]f32{1, 1.6, 2.4, 3.6, 6}
SOIL_TWICE := [5]f32{0, .15, .3, .5, .75}
LIFE_GIVES := [5]f32{1, 1.6, 2.5, 3.8, 6}

STAR_LEAST, STAR_MOST :: 3 * 60, 6 * 60 // seconds between two falling stars, only counted while somebody is there
STAR_PAYS :: 4 // times what the best crop sells for

// ---------------------------------------------------------------- places (art/space.py draws them there)

SP_COLS, SP_ROWS :: 9, 4
TILES :: SP_COLS * SP_ROWS
TILE :: rl.Vector2{24, 14}
TILES_AT :: rl.Vector2{12, 89}
ROCKET :: rl.Rectangle{67, 20, 28, 56} // behind the hedge of the farm
LANDER :: rl.Rectangle{16, 32, 28, 56} // the same one, over there
ENGINE :: rl.Rectangle{190, 34, 38, 54} // what makes a world of it

Ground :: enum {
	Plain,
	Crystal,
	Ice,
}
@(rodata)
GROUND := [SP_ROWS]string{
	"..c....i.", //
	".......c.",
	".i.......",
	"c....i..c",
}
ground :: proc(i: int) -> Ground {
	switch GROUND[i / SP_COLS][i % SP_COLS] {
	case 'c': return .Crystal
	case 'i': return .Ice
	}
	return .Plain
}
FIRST_BUBBLE :: 2 * SP_COLS + 4

tile_rect :: proc(i: int) -> rl.Rectangle {
	return {TILES_AT.x + f32(i % SP_COLS) * TILE.x, TILES_AT.y + f32(i / SP_COLS) * TILE.y, TILE.x, TILE.y}
}
tile_middle :: proc(i: int) -> rl.Vector2 {
	r := tile_rect(i)
	return {r.x + r.width / 2, r.y + r.height / 2}
}
tile_under :: proc(p: rl.Vector2) -> int {
	for i in 0 ..< TILES do if goom.point_in(p, tile_rect(i)) do return i
	return -1
}
tiles_near :: proc(a, b, reach: int) -> bool {
	return abs(a % SP_COLS - b % SP_COLS) <= reach && abs(a / SP_COLS - b / SP_COLS) <= reach
}
space_card :: proc(i: int) -> rl.Rectangle {return {61 + f32(i) * 21.5, 150, 20, 23}} // the first one turns the rail over
world_card :: proc(u: World_Up) -> rl.Rectangle {return {28 + f32(int(u)) * 43, 7, 40, 41}}

// ---------------------------------------------------------------- state

Tile :: struct {
	open: bool, // claimed
	what: int, // of Building, counted from 1
	crop: int, // counted from 1 too: an old save has noughts here
	grow: f32,
	wet:  f32,
	till: f32, // what a mine or a home has waiting
}

// Kept between sessions, in the Farm.
Space :: struct {
	rocket:  bool,
	here:    bool, // this is where the game was left
	crubels: int,
	seeds:   [len(SPACE_CROPS)]bool,
	seed:    int,
	world:   [len(World_Up)]int,
	tiles:   [TILES]Tile,
	misters: [CORNERS]bool, // mist.odin
	mist:    f32, // seconds until this one is over
	bee:     f32, // seconds until the drones do the next thing
	picked:  [len(SPACE_CROPS)]int,
	star:    int, // the tile one lies on, counted from 1
	star_in: f32,
	city:    City, // city.odin
	casino:  Casino, // casino.odin
}

Job :: struct { // what a hive's drone just did
	tile, crop, n, pay: int, // tile counted from 1
	planted:            bool,
}
Drone :: struct {
	at, to: rl.Vector2,
	stay:   f32,
}

// What of it is only for show.
Space_Show :: struct {
	page:   int, // of the rail: 0 seeds, 1 buildings
	plan:   int, // the building in hand, counted from 1
	carry:  int, // the tile whose building is being moved, counted from 1
	lifted: int, // the mister being moved: its corner, counted from 1
	took:   bool, // the click that lifted it also emptied it
	pop:    [TILES]f32,
	corner_pop: [CORNERS]f32,
	damp:   [TILES]f32,
	drones: [TILES]Drone,
	fall:   f32, // of a star, 1..0
	world:  [len(World_Up)]f32, // as shown: a world doesn't change in a moment
	cheer:  f32, // seconds, when it is finished
}

// ---------------------------------------------------------------- what things come to

world_level :: proc(s: ^Space, u: World_Up) -> int {return s.world[int(u)]}
world_price :: proc(s: ^Space, u: World_Up) -> (int, bool) {
	l := world_level(s, u)
	if l >= STEPS_WORLD do return 0, false
	return WORLD_UPS[u].prices[l], true
}
world_done :: proc(s: ^Space) -> (n: int) { // of 16
	for l in s.world do n += l
	return
}
building_count :: proc(s: ^Space, k: Building) -> (n: int) {
	if k == .Mister do for on in s.misters do n += int(on)
	for t in s.tiles do n += int(t.what == int(k) + 1)
	return
}
building_price :: proc(s: ^Space, k: Building) -> (int, bool) {
	n := building_count(s, k)
	paid := k == .Bubble ? max(n - 1, 0) : n // the first one came with the rocket
	return tidy(f32(BUILDINGS[k].cost) * math.pow(f32(BUILD_DEARER), f32(paid))), n < BUILDINGS[k].most
}
claim_price :: proc(s: ^Space) -> int {
	n := -9
	for t in s.tiles do n += int(t.open)
	return tidy(CLAIM_FIRST * math.pow(f32(CLAIM_DEARER), f32(max(n, 0))))
}
// Only what lies next to claimed ground can be claimed.
frontier :: proc(s: ^Space, i: int) -> bool {
	if s.tiles[i].open do return false
	for t, j in s.tiles do if t.open && tiles_near(i, j, 1) do return true
	return false
}
space_sells :: proc(s: ^Space, crop: int) -> int {
	return int(math.round(f32(SPACE_CROPS[crop].sells) * (1 + BEACON_GIVES * f32(building_count(s, .Beacon))) * (s.city.boosts[int(Ware.Sell)] > 0 ? 1.5 : 1)))
}
star_pays :: proc(s: ^Space) -> int {
	best := 0
	for on, i in s.seeds do if on do best = i
	return space_sells(s, best) * STAR_PAYS
}
tile_ripe :: proc(t: Tile) -> bool {return t.crop > 0 && t.grow >= 1}

// What reaches each tile from the buildings around it.
Reach :: struct {
	air, water, crops, home: bool,
	lamps:                   int,
}
reaches :: proc(s: ^Space) -> (r: [TILES]Reach) {
	if world_level(s, .Air) == STEPS_WORLD do for &q in r do q.air = true
	for on, c in s.misters do if on do for &q, i in r do q.water ||= mister_wets(c, i)
	for t, i in s.tiles {
		if t.what == 0 && t.crop == 0 do continue
		for dy in -1 ..= 1 do for dx in -1 ..= 1 {
			x, y := i % SP_COLS + dx, i / SP_COLS + dy
			if x < 0 || y < 0 || x >= SP_COLS || y >= SP_ROWS do continue
			q := &r[y * SP_COLS + x]
			if t.what == 0 {
				q.crops = true
				continue
			}
			#partial switch Building(t.what - 1) {
			case .Bubble: q.air = true
			case .Lamp:   q.lamps += 1
			case .Home:   if dx != 0 || dy != 0 do q.home = true
			}
		}
	}
	return
}
// Of the four things settlers like, how many there are next door.
comfort :: proc(q: Reach) -> int {return int(q.crops) + int(q.water) + int(q.lamps > 0) + int(q.home)}

// Crubels a second from what stands there.
tile_pays :: proc(s: ^Space, i: int, q: Reach) -> f32 {
	t := s.tiles[i]
	if t.what == 0 do return 0
	#partial switch Building(t.what - 1) {
	case .Mine: return MINE_PAYS[ground(i)] * LIFE_GIVES[world_level(s, .Life)]
	case .Home: return q.air ? HOME_PAYS * f32(1 + comfort(q)) * LIFE_GIVES[world_level(s, .Life)] : 0
	}
	return 0
}
tile_full :: proc(s: ^Space, i: int, q: Reach) -> bool {
	pays := tile_pays(s, i, q)
	return pays > 0 && s.tiles[i].till >= pays * STORE_SECS * .99
}
space_waits :: proc(s: ^Space) -> bool { // something there has stopped, waiting for a hand
	r := reaches(s)
	for t, i in s.tiles do if t.what > 0 && tile_full(s, i, r[i]) do return true
	return false
}

// ---------------------------------------------------------------- going on by itself

space_begin :: proc(s: ^Space) {
	s.rocket = true
	s.seeds[0] = true
	for &t, i in s.tiles do t.open = tiles_near(i, FIRST_BUBBLE, 1)
	s.tiles[FIRST_BUBBLE].what = int(Building.Bubble) + 1
	s.mist = MIST_EVERY
}

misting :: proc(s: ^Space) -> bool {return s.mist < MIST_SECS && building_count(s, .Mister) > 0}

// Also run, a second at a time, for the time the game was shut. What the drones did goes to `did`, by the tile of their hive.
space_step :: proc(s: ^Space, dt: f32, drones := true, did: ^[TILES]Job = nil) {
	if !s.rocket do return
	city_step(s, dt)
	summer: f32 = s.city.boosts[int(Ware.Grow)] > 0 ? 2 : 1
	r := reaches(s)
	s.mist -= dt
	if s.mist <= 0 do s.mist += MIST_EVERY + MIST_SECS
	mist := misting(s)
	for &t, i in s.tiles {
		if !t.open do continue
		if t.crop > 0 && r[i].air && t.wet > 0 {
			t.grow = min(t.grow + dt * summer * AIR_GROWS[world_level(s, .Air)] * (1 + LAMP_GIVES * f32(r[i].lamps)) / SPACE_CROPS[t.crop - 1].secs, 1)
		}
		t.wet = max(t.wet - dt / (SPACE_DRY * WATER_KEEPS[world_level(s, .Water)]), 0)
		if mist && r[i].water do t.wet = min(t.wet + dt * .4, 1)
		if pays := tile_pays(s, i, r[i]); pays > 0 do t.till = max(t.till, min(t.till + pays * dt, pays * STORE_SECS))
	}
	if !drones do return
	s.bee -= dt
	if s.bee > 0 do return
	s.bee += DRONE_SECS
	for t, i in s.tiles do if t.what == int(Building.Hive) + 1 {
		j := drone_job(s, i, r[:])
		if did != nil do did[i] = j
	}
}

// The first ripe thing near it: off with it, and the same again, if there is the money.
drone_job :: proc(s: ^Space, hive: int, r: []Reach) -> (j: Job) {
	for &t, i in s.tiles do if tile_ripe(t) && tiles_near(i, hive, 1) {
		j.tile, j.crop = i + 1, t.crop - 1
		j.n, j.pay = space_gather(s, i)
		if cost := SPACE_CROPS[j.crop].seed; r[i].air && s.crubels >= cost {
			s.crubels -= cost
			t.crop, j.planted = j.crop + 1, true
		}
		return
	}
	return
}

space_gather :: proc(s: ^Space, i: int) -> (n, pay: int) {
	t := &s.tiles[i]
	n = rand.float32() < SOIL_TWICE[world_level(s, .Soil)] ? 2 : 1
	pay = space_sells(s, t.crop - 1) * n
	s.crubels += pay
	s.picked[t.crop - 1] += n
	diner_gets(&s.city, t.crop - 1, n)
	t.crop, t.grow = 0, 0
	return
}

// Water reaches further the more of it there is: this tile, those beside it, all round it.
space_soak :: proc(s: ^Space, i: int) {
	l := world_level(s, .Water)
	for &t, j in s.tiles {
		near := l >= 3 ? tiles_near(i, j, 1) : i / SP_COLS == j / SP_COLS && abs(i - j) <= (l >= 1 ? 1 : 0)
		if t.open && near do t.wet = 1
	}
}

space_mend :: proc(s: ^Space) {
	if !s.rocket {
		s^ = {}
		return
	}
	s.crubels = max(s.crubels, 0)
	s.seeds[0] = true
	s.seed = clamp(s.seed, 0, len(SPACE_CROPS) - 1)
	if !s.seeds[s.seed] do s.seed = 0
	for &l in s.world do l = clamp(l, 0, STEPS_WORLD)
	have: [len(Building)]int
	any := false
	for &t in s.tiles {
		if !t.open || t.what < 0 || t.what > len(Building) do t.what = 0
		if t.what > 0 {
			have[t.what - 1] += 1
			if have[t.what - 1] > BUILDINGS[Building(t.what - 1)].most do t.what = 0
		}
		if !t.open || t.what > 0 || t.crop < 0 || t.crop > len(SPACE_CROPS) do t.crop = 0
		t.grow, t.wet, t.till = clamp(t.grow, 0, 1), clamp(t.wet, 0, 1), clamp(t.till, 0, 1e7)
		any ||= t.open
	}
	if !any do space_begin(s)
	misters_mend(s)
	s.mist = clamp(s.mist, 0, MIST_EVERY + MIST_SECS)
	s.bee = clamp(s.bee, 0, DRONE_SECS)
	s.star = clamp(s.star, 0, TILES)
	s.star_in = clamp(s.star_in, 0, STAR_MOST)
	city_mend(&s.city)
	casino_mend(s)
}

// ---------------------------------------------------------------- the flight

LIT :: f32(.7) // seconds it stands there shaking
GONE :: f32(2.1) // out of the picture
FLY_SUNK :: f32(2.6) // the one place has gone down
FLY_RISEN :: f32(3.2) // the other has come up
FLY :: f32(5) // landed

launch :: proc(g: ^Game) {
	if on_the_way(g) || !g.farm.space.rocket do return
	if g.raid.phase != .None && g.raid.phase != .Flee { // not with somebody at the fence
		say(g, .No)
		return
	}
	g.fly = .001
	g.placing, g.hold, g.open = false, .None, false // a choice is asked again on the farm
	g.sp.plan, g.sp.carry, g.sp.lifted = 0, 0, 0
	say(g, .Rocket)
}

fly_step :: proc(g: ^Game, dt: f32) {
	if g.fly <= 0 do return
	was := g.fly
	g.fly += dt
	if was < FLY_SUNK && g.fly >= FLY_SUNK {
		g.at = g.at == .Farm ? .Space : .Farm
		g.farm.space.here = g.at == .Space
		g.fx, g.flyers, g.pours, g.due = {}, {}, {}, 0
		g.dirty = true
	}
	if g.fly >= FLY {
		g.fly = 0
		r := g.at == .Space ? LANDER : ROCKET
		goom.burst(&g.fx, {r.x + r.width / 2, r.y + r.height}, 20, 60, g.at == .Space ? DUST : rl.Color{235, 237, 233, 255}, {14, 2})
	}
}

// How high over its place the rocket is, in pixels.
rocket_up :: proc(g: ^Game) -> f32 {
	HIGH :: 130
	switch {
	case g.fly <= LIT:       return 0
	case g.fly < GONE:       return HIGH * goom.ease_in((g.fly - LIT) / (GONE - LIT))
	case g.fly < FLY_RISEN:  return HIGH
	}
	return HIGH * (1 - goom.ease_out((g.fly - FLY_RISEN) / (FLY - FLY_RISEN)))
}

DUST :: rl.Color{122, 54, 123, 255}
VIOLET :: rl.Color{198, 81, 151, 255}

// ---------------------------------------------------------------- a frame

spend :: proc(g: ^Game, n: int) -> bool {
	s := &g.farm.space
	if s.crubels < n {
		g.shy = 1
		say(g, .No)
		return false
	}
	s.crubels -= n
	g.dirty = true
	return true
}

space_live :: proc(g: ^Game, dt: f32) {
	s, w := &g.farm.space, &g.sp
	if !s.rocket do return
	did: [TILES]Job
	misted := misting(s)
	space_step(s, dt, true, &did)
	seen := g.at == .Space
	for &p in w.pop do p = max(p - dt * 3.5, 0)
	for &p in w.corner_pop do p = max(p - dt * 3.5, 0)
	for &d, i in w.damp do d = goom.approach(d, s.tiles[i].wet, 5, dt)
	for &v, i in w.world do v = seen && !on_the_way(g) ? goom.approach(v, f32(s.world[i]), .9, dt) : v
	if w.cheer > 0 && seen && int(w.cheer * 4) != int((w.cheer - dt) * 4) {
		COLORS := [4]rl.Color{{223, 132, 165, 255}, {232, 193, 112, 255}, {164, 221, 219, 255}, {168, 202, 88, 255}}
		goom.burst(&g.fx, {40 + rand.float32() * 160, 14 + rand.float32() * 46}, 26, 90, COLORS[rand.int_max(4)], {2, 2})
	}
	w.cheer = max(w.cheer - dt, 0)
	w.fall = max(w.fall - dt * 1.1, 0)
	if !seen do return
	if misting(s) && !misted && g.near > 0 do say(g, .Spray, 1.15, .4)

	for j, i in did do if j.tile > 0 {
		at := tile_middle(j.tile - 1)
		w.drones[i].to, w.drones[i].stay = at - {0, 12}, 1.4
		space_picked(g, j.tile - 1, j.crop, j.n, j.pay)
		if g.near > 0 do say(g, .Pick, 1.3, .35)
	}
	for t, i in s.tiles do if t.what == int(Building.Hive) + 1 {
		d := &w.drones[i]
		home := tile_middle(i) - {0, 20}
		if d.at == {} do d.at = home
		d.stay -= dt
		if d.stay <= 0 do d.to = home + {math.sin(g.time * 1.3 + f32(i)) * 7, math.cos(g.time * 1.7 + f32(i)) * 2}
		d.at.x = goom.approach(d.at.x, d.to.x, 5, dt)
		d.at.y = goom.approach(d.at.y, d.to.y, 5, dt)
	} else do w.drones[i] = {}

	if s.star > 0 || g.about <= 0 || on_the_way(g) do return
	if s.star_in <= 0 do s.star_in = STAR_LEAST + rand.float32() * (STAR_MOST - STAR_LEAST)
	s.star_in -= dt
	if s.star_in <= 0 do star_fall(g)
}

// It comes down where nothing is.
star_fall :: proc(g: ^Game) {
	s := &g.farm.space
	free: [TILES]int
	n := 0
	for t, i in s.tiles do if t.what == 0 && t.crop == 0 {
		free[n] = i
		n += 1
	}
	s.star_in = 0
	if n == 0 do return
	s.star = free[rand.int_max(n)] + 1
	g.sp.fall = 1
	g.dirty = true
	if g.near > 0 do say(g, .Star)
}

space_picked :: proc(g: ^Game, i, crop, n, pay: int) {
	at := tile_middle(i)
	for k in 0 ..< n do for &y in g.flyers do if y.pay == 0 {
		y = {SPACE_FLYER + crop, at + {f32(k) * 6 - 3, -6}, -f32(k) * .15, pay / n}
		g.due += pay / n
		break
	}
	goom.burst(&g.fx, at - {0, 4}, 7, 55, rl.Color{115, 190, 211, 255}, {7, 4})
	goom.floater(&g.fx, at - {0, 14}, n > 1 ? rl.Color{164, 221, 219, 255} : rl.Color{223, 132, 165, 255}, 10, "+%d", pay)
	g.sp.pop[i] = .6
}

SPACE_FLYER :: 100 // Flyer.crop from here on: of SPACE_CROPS
CRUBEL_FLYER :: 99

crubels_fly :: proc(g: ^Game, from: rl.Vector2, n: int) {
	many := min(n, 6)
	for k in 0 ..< many {
		part := n / many + (k == 0 ? n % many : 0)
		for &y in g.flyers do if y.pay == 0 {
			y = {CRUBEL_FLYER, from + {f32(k * 7 % 11) - 5, f32(k * 5 % 7) - 3}, -f32(k) * .09, part}
			g.due += part
			break
		}
	}
	goom.floater(&g.fx, from - {0, 10}, rl.Color{223, 132, 165, 255}, 10, "+%d", n)
}

// ---------------------------------------------------------------- the hand in space

space_press :: proc(g: ^Game, in_: goom.Input) {
	s, w := &g.farm.space, &g.sp
	m := in_.mouse
	if goom.point_in(m, ENGINE) {
		if g.open do g.open = false
		else do show_board(g, .World)
		w.plan = 0
		say(g, .Tick, g.open ? 1 : .85)
		return
	}
	g.open = false
	i := tile_under(m)
	if s.star > 0 && i == s.star - 1 && w.fall <= 0 {
		n := star_pays(s)
		s.star = 0
		s.crubels += n
		if s.city.owned[int(Spot.Museum)] && rand.float32() < STAR_FINDS { // there was something in it
			more := find_take(g, rand.int_max(len(FINDS)))
			s.crubels += more
			n += more
		}
		crubels_fly(g, tile_middle(i), n)
		goom.burst(&g.fx, tile_middle(i), 22, 90, rl.Color{232, 193, 112, 255}, {5, 3})
		say(g, .Good, 1.2)
		g.dirty = true
		return
	}
	if goom.point_in(m, space_card(0)) {
		w.page, w.plan = 1 - w.page, 0
		say(g, .Tick)
		return
	}
	for k in 0 ..< 7 do if goom.point_in(m, space_card(k + 1)) {
		if w.page == 1 {
			cost, more := building_price(s, Building(k))
			if w.plan == k + 1 || !more do w.plan = 0
			else if s.crubels < cost do spend(g, cost) // says no
			else do w.plan = k + 1
			if w.plan > 0 do say(g, .Tick)
			return
		}
		if !s.seeds[k] {
			if !spend(g, SPACE_CROPS[k].open) do return
			s.seeds[k] = true
			say(g, .Buy)
			r := space_card(k + 1)
			goom.burst(&g.fx, {r.x + 10, r.y + 10}, 14, 70, VIOLET, {6, 5})
		} else do say(g, .Tick)
		s.seed = k
		g.dirty = true
		return
	}
	if c := corner_near(m); c >= 0 && w.plan == int(Building.Mister) + 1 {
		place_mister(g, c)
		return
	}
	if c := mister_under(s, m); c >= 0 && w.plan == 0 {
		g.hold, w.lifted = .Carry, c + 1
		return
	}
	if goom.point_in(m, LIFT_SPACE) && w.plan == 0 {
		if s.city.lift {
			ride(g, .City)
			return
		}
		if !cable_ready(s) {
			say(g, .No)
			return
		}
		if !spend(g, CABLE_PARTS[s.city.cable]) do return
		s.city.cable += 1
		say(g, .Buy)
		if s.city.cable < len(CABLE_PARTS) {
			goom.burst(&g.fx, {LIFT_SPACE.x + 11, 62 - f32(s.city.cable) * 10}, 14, 70, ICY, {5, 5})
			return
		}
		s.city.lift = true
		say(g, .World, wait = .3)
		goom.burst(&g.fx, {LIFT_SPACE.x + 11, 60}, 30, 90, ICY, {5, 24})
		return
	}
	if goom.point_in(m, DOME) && w.plan == 0 {
		if s.casino.open {
			ride(g, .Casino)
			return
		}
		if !spend(g, DIG_COST) do return
		s.casino.open, s.casino.tables[0] = true, true
		say(g, .Dig)
		say(g, .Buy, wait = .2)
		goom.burst(&g.fx, {DOME.x + 20, DOME.y + 28}, 34, 90, DUST, {18, 8})
		return
	}
	if i < 0 {
		if w.plan == 0 && goom.point_in(m, LANDER) do launch(g)
		else if w.plan == 0 && solid(g, m) do g.hold = .Window
		w.plan = 0
		return
	}
	t := &s.tiles[i]
	r := reaches(s)
	switch {
	case !t.open:
		if !frontier(s, i) {
			w.plan = 0
			g.hold = .Window
			return
		}
		if !spend(g, claim_price(s)) do return
		t.open = true
		w.pop[i] = 1
		say(g, .Dig)
		goom.burst(&g.fx, tile_middle(i), 18, 70, DUST, {9, 4})
	case w.plan > 0: place_building(g, i)
	case t.what > 0:
		w.took = space_collect(g, i)
		g.hold, w.carry = .Carry, i + 1
	case t.crop == 0:
		if !r[i].air { // nothing grows in nothing
			g.shy = .5
			w.pop[i] = .5
			say(g, .No)
			return
		}
		g.hold = .Plant
		space_carry(g, in_)
	case tile_ripe(t^):
		g.hold = .Pick
		space_carry(g, in_)
	case:
		g.hold = .Water
		space_carry(g, in_)
	}
}

place_building :: proc(g: ^Game, i: int) {
	s, w := &g.farm.space, &g.sp
	t := &s.tiles[i]
	k := Building(w.plan - 1)
	cost, more := building_price(s, k)
	if t.what > 0 || t.crop > 0 || !more {
		say(g, .No)
		return
	}
	if !spend(g, cost) do return
	t.what, t.till = w.plan, 0
	w.pop[i] = 1
	say(g, .Build)
	goom.burst(&g.fx, tile_middle(i), 14, 60, rl.Color{164, 221, 219, 255}, {9, 4})
	if next, still := building_price(s, k); !still || s.crubels < next do w.plan = 0 // else one more is in hand
}

space_collect :: proc(g: ^Game, i: int) -> bool {
	s := &g.farm.space
	t := &s.tiles[i]
	n := int(t.till)
	if n < 1 do return false
	t.till -= f32(n)
	s.crubels += n
	crubels_fly(g, tile_middle(i) - {0, 10}, n)
	say(g, .Pick, 1.1)
	g.sp.pop[i] = .6
	g.dirty = true
	return true
}

space_carry :: proc(g: ^Game, in_: goom.Input) {
	s := &g.farm.space
	i := tile_under(in_.mouse)
	if i < 0 do return
	t := &s.tiles[i]
	if !t.open || t.what > 0 do return
	#partial switch g.hold {
	case .Plant:
		if t.crop > 0 || !reaches(s)[i].air do return
		if !spend(g, SPACE_CROPS[s.seed].seed) {
			g.hold = .None
			return
		}
		t.crop, t.grow = s.seed + 1, 0
		g.sp.pop[i] = 1
		say(g, .Plant, 1.1 + rand.float32() * .2)
		goom.burst(&g.fx, tile_middle(i), 5, 35, DUST, {5, 2})
	case .Water:
		if t.crop == 0 || tile_ripe(t^) || t.wet > .9 do return
		space_soak(s, i)
		pour_at(g, tile_middle(i), 1)
	case .Pick:
		if !tile_ripe(t^) do return
		crop := t.crop - 1
		n, pay := space_gather(s, i)
		space_picked(g, i, crop, n, pay)
		say(g, .Pick, 1.05 + rand.float32() * .15)
		g.dirty = true
	}
}

// The button is up: what was carried stands where it was let go, and what stood there takes its place.
space_drop :: proc(g: ^Game) {
	s, w := &g.farm.space, &g.sp
	if w.lifted > 0 {
		mister_drop(g)
		return
	}
	from, to := w.carry - 1, tile_under(g.input.mouse)
	w.carry = 0
	if from < 0 || to < 0 || !s.tiles[to].open || s.tiles[to].crop > 0 do return
	if from == to {
		if !w.took do say(g, .Tick)
		w.pop[to] = max(w.pop[to], .6)
		return
	}
	a, b := &s.tiles[from], &s.tiles[to]
	a.what, b.what = b.what, a.what
	a.till, b.till = b.till, a.till
	w.pop[to], w.pop[from] = 1, a.what > 0 ? 1 : 0
	say(g, .Build, 1.1)
	g.dirty = true
}

// The panel of the engine: run by the rules and by the drawing, as the stall is.
world_panel :: proc(u: ^goom.Ui, g: ^Game) {
	s := &g.farm.space
	for k in World_Up {
		if !goom.ui_button(u, world_card(k), WORLD_UPS[k].name, tag = int(k)) do continue
		cost, more := world_price(s, k)
		if !more || !spend(g, cost) do continue
		s.world[int(k)] += 1
		say(g, .World)
		COLORS := [World_Up]rl.Color{.Air = {164, 221, 219, 255}, .Water = {79, 143, 186, 255}, .Soil = {168, 202, 88, 255}, .Life = {223, 132, 165, 255}}
		for x in 0 ..< 10 do goom.burst(&g.fx, {24 + f32(x) * 21, 96 + f32(x * 7 % 4) * 13}, 4, 55, COLORS[k], {12, 5})
		if world_done(s) == len(World_Up) * STEPS_WORLD {
			g.sp.cheer = 8
			say(g, .Good, wait = .8)
		}
	}
	settings(u, g, false)
}
