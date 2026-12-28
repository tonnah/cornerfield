// Drawing space: the rocket on both ends of the way, the planet, what stands and grows there, and its panel.
package cornerfield

import "core:fmt"
import "core:math"
import goom "../../goomengine/goom"
import rl "vendor:raylib"

NIGHT :: rl.Color{30, 29, 57, 255}
STEEL_DARK :: rl.Color{36, 30, 62, 255}
STEEL :: rl.Color{64, 39, 81, 255}
STEEL_LIGHT :: rl.Color{122, 54, 123, 255}
PINK :: rl.Color{223, 132, 165, 255}
ICY :: rl.Color{164, 221, 219, 255}

space_crop_pic :: proc(crop: int) -> Pic {return Pic(int(Pic.Moonmoss) + crop)}

// The money of space: a sign nobody on the farm can read, on a purple coin. 7x7.
CRUBEL := [7]string{".ddddd.", "dpWWWpd", "dWppppd", "dWWWpWd", "dWppppd", "dpWWWpd", ".ddddd."}
crubel :: proc(x, y: f32) {
	x, y := math.round(x), math.round(y)
	for row, j in CRUBEL do for ch, i in row do switch ch {
	case 'd': box(x + f32(i), y + f32(j), 1, 1, STEEL_LIGHT)
	case 'p': box(x + f32(i), y + f32(j), 1, 1, {162, 62, 140, 255})
	case 'W': box(x + f32(i), y + f32(j), 1, 1, {250, 214, 232, 255})
	}
}

// What board() is on the farm.
plate :: proc(x, y, w, h: f32) {
	box(x + 1, y, w - 2, h, NIGHT)
	box(x, y + 1, w, h - 2, NIGHT)
	box(x + 1, y + 1, w - 2, h - 2, STEEL)
	box(x + 1, y + 1, w - 2, 1, STEEL_LIGHT)
	box(x + 1, y + h - 2, w - 2, 1, STEEL_DARK)
	for px in ([2]f32{x + 2, x + w - 4}) do for py in ([2]f32{y + 3, y + h - 5}) do box(px, py, 2, 2, ICY)
}

// ---------------------------------------------------------------- the rocket

draw_rocket :: proc(g: ^Game, r: rl.Rectangle, tint: rl.Color) {
	goom.place("rocket", r)
	s := &g.farm.space
	over := goom.point_in(g.input.mouse, r) && !on_the_way(g) && !g.placing && !(g.open && goom.point_in(g.input.mouse, PANEL))
	up := math.round(rocket_up(g))
	burns := g.fly > 0 && (g.fly < GONE || g.fly > FLY_RISEN)
	shake: f32 = g.fly > 0 && g.fly < LIT + .5 ? math.round(math.sin(g.time * 70)) : 0
	look := !s.rocket ? g.farm.parts == 0 ? 0 : 3 + g.farm.parts : burns ? 2 + int(g.time * 16) % 2 : 1
	pic(.Rocket, look, r.x + shake, r.y - up - (over ? 1 : 0), over ? rl.WHITE : tint)
	if burns do glow({r.x + 14, r.y + 58 - up}, 16, AMBER, .8)
}
// In front of whatever hides its foot.
draw_exhaust :: proc(g: ^Game, r: rl.Rectangle, c: rl.Color) {
	if g.fly <= 0 || g.fly > GONE && g.fly < FLY_RISEN + .6 do return
	thick := g.fly < GONE ? clamp(g.fly / .4, 0, 1) * clamp((GONE - g.fly) / .6, 0, 1) : clamp((g.fly - FLY_RISEN - .6) / .5, 0, 1)
	for k in 0 ..< 18 {
		v := math.mod(g.time * 1.1 + f32(k) * .618, 1)
		way: f32 = k % 2 == 0 ? 1 : -1
		at := rl.Vector2{r.x + 14 + way * v * (14 + f32(k % 5) * 5), r.y + r.height - 2 - math.sin(v * 2) * 6 - f32(k % 3) * 2}
		rl.DrawCircleV(at, 2 + v * 5, rl.Fade(c, (1 - v) * .6 * thick))
	}
}

