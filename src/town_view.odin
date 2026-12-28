// Drawing the town, the car on both ends of the road, and the town's panels.
package cornerfield

import "core:math"
import goom "../../goomengine/goom"
import rl "vendor:raylib"

firm_pic :: proc(k: Firm) -> Pic {return Pic(int(Pic.Bakery) + int(k))}

draw_car :: proc(g: ^Game, sun: rl.Color, dark: f32) {
	f := &g.farm
	p := g.at == .Farm ? CAR_FARM : CAR_TOWN
	x := car_x(g)
	r := car_rect(g.at)
	goom.place("car", r)
	over := goom.point_in(g.input.mouse, r) && g.trip <= 0 && !g.placing
	hop: f32
	if g.at == .Farm && g.trip <= 0 && g.beckon > 0 { // over here: three hops, each lower
		hop = math.round(math.abs(math.sin(g.beckon * math.PI * 3)) * (2 + g.beckon * 5))
		glow({p.x + CAR_W / 2, p.y + CAR_H / 2}, 24, GOLD, min(g.beckon * 2, 1))
	}
	if !f.car {
		pic(.Car, 0, p.x, p.y - hop, over ? rl.WHITE : sun)
		if over {
			digits_o(money(CAR_COST), p.x + 23, p.y + 5, f.coins >= CAR_COST ? GOLD : RED)
			coin(p.x + 19 - digits_w(money(CAR_COST)) / 2 - 5, p.y + 5)
		}
		return
	}
	look := standing(f) >= 5 ? 2 : standing(f) <= 1 ? 3 : 1
	rolls := g.trip > 0 && (g.trip < LEFT || g.trip > RISEN)
	y := p.y - (over ? 1 : 0) - hop
	if rolls && int(g.time * 14) % 3 == 0 do y -= 1
	left := car_left(g)
	box(x + 3, p.y + 20, 32, 2, rl.Fade(INK, .35))
	goom.pic(Pic.Car, {math.round(x), y}, look * 2 + (rolls ? int(g.time * 12) % 2 : 0), over ? rl.WHITE : sun, left)
	if dark > .3 && g.trip > 0 { // its lamps
		at := rl.Vector2{left ? x - 3 : x + CAR_W + 2, y + 12}
		glow(at, 11, GOLD, dark)
	}
	if rolls do for k in 0 ..< 5 { // what it leaves behind
		v := math.mod(g.time * 2.2 + f32(k) * .2, 1)
		way: f32 = left ? 1 : -1
		s: f32 = v > .5 ? 2 : 3
		box(x + (left ? CAR_W : 0) + way * v * 14, y + 16 - v * 6, s, s, rl.Fade(look == 3 ? WOOD_DARK : CREAM, (1 - v) * .7))
	}
	if g.at == .Farm && g.trip <= 0 { // a till in town is full
		full := false
		for k in Firm do full ||= till_full(f, k)
		if full do coin(p.x + 16, p.y - 7 - math.abs(math.sin(g.time * 2.4)) * 3)
	}
}

smoke :: proc(t, x, y, lean: f32, c: rl.Color, many: int) {
	for k in 0 ..< many {
		v := math.mod(t * .28 + f32(k) / f32(many), 1)
		r := 1 + v * 4
		at := rl.Vector2{math.round(x + (lean * 5 + 3) * v * 2 + math.sin(t + f32(k) * 2) * v * 2), math.round(y - v * 22)}
		if at.y > 2 do rl.DrawCircleV(at, r, rl.Fade(c, (1 - v) * .55))
	}
}

