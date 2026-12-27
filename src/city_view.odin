// Drawing the city: the lift's two ends, the deck with its five buildings and whoever is about, and the buildings' panels.
package cornerfield

import "core:fmt"
import "core:math"
import goom "../../goomengine/goom"
import rl "vendor:raylib"

SPOT_FOOT := [Spot]f32{.Hotel = 97, .Diner = 49, .Docks = 79, .Museum = 59, .Bazaar = 47, .Theatre = 65, .Clinic = 51, .Vault = 53, .Embassy = 61, .Tower = 23} // the row of the picture that stands on the deck
WINDOW_X := [4]f32{9, 22, 35, 48} // of the hotel's picture, as art/city.py has them
WINDOW_Y := [2]f32{42, 61}
SHIP_AT := [SHIPS]rl.Vector2{{26, 16}, {3, 36}, {26, 56}} // of the docks'
CLIMATES := [Climate]rl.Color{.Hot = {207, 87, 60, 255}, .Wet = {79, 143, 186, 255}, .Dark = {64, 39, 81, 255}, .Light = {199, 207, 204, 255}}

spot_pic :: proc(k: Spot) -> Pic {return Pic(int(Pic.Hotel) + int(k))}
// f: 0 standing, 1 blinking, 2 glad
alien :: proc(kind: int, f: int, x, y: f32, tint := rl.WHITE, left := false) {goom.pic(Pic.Aliens, {math.round(x), math.round(y)}, (kind - 1) * 3 + f, tint, left)}
blinks :: proc(t: f32, seed: int) -> int {return math.mod(t + f32(seed) * 1.37, 3.1) < .16 ? 1 : 0}

crown :: proc(x, y: f32) {
	box(x - 1, y - 1, 7, 5, NIGHT)
	for k in 0 ..< 3 do box(x + f32(k) * 2, y, 1, 1, GOLD)
	box(x, y + 1, 5, 2, GOLD)
	box(x + 2, y + 1, 1, 1, RED)
}

// ---------------------------------------------------------------- the lift

draw_lift_foot :: proc(g: ^Game) {
	s := &g.farm.space
	c := &s.city
	r := LIFT_SPACE
	goom.place("lift", r)
	over := goom.point_in(g.input.mouse, r) && !on_the_way(g) && g.sp.plan == 0 && !(g.open && goom.point_in(g.input.mouse, PANEL))
	top := c.lift ? 0 : r.y + 40 - f32(c.cable) * 13
	if c.cable > 0 { // it grows out of its foot
		box(r.x + 9, top, 1, r.y + 40 - top, {168, 181, 178, 255})
		box(r.x + 11, top, 1, r.y + 40 - top, {87, 114, 119, 255})
		for y := r.y + 38; y > top; y -= 4 do box(r.x + 10, y, 1, 1, {129, 151, 150, 255})
		if !c.lift do box(r.x + 8, top - 1, 5, 2, int(g.time * 2) % 2 == 0 ? AMBER : STEEL_LIGHT)
	}
	if c.lift {
		for k in 0 ..< 3 do box(r.x + 9, math.mod(g.time * 14 + f32(k) * 22, 62), 3, 1, ICY)
	}
	pic(.Lift, c.lift ? 1 : 0, r.x - 1, r.y - (over ? 1 : 0), over ? rl.WHITE : {230, 230, 240, 255})
	if c.lift {
		if city_waits(c) do crubel(r.x + 7, r.y + 13 - math.abs(math.sin(g.time * 2.4)) * 3)
	} else if over {
		cost := CABLE_PARTS[c.cable]
		draw_done(r.x + 11, r.y + 21, planet_done(s), CABLE_NEEDS[c.cable])
		if cable_ready(s) do price_o(r.x + 11, r.y + 28, cost, s.crubels >= cost)
		else {
			digits_o(money(cost), r.x + 16, r.y + 28, STEEL_LIGHT)
			crubel(r.x + 6 - math.floor(digits_w(money(cost)) / 2), r.y + 27)
		}
	}
}

// How much of a place is finished, and the notch it has to reach before the next part can be had.
draw_done :: proc(cx, y, done, needs: f32) {
	WIDE :: 36
	x := math.floor(cx - WIDE / 2)
	ok := enough(done, needs)
	box(x - 1, y - 1, WIDE + 2, 6, NIGHT)
	box(x, y, WIDE, 4, STEEL_DARK)
	box(x, y, math.round(WIDE * min(done, 1)), 4, ok ? GREEN : AMBER)
	box(x + math.round(WIDE * needs) - 1, y - 2, 1, 8, WHITE)
}