// Behind the hedge.
draw_farm_rocket :: proc(g: ^Game, sun: rl.Color) {draw_rocket(g, ROCKET, sun)}
draw_farm_rocket_marks :: proc(g: ^Game, sun: rl.Color) {
	draw_exhaust(g, ROCKET, goom.mix(sun, WHITE, .5))
	if g.fly > 0 do return
	s := &g.farm.space
	if s.rocket {
		if space_waits(s) do crubel(ROCKET.x + 10, ROCKET.y - 9 - math.abs(math.sin(g.time * 2.4)) * 3)
		return
	}
	if !goom.point_in(g.input.mouse, ROCKET) || g.placing || on_the_way(g) || g.open && goom.point_in(g.input.mouse, PANEL) do return
	cost := ROCKET_PARTS[g.farm.parts]
	draw_done(ROCKET.x + 14, ROCKET.y + 17, farm_done(&g.farm), ROCKET_NEEDS[g.farm.parts])
	p := money(cost)
	digits_o(p, ROCKET.x + 17, ROCKET.y + 24, !rocket_ready(&g.farm) ? STEEL_LIGHT : g.farm.coins >= cost ? GOLD : RED)
	box(ROCKET.x - 1, ROCKET.y + 32, 31, 5, INK)
	for k in 0 ..< len(ROCKET_PARTS) do box(ROCKET.x + f32(k) * 3, ROCKET.y + 33, 2, 3, k < g.farm.parts ? GREEN : WOOD)
	coin(ROCKET.x + 13 - digits_w(p) / 2 - 5, ROCKET.y + 24)
}

// ---------------------------------------------------------------- the sky

// The window is see-through, so space is a haze round the planet: black at first, and a sky once it has air.
draw_space_sky :: proc(g: ^Game) {
	t := g.time
	air := g.sp.world[int(World_Up.Air)] / STEPS_WORLD
	shown := 1 - sunk(g)
	c := goom.mix(rl.Color{16, 12, 34, 255}, {60, 94, 160, 255}, air * .85)
	for k in 0 ..< 9 {
		s := f32(k)
		rl.DrawEllipse(120, 92, 119 - s * 5.5, 91 - s * 6.5, rl.Fade(c, .2 * shown))
	}
	rush: f32 = g.fly > 0 ? 1 : 0
	for k in 0 ..< 46 {
		s := f32(k)
		x, y := math.mod(s * 61.8 + 14, W - 40) + 20, math.mod(s * 23.7 + (g.fly > 0 ? g.fly * 60 : 0), 74) + 5
		dx, dy := (x - 120) / 112, (y - 92) / 84
		if dx * dx + dy * dy > 1 do continue
		b := (math.sin(t * (.7 + f32(k % 5) * .23) + s * 2.4) * .3 + .7) * (1 - air * .55) * shown
		sc := k % 5 == 0 ? PINK : k % 3 == 0 ? FOAM : WHITE
		box(x, y, 1, 1 + rush * 4, rl.Fade(sc, b))
		if k % 9 == 0 {
			box(x - 1, y, 3, 1, rl.Fade(sc, b * .5))
			box(x, y - 1, 1, 3, rl.Fade(sc, b * .5))
		}
	}
	for k in 0 ..< 5 do rl.DrawEllipse(i32(76 + k * 21), i32(34 + (k * 7) % 11), 24, 5 + f32(k % 3) * 2, rl.Fade(k % 2 == 0 ? VIOLET : WATER, .07 * shown))
	pic(.Homeworld, 0, 74, 9 + math.sin(t * .2) * 1.2, rl.Fade(rl.WHITE, shown))
	if world_done(&g.farm.space) == len(World_Up) * STEPS_WORLD do for x in 0 ..< 150 { // northern lights over a living world
		u := f32(x)
		y := 34 + math.sin(u * .06 + t * .5) * 7 + math.sin(u * .13 - t * .3) * 3
		h := 9 + math.sin(u * .21 + t * .8) * 4
		a := math.sin(u / 150 * math.PI) * .3 * shown
		box(45 + u, y, 1, h, rl.Fade(GREEN, a))
		box(45 + u, y + h, 1, h * .7, rl.Fade(PINK, a * .6))
	}
}

// ---------------------------------------------------------------- the planet