draw_town :: proc(g: ^Game, sun: rl.Color, dark: f32) {
	f := &g.farm
	t := g.time
	st := standing(f)
	white := rl.Fade(sun, g.air.lies)
	m := g.input.mouse
	pic(.Town, 0, 0, 0, sun)
	pic(.Snow_Town, 0, 0, 0, white)

	for k in Firm {
		s := f.firms[int(k)]
		r := firm_rect(k)
		goom.place(goom.lower_name(k), r)
		works := s.owned && s.shut <= 0
		x, y := r.x - 1, f32(STREET - 74)
		ups := 0
		for l in s.up do ups += l
		look := !s.owned ? 0 : ups >= 5 ? 2 : 1
		// smoke first: it comes out from behind the rim
		grey := goom.mix(sun, st <= 1 ? INK : rl.Color{168, 181, 178, 255}, .6)
		if works do #partial switch k {
		case .Bakery:  smoke(t, x + 35, y + (look == 2 ? 13 : 21), g.air.lean, goom.mix(sun, WHITE, .5), 4)
		case .Cannery: smoke(t + 1, x + 7, y + (look == 2 ? 10 : 15), g.air.lean, grey, 5)
		case .Steelworks:
			smoke(t + 2, x + 7, y + 7, g.air.lean, grey, 7)
			smoke(t + 3.3, x + 17, y + 13, g.air.lean, grey, 6)
		}
		over := goom.point_in(m, r) && g.trip <= 0 || g.open && g.board == .Firm && g.visit == k
		up: f32 = over ? 1 : 0
		pic(firm_pic(k), look, x, y - up, over ? rl.WHITE : sun)
		pic(firm_pic(k), 5 + look, x, y - up, white)
		if works && dark > .1 do pic(firm_pic(k), 2 + look, x, y - up, rl.Fade(rl.WHITE, dark))
		if works && k == .Steelworks do glow({x + 14, y + 66}, 11 + math.sin(t * 7) * 1.5, AMBER, .5 + dark * .5)
	}

	if st >= 5 do draw_bunting(g, sun)
	if dark > .3 do for x in ([4]f32{51, 97, 143, 189}) do glow({x, 116}, 13, AMBER, dark * .7)
	draw_folk(g, sun, dark)
	draw_car(g, sun, dark)

	for k in Firm { // over everything that stands there
		s := f.firms[int(k)]
		if !s.owned do continue
		r := firm_rect(k)
		cx := math.round(r.x + r.width / 2)
		if s.up[0] + s.up[1] + s.up[2] >= 5 do r.y -= k == .Bank ? 14 : k == .Steelworks ? 4 : 11 // it has grown
		b := math.abs(math.sin(t * 2.4 + f32(int(k)))) * 3
		if g.robbed[int(k)] > 0 { // somebody has been in
			box(cx - 2, r.y - 10, 5, 10, INK)
			box(cx - 1, r.y - 9, 3, 5, RED)
			box(cx - 1, r.y - 3, 3, 2, RED)
		} else if till_full(f, k) do coin(cx - 2, r.y - 7 - b)
	}

	if st <= 1 do for k in 0 ..< 7 { // what comes out of the chimneys stays
		s := f32(k)
		x := math.mod(s * 61 + t * (2 + f32(k % 3)), W + 120) - 60
		y := 72 + math.mod(s * 17, 34)
		for r in 0 ..< 3 do rl.DrawEllipse(i32(x), i32(y), 52 - f32(r) * 13, 8 - f32(r) * 2, rl.Fade(goom.mix(sun, {87, 60, 70, 255}, .75), st == 0 ? .15 : .09))
	}
}

draw_bunting :: proc(g: ^Game, sun: rl.Color) {
	FLAGS := [4]rl.Color{RED, GOLD, WATER, {223, 132, 165, 255}}
	for part in 0 ..< 2 do for k in 0 ..< 28 {
		u := f32(k) / 27
		x := 8 + (f32(part) + u) * 112
		y := math.round(84 + math.sin(u * math.PI) * 9 + math.sin(g.time * 1.7 + u * 5) * g.air.blow * .6)
		box(x, y, 4, 1, WOOD_DARK)
		if k % 2 == 1 {
			c := goom.mix(FLAGS[(k / 2) % 4], sun, .15)
			box(x, y + 1, 3, 2, c)
			box(x + 1, y + 3, 1, 1, c)
		}
	}
}

// People on their way along the street: fewer at night, in the rain, and where nobody likes to be seen by you.
draw_folk :: proc(g: ^Game, sun: rl.Color, dark: f32) {
	t := g.time
	MANY := [7]int{1, 2, 3, 4, 5, 6, 8}
	n := MANY[standing(&g.farm)]
	if dark > .5 || raining(g) > .3 do n = (n + 1) / 2
	for k in 0 ..< n {
		s := f32(k)
		way: f32 = k % 2 == 0 ? 1 : -1
		x := math.mod(s * 53.7 + way * t * (7 + s * 1.1) + 1e4 * (W + 20), W + 20) - 15
		goom.pic(Pic.Folk, {math.round(x), 112 + f32(k % 3)}, (k % 3) * 2 + int(t * 4 + s) % 2, sun, way < 0)
	}
	for s, k in g.farm.firms do if s.owned && s.shut > 0 { // on strike before the door
		r := firm_rect(Firm(k))
		for j in 0 ..< 3 do goom.pic(Pic.Folk, {math.round(r.x + 3 + f32(j) * 13 + math.sin(t * .9 + f32(j)) * 2), 112 + f32(j % 2) * 2}, 6 + int(t * 3 + f32(j)) % 2, sun, j == 1)
	}
}

// ---------------------------------------------------------------- how people think of you