// A price in crubels on top of whatever is there, centred.
price_o :: proc(cx, y: f32, cost: int, can: bool) {
	p := money(cost)
	w := digits_w(p)
	digits_o(p, cx + 5, y, can ? GOLD : RED)
	crubel(cx - math.floor(w / 2) - 5, y - 1)
}

// ---------------------------------------------------------------- the deck

draw_city :: proc(g: ^Game) {
	s := &g.farm.space
	c, w := &s.city, &g.ct
	t := g.time
	m := g.input.mouse
	uptown := g.at == .Uptown
	pic(.City, uptown ? 1 : 0, 0, 0)
	for k in 0 ..< 5 { // traffic between the towers
		n := f32(k)
		way: f32 = k % 2 == 0 ? 1 : -1
		x := math.mod(n * 71 + way * t * (13 + n * 4) + 1e4 * 216, 216) + 12
		y := 58 + math.mod(n * 17, 40) + math.sin(t + n) * 1.5
		box(x, y, 4, 2, k % 3 == 0 ? PINK : k % 3 == 1 ? ICY : AMBER)
		for q in 1 ..< 5 do box(x - way * f32(q) * 2 + (way > 0 ? 0 : 3), y + 1, 1, 1, rl.Fade(k % 3 == 0 ? PINK : k % 3 == 1 ? ICY : AMBER, .6 - f32(q) * .12))
	}
	for k in Spot do if street(k) == g.at {
		r := spot_place(k)
		goom.place(goom.lower_name(k), r)
		over := goom.point_in(m, r) && !on_the_way(g) && !(g.open && goom.point_in(m, PANEL)) || g.open && g.board == .City && g.spot == k
		own := c.owned[int(k)]
		x, y := r.x - 2, DECK - SPOT_FOOT[k] - (over ? 1 : 0)
		squash := math.sin(w.pop[int(k)] * math.PI) * .07
		posed := squash > .005
		if posed do goom.pose_begin({r.x + r.width / 2, DECK}, {}, {1 + squash, 1 - squash}, 0)
		pic(spot_pic(k), own ? 1 : 0, x, y, own ? over ? rl.WHITE : {232, 232, 242, 255} : rl.Fade(rl.WHITE, over ? 1 : .6 + math.sin(t * 1.5 + f32(int(k))) * .1))
		if own do draw_spot_life(g, k, x, y)
		if posed do goom.pose_end()
	}
	draw_folk_of_all_kinds(g)
	draw_tram(g)
	if !uptown {
		goom.place("lift", LIFT_CITY)
		over := goom.point_in(m, LIFT_CITY) && !on_the_way(g)
		pic(.Lift, 2, LIFT_CITY.x - 1, LIFT_CITY.y + LIFT_CITY.height - 53 - (over ? 1 : 0), over ? rl.WHITE : {230, 230, 240, 255})
		if space_waits(s) do crubel(LIFT_CITY.x + 7, LIFT_CITY.y - 10 - math.abs(math.sin(t * 2.4)) * 3)
	}

	for k in Spot do if street(k) == g.at { // over all that stands there
		r := spot_place(k)
		if k == .Tower do r.y = TOWER_FEET - f32(floors_n(c)) * FLOOR_TALL - 2
		cx := math.round(r.x + r.width / 2)
		b := math.abs(math.sin(t * 2.4 + f32(int(k)))) * 3
		y := k == .Hotel ? r.y - 14 : r.y - 9
		if g.open && g.board == .City && g.spot == k do continue
		if spot_waits(c, k) do crubel(cx - 3, y - b)
		else if spot_asks(c, k) { // somebody would like a word
			box(cx - 5, y - b, 11, 7, NIGHT)
			box(cx - 4, y + 1 - b, 9, 5, WHITE)
			box(cx - 1, y + 7 - b, 3, 1, NIGHT)
			box(cx, y + 6 - b, 1, 1, WHITE)
			for q in 0 ..< 3 do box(cx - 3 + f32(q) * 3, y + 3 - b, 1, 1, int(t * 3) % 3 == q ? PINK : NIGHT)
		}
	}
	if w.saucer > 0 && !uptown { // from the right, down on to the roof, and off
		r := spot_place(.Hotel)
		u := 1 - w.saucer
		at := rl.Vector2{r.x + 30, r.y + 8}
		if u < .4 do at += rl.Vector2{150, -40} * (1 - goom.ease_out(u / .4))
		if u > .65 do at += rl.Vector2{-90, -70} * goom.ease_in((u - .65) / .35)
		at.y += math.sin(t * 9) * 1.2 - 8
		x, y := math.round(at.x), math.round(at.y)
		box(x - 5, y - 6, 10, 5, NIGHT)
		box(x - 4, y - 5, 8, 4, ICY)
		box(x - 11, y - 2, 22, 5, NIGHT)
		box(x - 10, y - 1, 20, 2, {199, 207, 204, 255})
		box(x - 8, y + 1, 16, 1, {87, 114, 119, 255})
		for q in 0 ..< 4 do box(x - 7 + f32(q) * 4, y, 2, 1, int(t * 8) % 4 == q ? GOLD : PINK)
		if u > .4 && u < .65 do for q in 0 ..< 3 do box(x - 3 - f32(q), y + 3 + f32(q) * 3, 6 + f32(q) * 2, 3, rl.Fade(ICY, .35))
	}
}