// A picture that has gone some way from one frame to the next.
between :: proc(p: Pic, v: f32) {
	a := int(v + .001)
	pic(p, a, 0, 0)
	if part := v - f32(a); part > .01 && a < STEPS_WORLD do pic(p, a + 1, 0, 0, rl.Fade(rl.WHITE, part))
}

draw_space :: proc(g: ^Game) {
	s, w := &g.farm.space, &g.sp
	t := g.time
	m := g.input.mouse
	free := !on_the_way(g) && !(g.open && goom.point_in(m, PANEL))
	r := reaches(s)
	between(.Planet, w.world[int(World_Up.Soil)])
	between(.Pools, w.world[int(World_Up.Water)])
	between(.Flora, w.world[int(World_Up.Life)])
	if w.world[int(World_Up.Water)] > 1 do for k in 0 ..< 6 { // glints on it
		b := math.sin(t * 1.3 + f32(k) * 2.2)
		if b > .3 do box(70 + f32(k) * 17 + math.round(math.sin(t * .4 + f32(k)) * 4), 85 + f32(k % 2), 3, 1, rl.Fade(WHITE, b * .8))
	}

	goom.place("engine", ENGINE)
	lit := goom.point_in(m, ENGINE) && free || g.open && g.board == .World
	pic(.Engine, int(t * (2 + f32(world_done(s)) * .5)) % 4, ENGINE.x, ENGINE.y - (lit ? 1 : 0), lit ? rl.WHITE : {225, 225, 235, 255})
	glow({ENGINE.x + 19, ENGINE.y + 14}, 11, ICY, .35 + math.sin(t * 2) * .15)
	for u in World_Up do if cost, more := world_price(s, u); more && cost <= s.crubels && !(g.open && g.board == .World) {
		crubel(ENGINE.x + 16, ENGINE.y - 4 - math.abs(math.sin(t * 2.4)) * 3)
		break
	}
	draw_dome(g)
	draw_lift_foot(g)
	draw_rocket(g, LANDER, rl.WHITE)
	draw_exhaust(g, LANDER, goom.mix(DUST, WHITE, .45))

	for i in 0 ..< TILES do draw_tile(g, i, r[i])
	if world_level(s, .Air) < STEPS_WORLD do draw_air(r[:], t)
	for row in 0 ..< SP_ROWS {
		for c in 0 ..< SP_COLS do draw_standing_thing(g, row * SP_COLS + c)
		for c in 0 ..< MIST_COLS do if row < MIST_ROWS do draw_mister(g, row * MIST_COLS + c)
		draw_walkers(g, row)
	}
	for q, i in s.tiles do if q.what == int(Building.Hive) + 1 do draw_drone(g, w.drones[i])
	for q, i in s.tiles { // over all that stands
		if q.what > 0 && tile_full(s, i, r[i]) && w.carry != i + 1 {
			at := tile_middle(i)
			crubel(at.x - 3, at.y - 28 - math.abs(math.sin(t * 2.4 + f32(i))) * 3)
		}
	}
	if s.star > 0 do draw_star(g)
	if w.carry > 0 && s.tiles[w.carry - 1].what > 0 {
		i := tile_under(m)
		if i >= 0 && i != w.carry - 1 do draw_reach(g, i, s.tiles[w.carry - 1].what)
		pic(.Buildings, s.tiles[w.carry - 1].what - 1, m.x - 12, m.y - 22, rl.Fade(rl.WHITE, .85))
	}
	if w.lifted > 0 || w.plan == int(Building.Mister) + 1 { // in hand, and drawn to the corners
		c := corner_near(m)
		if c >= 0 {
			fits := corner_free(s, c) || c == w.lifted - 1
			if fits do draw_mist_reach(c)
			mister_pic(corner_at(c), rl.Fade(fits ? rl.WHITE : RED, .8))
		} else do mister_pic(m + {0, 5}, rl.Fade(rl.WHITE, .5))
	} else if w.plan > 0 {
		i := tile_under(m)
		if i >= 0 {
			q := s.tiles[i]
			fits := q.open && q.what == 0 && q.crop == 0
			if fits do draw_reach(g, i, w.plan)
			at := tile_rect(i)
			pic(.Buildings, w.plan - 1, at.x, at.y - 15, rl.Fade(fits ? rl.WHITE : RED, .75))
			if !fits do corners(at, RED)
		} else do pic(.Buildings, w.plan - 1, m.x - 12, m.y - 22, rl.Fade(rl.WHITE, .5))
	}
}

