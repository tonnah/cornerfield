// The misters of space. They stand where four tiles meet, as the sprinklers do on the farm, and take no tile up.
package cornerfield

import "core:math"
import "core:math/rand"
import goom "../../goomengine/goom"
import rl "vendor:raylib"

MIST_COLS, MIST_ROWS :: SP_COLS - 1, SP_ROWS - 1
CORNERS :: MIST_COLS * MIST_ROWS

corner_at :: proc(c: int) -> rl.Vector2 {
	return TILES_AT + {f32(c % MIST_COLS + 1) * TILE.x, f32(c / MIST_COLS + 1) * TILE.y}
}
// The one nearest to this point, or -1 away from the tiles.
corner_near :: proc(p: rl.Vector2) -> int {
	q := p - TILES_AT
	if q.x < 0 || q.y < -4 || q.x >= SP_COLS * TILE.x || q.y >= SP_ROWS * TILE.y do return -1
	x := clamp(int(math.round(q.x / TILE.x)), 1, MIST_COLS)
	y := clamp(int(math.round(q.y / TILE.y)), 1, MIST_ROWS)
	return (y - 1) * MIST_COLS + x - 1
}
// The mister under this point, or -1.
mister_under :: proc(s: ^Space, p: rl.Vector2) -> int {
	for on, c in s.misters do if on {
		at := corner_at(c)
		if goom.point_in(p, {at.x - 5, at.y - 10, 10, 12}) do return c
	}
	return -1
}
// Steps from a corner to a tile: 0 for the four that meet there.
corner_steps :: proc(c, i: int) -> int {
	x, y := c % MIST_COLS, c / MIST_COLS // the tile up and left of it
	tx, ty := i % SP_COLS, i / SP_COLS
	return (tx <= x ? x - tx : tx - x - 1) + (ty <= y ? y - ty : ty - y - 1)
}
corner_icy :: proc(c: int) -> bool {
	for i in 0 ..< TILES do if corner_steps(c, i) == 0 && ground(i) == .Ice do return true
	return false
}
mister_wets :: proc(c, i: int) -> bool {return corner_steps(c, i) <= (corner_icy(c) ? 2 : 1)}

// Not where one stands, nor where nothing is claimed.
corner_free :: proc(s: ^Space, c: int) -> bool {
	if s.misters[c] do return false
	for t, i in s.tiles do if t.open && corner_steps(c, i) == 0 do return true
	return false
}

place_mister :: proc(g: ^Game, c: int) {
	s, w := &g.farm.space, &g.sp
	cost, more := building_price(s, .Mister)
	if !more || !corner_free(s, c) {
		say(g, .No)
		return
	}
	if !spend(g, cost) do return
	s.misters[c] = true
	s.mist = MIST_SECS // shows at once what it does
	mister_lands(g, c)
	say(g, .Build)
	say(g, .Spray, 1.15, .4)
	if next, still := building_price(s, .Mister); !still || s.crubels < next do w.plan = 0
}

mister_drop :: proc(g: ^Game) {
	s, w := &g.farm.space, &g.sp
	from, to := w.lifted - 1, corner_near(g.input.mouse)
	w.lifted = 0
	if from < 0 do return
	if to < 0 || to == from || !corner_free(s, to) {
		w.corner_pop[from] = .6
		say(g, .Tick)
		return
	}
	s.misters[from], s.misters[to] = false, true
	mister_lands(g, to)
	say(g, .Build, 1.1 + rand.float32() * .1)
	g.dirty = true
}

@(private = "file")
mister_lands :: proc(g: ^Game, c: int) {
	g.sp.corner_pop[c] = 1
	goom.burst(&g.fx, corner_at(c), 10, 50, rl.Color{164, 221, 219, 255}, {4, 2})
}

// Until v1.3 a mister took a whole tile. It moves to the corner of that tile from which it waters most of what it did.
misters_mend :: proc(s: ^Space) {
	n := 0
	for &on, c in s.misters {
		if !on do continue
		on = false
		on = n < BUILDINGS[.Mister].most && corner_free(s, c)
		n += int(on)
	}
	for &t, i in s.tiles do if t.what == int(Building.Mister) + 1 {
		t.what, t.till = 0, 0
		if n >= BUILDINGS[.Mister].most do continue
		best, most := -1, -1
		for c in 0 ..< CORNERS do if corner_free(s, c) && corner_steps(c, i) <= 1 {
			keeps := corner_steps(c, i) == 0 ? 100 : 0
			for q, j in s.tiles do if q.open && tiles_near(i, j, ground(i) == .Ice ? 2 : 1) && mister_wets(c, j) do keeps += q.crop > 0 || q.what == int(Building.Home) + 1 ? 3 : 1
			if keeps > most do best, most = c, keeps
		}
		if best < 0 do continue
		s.misters[best] = true
		n += 1
	}
}