// What moves in and on a building that is owned.
draw_spot_life :: proc(g: ^Game, k: Spot, x, y: f32) {
	s := &g.farm.space
	c := &s.city
	t := g.time
	switch k {
	case .Hotel:
		for r, i in c.rooms { // every window is a room
			wx, wy := x + WINDOW_X[i % 4], y + WINDOW_Y[i / 4]
			if !r.open do continue
			lit := CLIMATES[room_climate(i)]
			if r.guest.kind == 0 {
				box(wx + 1, wy + 2, 6, 7, goom.mix(lit, NIGHT, .55))
				continue
			}
			box(wx + 1, wy + 1, 6, 9, room_climate(i) == .Dark ? rl.Color{122, 54, 123, 255} : lit)
			box(wx, wy + 3, 8, 5, room_climate(i) == .Dark ? rl.Color{122, 54, 123, 255} : lit)
			bob := math.round(math.sin(t * 1.4 + f32(i) * 2))
			EYES := [4]rl.Color{GOLD, GREEN, {30, 16, 34, 255}, PINK}
			box(wx + 2, wy + 5 + bob, 4, 4 - bob, EYES[r.guest.kind - 1])
			box(wx + 2, wy + 6 + bob, 1, 1, WHITE)
			box(wx + 4, wy + 6 + bob, 1, 1, WHITE)
		}
		if int(t * 5) % 23 != 0 do glow({x + 34, y + 10}, 16, GOLD, .3)
	case .Diner:
		glow({x + 18, y + 34}, 12, AMBER, .3)
		for o, i in c.orders do if o.kind > 0 do alien(o.kind, order_ready(o) ? 2 : blinks(t, i), x + 5 + f32(i) * 7, y + 25)
		smoke(t, x + 34, y + 14, 0, {164, 221, 219, 255}, 3)
	case .Docks:
		for h, i in c.ships {
			if i >= ships(c) do continue
			at := rl.Vector2{x, y} + SHIP_AT[i]
			a := g.ct.away[i]
			way: f32 = i == 1 ? -1 : 1
			if h.to > 0 && h.left > 0 && a <= 0 do continue
			if a > 0 do at += rl.Vector2{way * 130, -90} * goom.ease_in(1 - a)
			if a < 0 do at += rl.Vector2{way * 130, -90} * goom.ease_in(-a)
			if a != 0 do glow({at.x + 9 - way * 9, at.y + 6}, 6, AMBER, .9)
			goom.pic(Pic.Ships, {math.round(at.x), math.round(at.y)}, i, rl.WHITE, way < 0)
		}
		if int(t * 1.5) % 2 == 0 do box(x + 23, y, 1, 1, RED)
	case .Museum: glow({x + 23, y + 42}, 13, GOLD, .25 + f32(find_count(c)) * .03)
	case .Bazaar:
		for q in 0 ..< 2 do glow({x + 9 + f32(q) * 26, y + 29}, 8, AMBER, .5 + math.sin(t * 2 + f32(q) * 2) * .15)
		if c.trader.kind > 0 do alien(c.trader.kind, blinks(t, 5), x + 16, y + 24)
		if g.ct.sulk > 0 do for q in 0 ..< 4 do box(x + 12 + f32(q) * 7, y + 24 - math.mod(t * 20 + f32(q) * 5, 14), 2, 2, rl.Fade(RED, .7))
	case .Theatre ..= .Tower: draw_uptown_life(g, k, x, y)
	}
}