draw_tile :: proc(g: ^Game, i: int, q: Reach) {
	s := &g.farm.space
	t := s.tiles[i]
	r := tile_rect(i)
	goom.place(fmt.tprintf("tile%d", i), r)
	kind := ground(i)
	if !t.open {
		pic(.Tiles, kind == .Crystal ? 5 : kind == .Ice ? 7 : (i * 7 + i / SP_COLS) % 2, r.x, r.y)
		return
	}
	if q.air && t.what == 0 { // only where there is air is it a bed
		pic(.Tiles, 3, r.x, r.y)
		if d := math.ceil(g.sp.damp[i] * 4) / 4; d > 0 do pic(.Tiles, 4, r.x, r.y, rl.Fade(rl.WHITE, d))
		if kind != .Plain do for k in 0 ..< 3 { // what it lies on still shows
			c := kind == .Crystal ? PINK : ICY
			box(r.x + 2 + f32(k), r.y + 11 - f32(k % 2), 1, 1 + f32(k % 2), c)
			box(r.x + 19 + f32(k), r.y + 11 - f32(k % 2), 1, 1 + f32(k % 2), c)
		}
	} else do pic(.Tiles, kind == .Crystal ? 6 : kind == .Ice ? 8 : 2, r.x, r.y)
}

// A shimmer along the line where the air ends.
draw_air :: proc(r: []Reach, t: f32) {
	for q, i in r do if q.air {
		at := tile_rect(i)
		x, y := i % SP_COLS, i / SP_COLS
		for k in 0 ..< 12 {
			b := .35 + .3 * math.sin(t * 2 + f32(k + i) * .8)
			c := rl.Fade(ICY, b)
			if y == 0 || !r[i - SP_COLS].air do box(at.x + f32(k) * 2, at.y, 1, 1, c)
			if y == SP_ROWS - 1 || !r[i + SP_COLS].air do box(at.x + f32(k) * 2, at.y + 13, 1, 1, c)
			if k >= 7 do continue
			if x == 0 || !r[i - 1].air do box(at.x, at.y + f32(k) * 2, 1, 1, c)
			if x == SP_COLS - 1 || !r[i + 1].air do box(at.x + 23, at.y + f32(k) * 2, 1, 1, c)
		}
	}
}

draw_standing_thing :: proc(g: ^Game, i: int) {
	s := &g.farm.space
	q := s.tiles[i]
	t := g.time
	r := tile_rect(i)
	mid := tile_middle(i)
	squash := math.sin(g.sp.pop[i] * math.PI) * .22
	posed := squash > .01
	if posed do goom.pose_begin({mid.x, r.y + 12}, {}, {1 + squash, 1 - squash}, 0)
	defer if posed do goom.pose_end()
	if q.what > 0 {
		if g.sp.carry == i + 1 && tile_under(g.input.mouse) != i do return
		x, y := r.x, r.y - 15
		box(mid.x - 8, r.y + 12, 17, 2, rl.Fade(NIGHT, .4))
		k := Building(q.what - 1)
		if k == .Lamp do glow({mid.x, y + 9}, 15, GOLD, .5 + math.sin(t * 1.7 + f32(i)) * .1)
		pic(.Buildings, q.what - 1, x, y)
		#partial switch k {
		case .Mine: box(x + 11, y + 8 + math.mod(t * 9 + f32(i), 14), 2, 2, WHITE) // the drill turns
		case .Beacon:
			u := math.mod(t * .6 + f32(i) * .3, 1)
			rl.DrawCircleLinesV({mid.x, y + 8}, 2 + u * 12, rl.Fade(PINK, (1 - u) * .7))
		case .Home: if int(t * .7 + f32(i)) % 5 == 0 do box(x + 5, y + 18, 3, 3, WHITE)
		}
		return
	}
	if q.crop == 0 do return
	age := tile_ripe(q) ? 4 : min(int(q.grow * 4), 3)
	air := g.sp.world[int(World_Up.Air)] / STEPS_WORLD
	if age == 4 && (q.crop == 2 || q.crop == 7) do glow({mid.x, r.y - 4}, 12, q.crop == 2 ? AMBER : PINK, .55)
	leaning(space_crop_pic(q.crop - 1), age, r.x, r.y - 15, 27, math.sin(t * .9 + r.x * .1) * .7 + wind(t, r.x, r.y) * air, rl.WHITE)
	if age == 4 {
		u := math.mod(t * .6 + f32(i) * .37, 1)
		if u < .3 {
			k := int(t * .6 + f32(i) * .37)
			at := rl.Vector2{r.x + 5 + f32((k * 7 + i * 3) % 14), r.y - 5 + f32((k * 5 + i) % 13)}
			n := u < .1 || u > .2 ? f32(0) : 1
			box(at.x - n, at.y, 1 + n * 2, 1, WHITE)
			box(at.x, at.y - n, 1, 1 + n * 2, WHITE)
		}
	} else if q.wet <= 0 do drop(mid.x, r.y - (age < 2 ? 1 : 8) + math.round(math.sin(t * 3 + f32(i)) * 1.3))
}