// The scale from one end to the other, with a mark where each change begins.
draw_scale :: proc(cx, y, m: f32, sofar: int) {
	at :: proc(cx, m: f32) -> f32 {return math.round(cx + m * .66)}
	box(at(cx, -100) - 2, y - 1, 137, 6, INK)
	box(at(cx, -100) - 1, y, 135, 4, WOOD_DARK)
	if m > 0 do box(cx, y, at(cx, m) - cx, 4, GREEN)
	else do box(at(cx, m), y, cx - at(cx, m), 4, RED)
	for edge, k in TIERS do for way in ([2]int{-1, 1}) {
		x := at(cx, f32(edge * way))
		on := way * sofar > k
		box(x - 1, y - 2, 3, 8, INK)
		box(x, y - 1, 1, 6, on ? WHITE : WOOD_LIGHT)
	}
	x := at(cx, m)
	box(x - 2, y - 3, 5, 10, INK)
	box(x - 1, y - 2, 3, 8, CREAM)
}

// A small face at each end: horns, and a halo.
draw_ends :: proc(l, r, y: f32) {
	box(l, y + 2, 7, 6, INK)
	box(l, y, 2, 3, INK)
	box(l + 5, y, 2, 3, INK)
	box(l + 1, y + 3, 5, 4, RED)
	box(l + 1, y + 1, 1, 2, RED)
	box(l + 5, y + 1, 1, 2, RED)
	box(l + 2, y + 4, 1, 1, INK)
	box(l + 4, y + 4, 1, 1, INK)
	box(r, y + 2, 7, 6, INK)
	box(r + 1, y, 5, 1, GOLD)
	box(r + 1, y + 3, 5, 4, CREAM)
	box(r + 2, y + 4, 1, 1, INK)
	box(r + 4, y + 4, 1, 1, INK)
}

draw_ledger :: proc(g: ^Game) {
	f := &g.farm
	goom.place("ledger", LEDGER)
	board(LEDGER.x, LEDGER.y, LEDGER.width, LEDGER.height)
	draw_scale(moral_x(0), LEDGER.y + 8, g.needle, standing(f) - 3)
	draw_ends(LEDGER.x + 6, LEDGER.x + LEDGER.width - 13, LEDGER.y + 6)
	m := g.input.mouse
	if !goom.point_in(m, LEDGER) || g.trip > 0 do return
	// the stretch of the scale under the mouse
	draw_standing(tier(int(clamp((m.x - moral_x(0)) / .66, -100, 100))) + 3, 43, 113)
}

draw_standing :: proc(st: int, x, y: f32) {
	s := STANDINGS[st]
	board(x, y, 194, s.cost == "" ? 26 : 37)
	draw_standing_lines(s, st, x + 7, y + 4)
}
draw_standing_lines :: proc(s: Standing, st: int, x, y: f32) {
	goom.txt(s.name, x, y, st < 3 ? RED : st > 3 ? GREEN : GOLD)
	goom.txt(s.perk, x, y + 11, CREAM)
	goom.txt(s.cost, x, y + 21, {215, 181, 148, 255})
}

// ---------------------------------------------------------------- the panels

draw_firm :: proc(g: ^Game) {
	f := &g.farm
	k := g.visit
	s := f.firms[int(k)]
	goom.txt(FIRMS[k].name, PANEL.x + 8, PANEL.y + 5, GOLD)
	// what it earns in a minute, and the till
	pays := money(int(math.round(firm_pays(f, k) * 60)))
	x := PANEL.x + PANEL.width - 9 - digits_w(pays) - 16
	coin(x - 7, PANEL.y + 7)
	digits(pays, x, PANEL.y + 7, s.shut > 0 ? RED : GREEN)
	clock(x + digits_w(pays) + 4, PANEL.y + 5)
	if s.owned {
		full := clamp(s.till / firm_holds(f, k), 0, 1)
		bx := PANEL.x + 78
		box(bx, PANEL.y + 7, 52, 5, INK)
		box(bx + 1, PANEL.y + 8, 50, 3, WOOD_DARK)
		box(bx + 1, PANEL.y + 8, math.ceil(50 * full), 3, full >= .99 ? GOLD : AMBER)
	} else do for up, j in FIRMS[k].ups do goom.txt(up.name, PANEL.x + 9, PANEL.y + 20 + f32(j) * 13, WOOD_LIGHT) // what could be made of it
	says := ""
	said := Firm_Said{g, &says}
	u := goom.ui_draw(&g.menu, firm_look, &said)
	firm_panel(&u, g)
	goom.ui_end(&u)
	if says != "" do goom.txt(says, PANEL.x + 8, PANEL.y + 60, CREAM)
	else if s.shut > 0 do goom.txt("On strike", PANEL.x + 8, PANEL.y + 60, RED)
}