draw_folk_of_all_kinds :: proc(g: ^Game) {
	c := &g.farm.space.city
	t := g.time
	many := 0
	for on, i in c.owned do many += int(on && street(Spot(i)) == g.at)
	from: f32 = g.at == .Uptown ? 34 : c.owned[int(Spot.Hotel)] ? 94 : 13 // clear of those who wait
	to: f32 = g.at == .Uptown ? 227 : 208
	wide := to - from
	for k in 0 ..< many + 2 { // on their way somewhere
		n := f32(k)
		way: f32 = k % 2 == 0 ? 1 : -1
		x := math.mod(n * 61 + way * t * (6 + math.mod(n * 2.3, 5)) + 1e4 * wide, wide) + from
		y := 143 - f32(k % 2) * 3
		edge := clamp(min(x - from, to - x) / 10, 0, 1)
		box(x - 4, y - 1, 9, 2, rl.Fade(NIGHT, .35 * edge))
		alien(k % KINDS + 1, int(t * 4 + n) % 2, x - 7, y - 15 - math.abs(math.sin(t * 5 + n)) * 1.5, rl.Fade(rl.WHITE, edge), way < 0)
	}
	if g.at == .Uptown {
		draw_waiting_room(g)
		return
	}
	for q, i in c.queue do if q.kind > 0 { // before the hotel, with their bags
		x := 40 + f32(i) * 13
		box(x - 4, 131, 9, 2, rl.Fade(NIGHT, .35))
		alien(q.kind, blinks(t, i * 3), x - 7, 117)
		box(x + 4, 127, 6, 5, NIGHT)
		box(x + 5, 128, 4, 3, q.vip ? GOLD : WOOD_LIGHT)
		if q.vip do crown(x - 3, 114)
	}
	if u := g.ct.to_room; u > 0 && g.ct.guest.kind > 0 do alien(g.ct.guest.kind, 2, 38 - (1 - u) * 14, 117 - (1 - u) * 7, rl.Fade(rl.WHITE, min(u * 3, 1)), true)
}

draw_city_hover :: proc(g: ^Game) {
	c := &g.farm.space.city
	if r := TRAM_CITY; g.at == .City && !c.top.tram && goom.point_in(g.input.mouse, r) do price_o(r.x + 8, r.y + 3, TRAM_COST, g.farm.space.crubels >= TRAM_COST)
	for k in Spot do if r := spot_place(k); street(k) == g.at && !c.owned[int(k)] && goom.point_in(g.input.mouse, r) {
		cost := SPOTS_IN_CITY[k].cost
		price_o(r.x + r.width / 2, r.y + r.height / 2, cost, g.farm.space.crubels >= cost)
	}
}

// What the city has come to: who has stayed, what was found, and what the trader sold that still works.
draw_city_rail :: proc(g: ^Game) {
	c := &g.farm.space.city
	r := LEDGER
	plate(r.x, r.y, r.width, r.height)
	alien(1 + int(g.time * .3) % KINDS, 0, r.x + 6, r.y + 2)
	n := money(c.stayed)
	digits(n, r.x + 23, r.y + 7, WHITE)
	x := r.x + 47
	for on, i in c.finds do box(x + f32(i % 6) * 5, r.y + 5 + f32(i / 6) * 5, 4, 4, on ? GOLD : NIGHT)
	x = r.x + 86
	for left, i in c.boosts do if left > 0 {
		pic(.Wares, i, x, r.y + 2)
		digits(fmt.tprintf("%d", int(math.ceil(left / 60))), x + 16, r.y + 7, GREEN)
		x += 27
	}
}

// ---------------------------------------------------------------- the panels

City_Said :: struct {
	g:       ^Game,
	says:    string, // instead of the name
	room:    int, // under the mouse, or -1
}