// Its foot on the point.
mister_pic :: proc(at: rl.Vector2, tint: rl.Color) {pic(.Buildings, int(Building.Mister), math.round(at.x) - 12, math.round(at.y) - 27, tint)}

draw_mister :: proc(g: ^Game, c: int) {
	s := &g.farm.space
	if !s.misters[c] || g.sp.lifted == c + 1 do return
	at := corner_at(c)
	goom.place(fmt.tprintf("mister%d", c), {at.x - 5, at.y - 10, 10, 12})
	squash := math.sin(g.sp.corner_pop[c] * math.PI) * .22
	posed := squash > .01
	if posed do goom.pose_begin(at, {}, {1 + squash, 1 - squash}, 0)
	defer if posed do goom.pose_end()
	box(at.x - 5, at.y, 11, 2, rl.Fade(NIGHT, .4))
	mister_pic(at + {0, 1}, rl.WHITE)
	if !misting(s) do return
	far: f32 = corner_icy(c) ? 1.6 : 1
	for d in 0 ..< int(26 * far) {
		u := math.mod(g.time * 1.3 + f32(d) * .381, 1)
		a := f32(d) * 2.4
		box(at.x + math.cos(a) * u * 34 * far, at.y - 10 + math.sin(a) * u * 19 * far + u * 9, 1, 1, rl.Fade(d % 2 == 0 ? WHITE : FOAM, 1 - u * .7))
	}
}
draw_mist_reach :: proc(c: int) {
	for i in 0 ..< TILES do if mister_wets(c, i) do corners(tile_rect(i), rl.Fade(WATER, .75))
}

// Settlers, and what has come to live there.
draw_walkers :: proc(g: ^Game, row: int) {
	s := &g.farm.space
	t := g.time
	y := TILES_AT.y + f32(row + 1) * TILE.y
	people := building_count(s, .Home)
	beasts := world_level(s, .Life) * 2
	for k in 0 ..< people + beasts {
		if k % SP_ROWS != row do continue
		way: f32 = k % 3 == 0 ? -1 : 1
		n := f32(k)
		x := math.mod(n * 47.3 + way * t * (3 + math.mod(n * 1.7, 4)) + 1e4 * 216, 216) + 12
		edge := clamp(min(x - 12, 228 - x) / 10, 0, 1)
		if k < people do goom.pic(Pic.Settler, {math.round(x) - 5, y - 12}, k % 2 * 2 + int(t * 3 + n) % 2, rl.Fade(rl.WHITE, edge), way < 0)
		else do goom.pic(Pic.Critter, {math.round(x) - 7, y - 11}, k % 2 * 2 + int(t * 2.5 + n) % 2, rl.Fade(rl.WHITE, edge), way < 0)
	}
}

draw_drone :: proc(g: ^Game, d: Drone) {
	x, y := math.round(d.at.x), math.round(d.at.y)
	b := int(g.time * 20) % 2 == 0
	box(x - 3, y - 2, 7, 5, NIGHT)
	box(x - 2, y - 1, 5, 3, GOLD)
	box(x, y, 2, 1, NIGHT)
	box(x - (b ? 5 : 3), y - 3, b ? 11 : 7, 1, ICY)
}