// A minute, for "in a minute".
clock :: proc(x, y: f32) {
	box(x + 1, y, 7, 9, INK)
	box(x, y + 1, 9, 7, INK)
	box(x + 2, y + 1, 5, 7, CREAM)
	box(x + 1, y + 2, 7, 5, CREAM)
	box(x + 4, y + 2, 1, 3, INK)
	box(x + 5, y + 4, 2, 1, INK)
}

Firm_Said :: struct {
	g:    ^Game,
	says: ^string,
}

firm_look :: proc(p: goom.Part, data: rawptr) {
	said := (^Firm_Said)(data)
	f := &said.g.farm
	k := said.g.visit
	if !f.firms[int(k)].owned {
		cost := firm_price(f, k)
		can := f.coins >= cost
		draw_button(p.r, p.hot, can)
		s := money(cost)
		x := p.r.x + math.floor((p.r.width - digits_w(s) - 7) / 2)
		coin(x, p.r.y + 7)
		digits(s, x + 8, p.r.y + 7, INK)
		return
	}
	cost, more := up_price(f, k, p.tag)
	can := more && f.coins >= cost
	if p.hot {
		box(p.r.x, p.r.y, p.r.width, p.r.height, WOOD_DARK)
		said.says^ = FIRMS[k].ups[p.tag].says
	}
	goom.txt(p.label, p.r.x + 3, p.r.y + 2, p.hot ? WHITE : CREAM)
	for j in 0 ..< STEPS do box(p.r.x + 120 + f32(j) * 5, p.r.y + 5, 4, 4, j < f.firms[int(k)].up[p.tag] ? GREEN : INK)
	if !more do return
	s := money(cost)
	x := p.r.x + p.r.width - 4 - digits_w(s)
	coin(x - 7, p.r.y + 4)
	digits(s, x, p.r.y + 4, can ? GOLD : RED)
}

draw_button :: proc(r: rl.Rectangle, over, can: bool) {
	box(r.x, r.y, r.width, r.height, INK)
	box(r.x + 1, r.y + 1, r.width - 2, r.height - 2, over && can ? CREAM : can ? WOOD_LIGHT : WOOD_DARK)
	if can do box(r.x + 1, r.y + r.height - 3, r.width - 2, 2, over ? rl.Color{215, 181, 148, 255} : WOOD)
}

draw_choice :: proc(g: ^Game) {
	if g.farm.choice == 0 do return
	c := CHOICES[g.farm.choice - 1]
	for s, i in c.says do goom.txt(s, PANEL.x + 8, PANEL.y + 9 + f32(i) * 12, CREAM)
	u := goom.ui_draw(&g.menu, choice_look, g)
	choice_panel(&u, g)
	goom.ui_end(&u)
}

choice_look :: proc(p: goom.Part, data: rawptr) {
	g := (^Game)(data)
	c := CHOICES[g.farm.choice - 1]
	draw_button(p.r, p.hot, true)
	goom.txt(p.label, p.r.x + math.floor((p.r.width - goom.txt_w(p.label)) / 2), p.r.y + 4, INK)
	good := p.tag == 0
	n := side_coins(&g.farm, good ? c.good : c.bad)
	if good do n = min(n, wealth(&g.farm))
	draw_sum(p.r.x + p.r.width / 2, p.r.y + 17, n, !good, good ? RED : GREEN)
}

// "+ o 120", centred.
draw_sum :: proc(cx, y: f32, n: int, plus: bool, c: rl.Color) {
	s := money(n)
	x := math.floor(cx - (digits_w(s) + 13) / 2)
	box(x - 1, y + 1, 5, 3, INK)
	if plus do box(x, y, 3, 5, INK)
	box(x, y + 2, 3, 1, c)
	if plus do box(x + 1, y + 1, 1, 3, c)
	box(x + 4, y - 1, 7, 7, INK)
	coin(x + 5, y)
	digits_o(s, x + 13 + digits_w(s) / 2, y, c)
}

draw_told :: proc(g: ^Game) {
	st := standing(&g.farm)
	cx := PANEL.x + math.floor(PANEL.width / 2)
	draw_scale(cx, PANEL.y + 12, g.needle, st - 3)
	draw_ends(PANEL.x + 9, PANEL.x + PANEL.width - 17, PANEL.y + 9)
	if g.told.changed do draw_standing_lines(STANDINGS[st], st, PANEL.x + 8, PANEL.y + 28)
	else do draw_sum(cx, PANEL.y + 40, g.told.coins, !g.told.good, g.told.good ? RED : GREEN)
}