draw_city_board :: proc(g: ^Game) {
	s := &g.farm.space
	c := &s.city
	k := g.spot
	info := SPOTS_IN_CITY[k]
	if !c.owned[int(k)] do goom.txt(info.says, PANEL.x + 8, PANEL.y + 22, CREAM)
	else do #partial switch k {
	case .Docks: for i in 0 ..< SHIPS { // the tracks, under what can be clicked
		r := ship_rect(i)
		box(r.x, r.y, r.width, r.height, STEEL_DARK)
		if i >= ships(c) do continue
		pic(.Ships, i, r.x, r.y + 2)
		h := c.ships[i]
		if h.to == 0 || h.left <= 0 do continue
		trip := TRIPS[h.to - 1]
		u := 1 - h.left / (trip.mins * 60)
		for q in 0 ..< 23 do box(r.x + 22 + f32(q) * 5, r.y + 8, 2, 1, f32(q) / 23 < u ? ICY : STEEL_LIGHT)
		pic(.Trips, h.to - 1, r.x + 138, r.y + 2)
		pic(.Ships, i, r.x + 18 + u * 104, r.y + 2)
		mins := fmt.tprintf("%d", int(math.ceil(h.left / 60)))
		clock(r.x + 154, r.y + 4)
		digits(mins, r.x + 166, r.y + 6, CREAM)
	}
	case .Hotel: draw_desk(g)
	case .Bazaar: draw_trader(g)
	case .Theatre ..= .Tower: draw_uptown_board(g)
	}
	said := City_Said{g = g, room = -1}
	u := goom.ui_draw(&g.menu, city_look, &said)
	city_panel(&u, g)
	goom.ui_end(&u)
	goom.txt(said.says != "" ? said.says : info.name, PANEL.x + 8, PANEL.y + 5, said.says != "" ? CREAM : GOLD)
}

// Who stands at the desk, where it would like to sleep and for how long.
draw_desk :: proc(g: ^Game) {
	c := &g.farm.space.city
	box(PANEL.x + 6, PANEL.y + 41, 68, 29, STEEL_DARK)
	q := c.queue[g.ct.pick]
	if q.kind == 0 do return
	pic(.Rooms, q.kind - 1, PANEL.x + 8, PANEL.y + 44)
	alien(q.kind, 2, PANEL.x + 13, PANEL.y + 50)
	for i in 0 ..< q.nights { // moons
		x, y := PANEL.x + 38 + f32(i) * 8, PANEL.y + 45
		box(x + 1, y, 3, 1, GOLD)
		box(x, y + 1, 2, 4, GOLD)
		box(x + 1, y + 5, 3, 1, GOLD)
	}
	crubel(PANEL.x + 37, PANEL.y + 56)
	digits(money(guest_pays(c, q, q.kind - 1)), PANEL.x + 47, PANEL.y + 57, q.vip ? GOLD : GREEN)
	if q.vip do crown(PANEL.x + 66, PANEL.y + 65)
}

draw_trader :: proc(g: ^Game) {
	c := &g.farm.space.city
	box(PANEL.x + 6, PANEL.y + 20, 46, 50, STEEL_DARK)
	if c.trader.kind == 0 {
		box(PANEL.x + 14, PANEL.y + 60, 30, 3, WOOD_DARK)
		if g.ct.sulk > 0 do for q in 0 ..< 3 do box(PANEL.x + 20 + f32(q) * 7, PANEL.y + 50 - math.mod(g.time * 15 + f32(q) * 6, 18), 3, 3, rl.Fade(RED, .7))
		return
	}
	t := c.trader
	at := rl.Vector2{PANEL.x + 29, PANEL.y + 66}
	goom.pose_begin(at, {}, {2, 2}, 0)
	alien(t.kind, t.haggled == 0 ? 2 : haggle_risk(c) > .4 ? 1 : blinks(g.time, 1), at.x - 7, at.y - 16)
	goom.pose_end()
	if t.haggled > 0 do for q in 0 ..< min(t.haggled, 5) do box(PANEL.x + 11 + f32(q) * 5, PANEL.y + 23, 3, 5, goom.mix(GOLD, RED, f32(q) / 4)) // patience going
	if t.ware == .Find do pic(.Finds, t.find - 1, PANEL.x + 57, PANEL.y + 21)
	else do pic(.Wares, int(t.ware), PANEL.x + 57, PANEL.y + 21)
	goom.txt(t.ware == .Find ? FINDS[t.find - 1] : WARES[t.ware].name, PANEL.x + 75, PANEL.y + 21, WHITE)
	goom.txt(WARES[t.ware].says, PANEL.x + 56, PANEL.y + 36, CREAM)
}