draw_star :: proc(g: ^Game) {
	at := tile_middle(g.farm.space.star - 1) - {0, 4}
	if u := g.sp.fall; u > 0 {
		from := at + rl.Vector2{70, -110} * u
		for k in 0 ..< 12 do box(from.x + f32(k) * 2.2, from.y - f32(k) * 3.4, k < 4 ? 3 : 2, k < 4 ? 3 : 2, rl.Fade(k < 4 ? WHITE : GOLD, 1 - f32(k) / 12))
		return
	}
	b := math.sin(g.time * 4) * .5 + .5
	glow(at, 11, GOLD, .6 + b * .3)
	n := 3 + math.round(b)
	box(at.x - n - 1, at.y - 1, n * 2 + 3, 3, NIGHT)
	box(at.x - 1, at.y - n - 1, 3, n * 2 + 3, NIGHT)
	box(at.x - 2, at.y - 2, 5, 5, AMBER)
	box(at.x - n, at.y, n * 2 + 1, 1, GOLD)
	box(at.x, at.y - n, 1, n * 2 + 1, GOLD)
	box(at.x - 1, at.y - 1, 3, 3, WHITE)
}

// Which tiles a building would do something for, standing here.
draw_reach :: proc(g: ^Game, i, what: int) {
	k := Building(what - 1)
	corners(tile_rect(i), WHITE)
	if k == .Mine || k == .Beacon do return
	c := k == .Lamp || k == .Hive ? GOLD : k == .Home ? PINK : ICY
	for j in 0 ..< TILES do if j != i && tiles_near(i, j, 1) do corners(tile_rect(j), rl.Fade(c, .75))
}

// ---------------------------------------------------------------- the sign, the rail, and what the mouse is over

draw_space_face :: proc(g: ^Game) {
	s, w := &g.farm.space, &g.sp
	shake := math.round(math.sin(g.shy * 28) * g.shy * 2)
	x, y := SIGN.x + shake, SIGN.y - math.round(math.sin(g.clink * math.PI) * 2)
	plate(x, y, SIGN.width, SIGN.height)
	crubel(x + 5, y + 6)
	n := money(max(s.crubels - g.due, 0))
	goom.txt(n, x + 15, y + 5, NIGHT)
	goom.txt(n, x + 15, y + 4, g.shy > 0 ? RED : WHITE)

	if in_city(g) {
		draw_city_rail(g)
		return
	}
	if g.at == .Casino {
		draw_casino_rail(g)
		return
	}
	box(60, 152, 173, 3, NIGHT)
	box(60, 152, 173, 1, STEEL_LIGHT)
	for i in 0 ..< 8 {
		r := space_card(i)
		over := goom.point_in(g.input.mouse, r) && !on_the_way(g)
		if i == 0 {
			goom.place("turn", r)
			box(r.x, r.y + 2, 20, 19, NIGHT)
			box(r.x + 1, r.y + 3, 18, 17, over ? PINK : STEEL_LIGHT)
			pic(.Space_Cards, w.page == 0 ? 7 : 8, r.x + 1, r.y + 3) // what is on the other side
			continue
		}
		k := i - 1
		held := w.page == 0 ? s.seed == k : w.plan == i
		cost, shows, can := 0, true, true
		if w.page == 0 {
			goom.place(goom.lower_name(SPACE_CROPS[k].name), r)
			cost, shows = SPACE_CROPS[k].open, !s.seeds[k]
		} else {
			goom.place(goom.lower_name(BUILDINGS[Building(k)].name), r)
			cost, shows = building_price(s, Building(k))
		}
		can = s.crubels >= cost
		top := r.y + (held ? 0 : over ? 1 : 2)
		box(r.x, top, 20, 22, NIGHT)
		box(r.x + 1, top + 1, 18, 20, held ? CREAM : w.page == 0 && shows ? STEEL : w.page == 1 && !(shows && can) ? STEEL : STEEL_LIGHT)
		if held do box(r.x + 1, top + 1, 18, 1, WHITE)
		if w.page == 0 do pic(.Space_Produce, k, r.x + 3, top + (shows ? 2 : 4), shows ? {24, 16, 42, 255} : rl.WHITE)
		else do pic(.Space_Cards, k, r.x + 1, top + 1)
		if shows do digits_o(money(cost), r.x + 10, top + 15, can ? GOLD : w.page == 0 ? CREAM : RED)
		else if w.page == 1 {
			for q in 0 ..< 3 do box(r.x + 6 + f32(q), top + 16 + f32(q), 1, 2, GREEN)
			for q in 0 ..< 5 do box(r.x + 9 + f32(q), top + 17 - f32(q), 1, 2, GREEN)
		}
	}
}

draw_space_hover :: proc(g: ^Game) {
	s, w := &g.farm.space, &g.sp
	m := g.input.mouse
	for k in 0 ..< 7 {
		r := space_card(k + 1)
		if !goom.point_in(m, r) do continue
		if w.page == 1 {
			info := BUILDINGS[Building(k)]
			wide := max(goom.txt_w(info.says), goom.txt_w(info.name) + f32(info.most) * 4 + 6) + 14
			x := math.floor(clamp(r.x + 10 - wide / 2, 2, W - wide - 2))
			plate(x, 121, wide, 27)
			goom.txt(info.name, x + 7, 124, GOLD)
			for q in 0 ..< info.most do box(x + wide - 7 - f32(info.most - q) * 4, 128, 3, 3, q < building_count(s, Building(k)) ? GREEN : NIGHT)
			goom.txt(info.says, x + 7, 135, CREAM)
			return
		}
		if !s.seeds[k] do return
		c := SPACE_CROPS[k]
		a, b := money(c.seed), money(space_sells(s, k))
		wide := goom.txt_w(c.name) + digits_w(a) + digits_w(b) + 41
		x := math.floor(clamp(r.x + 10 - wide / 2, 2, W - wide - 2))
		plate(x, 132, wide, 16)
		goom.txt(c.name, x + 7, 136, CREAM)
		n := x + 11 + goom.txt_w(c.name)
		crubel(n, 137)
		digits(a, n + 9, 138, CREAM)
		n += 12 + digits_w(a)
		for q in 0 ..< 3 do box(n + f32(q), 138 + f32(q), 1, 5 - f32(q) * 2, GREEN)
		digits(b, n + 6, 138, GREEN)
		return
	}
	if w.plan > 0 || w.lifted > 0 do return
	if c := mister_under(s, m); c >= 0 && w.carry == 0 && g.hold == .None {
		draw_mist_reach(c)
		return
	}
	i := tile_under(m)
	if i < 0 || w.carry > 0 && tile_under(m) != w.carry - 1 do return
	q := s.tiles[i]
	r := tile_rect(i)
	near := reaches(s)
	switch {
	case s.star == i + 1:
	case !q.open:
		if !frontier(s, i) do return
		corners(r, CREAM)
		cost := claim_price(s)
		n := digits_w(money(cost))
		digits_o(money(cost), r.x + 17, r.y + 5, s.crubels >= cost ? GOLD : RED)
		crubel(r.x + 17 - math.floor(n / 2) - 10, r.y + 4)
	case q.what > 0:
		k := Building(q.what - 1)
		draw_reach(g, i, q.what)
		if k != .Home && k != .Mine do return
		// what it brings in a minute; and for a home, which of the four things it likes are there
		pays := money(int(math.round(tile_pays(s, i, near[i]) * 60)))
		wide := digits_w(pays) + 32 + (k == .Home ? 46 : 0)
		x := math.floor(clamp(r.x + 12 - wide / 2, 2, W - wide - 2))
		y := r.y - 34
		plate(x, y, wide, 17)
		crubel(x + 6, y + 5)
		digits(pays, x + 15, y + 6, near[i].air || k == .Mine ? GREEN : RED)
		clock(x + 18 + digits_w(pays), y + 4)
		if k != .Home do return
		bx := x + 32 + digits_w(pays)
		have := [LIKES]bool{near[i].crops, near[i].water, near[i].lamps > 0, near[i].home}
		lit := [LIKES]rl.Color{GREEN, WATER, GOLD, PINK}
		for on, j in have {
			c := on ? lit[j] : NIGHT
			ex := bx + f32(j) * 10
			switch j {
			case 0: // a leaf
				box(ex + 3, y + 5, 1, 7, c)
				box(ex, y + 5, 3, 2, c)
				box(ex + 4, y + 7, 3, 2, c)
			case 1: // a drop
				box(ex + 3, y + 4, 1, 2, c)
				box(ex + 2, y + 6, 3, 2, c)
				box(ex + 1, y + 8, 5, 3, c)
			case 2: // a sun
				box(ex + 2, y + 6, 3, 3, c)
				for p in ([4]rl.Vector2{{3, 4}, {3, 10}, {0, 7}, {6, 7}}) do box(ex + p.x, y + p.y, 1, 1, c)
			case 3: // a roof
				box(ex + 3, y + 4, 1, 1, c)
				box(ex + 2, y + 5, 3, 1, c)
				box(ex + 1, y + 6, 5, 1, c)
				box(ex + 1, y + 7, 5, 4, c)
			}
		}
	case:
		if !near[i].air { // no bed: only for building on
			corners(r, rl.Fade(CREAM, .6))
			return
		}
		corners(r, WHITE)
		if q.crop > 0 && !tile_ripe(q) {
			box(r.x + 3, r.y + 12, 18, 4, NIGHT)
			box(r.x + 4, r.y + 13, 16, 2, STEEL)
			box(r.x + 4, r.y + 13, math.ceil(16 * q.grow), 2, GREEN)
		}
	}
}