press_plate :: proc(r: rl.Rectangle, hot, can: bool) {
	box(r.x, r.y, r.width, r.height, NIGHT)
	box(r.x + 1, r.y + 1, r.width - 2, r.height - 2, hot && can ? CREAM : can ? STEEL_LIGHT : STEEL_DARK)
	if can do box(r.x + 1, r.y + r.height - 3, r.width - 2, 2, hot ? PINK : STEEL)
}

city_look :: proc(p: goom.Part, data: rawptr) {
	said := (^City_Said)(data)
	if p.kind != .Button do return
	g := said.g
	s := &g.farm.space
	c := &s.city
	k := g.spot
	r := p.r
	switch p.tag {
	case TAG_BUY:
		cost := SPOTS_IN_CITY[k].cost
		press_plate(r, p.hot, s.crubels >= cost)
		price_o(r.x + r.width / 2, r.y + 7, cost, s.crubels >= cost)
		return
	case TAG_BETTER:
		cost, more := spot_up_price(c, k)
		can := more && s.crubels >= cost
		press_plate(r, p.hot, can)
		for j in 0 ..< SPOT_STEPS do box(r.x + 3 + f32(j) * 4, r.y + 4, 3, 4, j < spot_level(c, k) ? GREEN : NIGHT)
		if more {
			n := money(cost)
			digits_o(n, r.x + r.width - 4 - digits_w(n) / 2, r.y + 4, can ? GOLD : RED)
		} else {
			for q in 0 ..< 3 do box(r.x + 26 + f32(q), r.y + 5 + f32(q), 1, 2, GREEN)
			for q in 0 ..< 5 do box(r.x + 29 + f32(q), r.y + 6 - f32(q), 1, 2, GREEN)
		}
		if p.hot do said.says = SPOTS_IN_CITY[k].better
		return
	}
	switch k {
	case .Hotel:
		if p.tag < TAG_ROOM {
			q := c.queue[p.tag]
			held := p.tag == g.ct.pick
			box(r.x, r.y, r.width, r.height, NIGHT)
			box(r.x + 1, r.y + 1, r.width - 2, r.height - 2, held ? CREAM : p.hot ? PINK : STEEL_LIGHT)
			alien(q.kind, blinks(g.time, p.tag * 3), r.x + 1, r.y + 2)
			if q.vip do crown(r.x + 5, r.y - 1)
			return
		}
		draw_room(g, p.tag - TAG_ROOM, r, p.hot)
	case .Diner: draw_order(g, p)
	case .Docks:
		if p.tag >= TAG_BACK {
			h := c.ships[p.tag - TAG_BACK]
			press_plate(r, p.hot, true)
			pic(.Ships, p.tag - TAG_BACK, r.x + 1, r.y + 2)
			pic(.Trips, h.to - 1, r.x + 24, r.y + 2)
			price_o(r.x + 80, r.y + 5, h.loot, true)
			if h.find > 0 do pic(.Finds, h.find - 1, r.x + 120, r.y + 1)
			return
		}
		t := TRIPS[p.tag % 10]
		can := s.crubels >= t.cost
		press_plate(r, p.hot, can)
		pic(.Trips, p.tag % 10, r.x + 1, r.y + 1)
		digits_o(fmt.tprintf("%d", int(t.mins)), r.x + 19, r.y + 5, CREAM)
		clock(r.x + 25, r.y + 3)
		digits_o(money(t.cost), r.x + 45, r.y + 5, can ? GOLD : RED)
		if p.hot do said.says = t.name
	case .Museum:
		if p.tag == TAG_BOX {
			press_plate(r, p.hot, c.box >= 1)
			price_o(r.x + r.width / 2, r.y + 5, int(c.box), true)
			n := money(int(math.round(box_pays(c) * 60)))
			digits_o(n, r.x + r.width / 2 - 6, r.y + 14, GREEN)
			clock(r.x + r.width / 2 + 5, r.y + 12)
			return
		}
		on := c.finds[p.tag]
		box(r.x, r.y, r.width, r.height, NIGHT)
		box(r.x + 1, r.y + 1, r.width - 2, r.height - 2, on ? p.hot ? CREAM : STEEL_LIGHT : STEEL_DARK)
		box(r.x + 1, r.y + r.height - 4, r.width - 2, 3, on ? GOLD : STEEL)
		pic(.Finds, p.tag, r.x + 3, r.y + 3 - (on && p.hot ? 1 : 0), on ? rl.WHITE : {20, 14, 38, 255})
		if p.hot && on do said.says = FINDS[p.tag]
	case .Bazaar:
		if p.tag == 0 {
			can := s.crubels >= c.trader.price
			press_plate(r, p.hot, can)
			price_o(r.x + r.width / 2, r.y + 6, c.trader.price, can)
			return
		}
		press_plate(r, p.hot, true)
		goom.txt("Haggle", r.x + math.floor((r.width - goom.txt_w("Haggle")) / 2), r.y + 4, p.hot ? NIGHT : WHITE)
	case .Theatre ..= .Tower: uptown_look(said, p)
	}
}