// ---------------------------------------------------------------- the engine's panel

World_Said :: struct {
	g:    ^Game,
	card: int, // the one under the mouse, or -1
	hide: bool, // that one is
}

draw_world :: proc(g: ^Game) {
	s := &g.farm.space
	said := World_Said{g = g, card = -1}
	u := goom.ui_draw(&g.menu, world_look, &said)
	world_panel(&u, g)
	goom.ui_end(&u)
	if said.card >= 0 {
		k := World_Up(said.card)
		goom.txt(WORLD_UPS[k].name, PANEL.x + 8, PANEL.y + 49, GOLD)
		goom.txt(k == .Air && world_level(s, k) == STEPS_WORLD - 1 ? AIR_LAST : WORLD_UPS[k].says, PANEL.x + 8, PANEL.y + 60, CREAM)
		return
	}
	if said.hide {
		draw_hide_line()
		return
	}
	// how far the world has come
	for i in 0 ..< len(World_Up) * STEPS_WORLD {
		x := PANEL.x + 9 + f32(i) * 10
		box(x, PANEL.y + 55, 9, 8, NIGHT)
		box(x + 1, PANEL.y + 56, 7, 6, i < world_done(s) ? goom.mix(VIOLET, GREEN, f32(i) / 15) : STEEL_DARK)
	}
}

world_look :: proc(p: goom.Part, data: rawptr) {
	said := (^World_Said)(data)
	if p.kind != .Button do return
	g := said.g
	s := &g.farm.space
	if p.tag >= len(Upgrade) {
		draw_setting(&g.farm, Setting(p.tag - len(Upgrade)), p.r, p.hot)
		said.hide ||= p.hot && p.tag - len(Upgrade) == int(Setting.Hide)
		return
	}
	k := World_Up(p.tag)
	if p.hot do said.card = p.tag
	cost, more := world_price(s, k)
	can := more && s.crubels >= cost
	r := p.r
	box(r.x, r.y, r.width, r.height, NIGHT)
	box(r.x + 1, r.y + 1, r.width - 2, r.height - 2, p.hot ? CREAM : can ? STEEL_LIGHT : STEEL_DARK)
	pic(.World_Icons, p.tag, r.x + 10, r.y + (p.hot ? 1 : 2))
	for j in 0 ..< STEPS_WORLD do box(r.x + 11 + f32(j) * 5, r.y + 24, 4, 4, j < world_level(s, k) ? GREEN : NIGHT)
	if more {
		n := digits_w(money(cost))
		crubel(r.x + 16 - math.floor(n / 2), r.y + 31)
		digits_o(money(cost), r.x + 25, r.y + 32, can ? GOLD : RED)
	} else {
		for q in 0 ..< 3 do box(r.x + 16 + f32(q), r.y + 33 + f32(q), 1, 2, GREEN)
		for q in 0 ..< 5 do box(r.x + 19 + f32(q), r.y + 34 - f32(q), 1, 2, GREEN)
	}
}