draw_room :: proc(g: ^Game, i: int, r: rl.Rectangle, hot: bool) {
	s := &g.farm.space
	c := &s.city
	q := c.rooms[i]
	box(r.x, r.y, r.width, r.height, hot ? WHITE : NIGHT)
	if !q.open { // what kind it will be can be seen already
		pic(.Rooms, int(room_climate(i)), r.x + 1, r.y + 1, {70, 62, 100, 255})
		next := i == 0 || c.rooms[i - 1].open
		if next do price_o(r.x + r.width / 2, r.y + 10, ROOM_PRICES[i], s.crubels >= ROOM_PRICES[i])
		return
	}
	pic(.Rooms, int(room_climate(i)), r.x + 1, r.y + 1)
	if q.guest.kind > 0 {
		right := int(room_climate(i)) == q.guest.kind - 1
		floats: f32 = room_climate(i) == .Light ? math.sin(g.time * 1.3 + f32(i)) * 2 - 2 : 0
		alien(q.guest.kind, room_done(q) ? 2 : right ? blinks(g.time, i) : 1, r.x + 5, r.y + 7 + floats)
		if q.guest.vip do crown(r.x + 9, r.y + 3 + floats)
		if room_done(q) {
			b := math.abs(math.sin(g.time * 3 + f32(i))) * 2
			crubel(r.x + 18, r.y + 3 - b + 1)
		} else {
			u := 1 - q.left / (f32(q.guest.nights) * NIGHT_SECS)
			box(r.x + 2, r.y + r.height - 4, r.width - 4, 3, NIGHT)
			box(r.x + 3, r.y + r.height - 3, math.ceil((r.width - 6) * u), 1, right ? GREEN : RED)
		}
		return
	}
	who := c.queue[g.ct.pick]
	if hot && who.kind > 0 { // what this one would pay for this room
		right := int(room_climate(i)) == who.kind - 1
		alien(who.kind, right ? 2 : 1, r.x + 5, r.y + 7, rl.Fade(rl.WHITE, .6))
		digits_o(money(guest_pays(c, who, i)), r.x + r.width / 2, r.y + 4, right ? GREEN : RED)
	}
}

draw_order :: proc(g: ^Game, p: goom.Part) {
	s := &g.farm.space
	r := p.r
	if p.tag >= TAG_SKIP { // a small cross
		c := p.hot ? RED : STEEL_LIGHT
		for q in 0 ..< 5 {
			box(r.x + 2 + f32(q), r.y + 2 + f32(q), 1, 1, c)
			box(r.x + 6 - f32(q), r.y + 2 + f32(q), 1, 1, c)
		}
		return
	}
	o := s.city.orders[p.tag]
	full := order_ready(o)
	press_plate(r, p.hot && full, full)
	alien(o.kind, full ? 2 : blinks(g.time, p.tag), r.x + 3, r.y - 9)
	pic(.Space_Produce, o.crop, r.x + 5, r.y + 9)
	digits_o(fmt.tprintf("%d", o.got), r.x + 27, r.y + 10, full ? GREEN : CREAM)
	for q in 0 ..< 5 do box(r.x + 36 - f32(q) * .7, r.y + 10 + f32(q), 1, 1, CREAM) // of
	digits_o(fmt.tprintf("%d", o.n), r.x + 45, r.y + 10, CREAM)
	box(r.x + 22, r.y + 18, 33, 4, NIGHT)
	box(r.x + 23, r.y + 19, math.ceil(31 * f32(o.got) / f32(o.n)), 2, GREEN)
	price_o(r.x + r.width / 2, r.y + 28, order_pays(s, o), true)
}
