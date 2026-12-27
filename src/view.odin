// Drawing only: reads the Game, never changes it. The canvas is see-through, so never change the blend mode here.
package cornerfield

import "core:fmt"
import "core:math"
import goom "../../goomengine/goom"
import rl "vendor:raylib"

// From Tessera's apollo palette, like all the pictures.
INK :: rl.Color{36, 21, 39, 255}
WOOD_DARK :: rl.Color{77, 43, 50, 255}
WOOD :: rl.Color{122, 72, 65, 255}
WOOD_LIGHT :: rl.Color{173, 119, 87, 255}
CREAM :: rl.Color{231, 213, 179, 255}
GOLD :: rl.Color{232, 193, 112, 255}
AMBER :: rl.Color{222, 158, 65, 255}
GREEN :: rl.Color{168, 202, 88, 255}
RED :: rl.Color{207, 87, 60, 255}
WATER :: rl.Color{115, 190, 211, 255}
FOAM :: rl.Color{164, 221, 219, 255}
WHITE :: rl.Color{235, 237, 233, 255}

// ---------------------------------------------------------------- light

dark_now :: proc(g: ^Game) -> f32 {
	rise, set := sun_hours(g.farm.place)
	return night(g.hour, rise, set)
}

// What the hour and the weather do to every colour outdoors.
light :: proc(g: ^Game) -> rl.Color {
	if g.flash > .55 do return rl.WHITE
	rise, set := sun_hours(g.farm.place)
	low: f32 // the sun is low: gold
	for h in ([3]f32{g.hour - 24, g.hour, g.hour + 24}) do low = max(low, max(0, 1 - abs(h - set + .4) / 1.4) * .8, max(0, 1 - abs(h - rise - .3) / 1.1) * .6)
	a := g.air
	dull := clamp(a.cloud - .35, 0, 1) * .75 + raining(g) * .4
	c := goom.mix(rl.WHITE, {176, 190, 212, 255}, min(dull, 1))
	c = goom.mix(c, {255, 205, 160, 255}, low * .8 * (1 - min(dull, 1) * .8))
	return goom.mix(c, {112, 124, 190, 255}, night(g.hour, rise, set))
}

glow :: proc(at: rl.Vector2, r: f32, c: rl.Color, strength: f32) {
	for k in 1 ..= 5 do rl.DrawCircleV(at, r * f32(k) / 5, rl.Fade(c, strength * .13))
}

// ---------------------------------------------------------------- pieces

pic :: proc(p: Pic, f: int, x, y: f32, tint := rl.WHITE) {goom.pic(p, {math.round(x), math.round(y)}, f, tint)}

// A picture that leans with the wind, row by row, the more the higher up. `foot` is the row that stays put.
leaning :: proc(p: Pic, f: int, x, y, foot, lean: f32, tint: rl.Color) {
	a := goom.pic_of(p)
	if !goom.pic_there(p) {
		pic(p, f, x, y, tint)
		return
	}
	src := goom.anim_part(a, f)
	x, y := math.round(x), math.round(y)
	for r in 0 ..< a.h {
		up := max(foot - f32(r), 0) / foot
		d := math.round(lean * math.pow(up, 1.4))
		rl.DrawTextureRec(a.tex, {src.x, src.y + f32(r), src.width, 1}, {x + d, y + f32(r)}, tint)
	}
}

// How hard it blows at that place now: gusts run over the farm from the left.
wind :: proc(t, x, y: f32) -> f32 {
	gust := math.sin(t * .55 - x * .014) * .5 + .5
	return math.sin(t * 1.9 - x * .045 + y * .03) * (.6 + 1.5 * gust * gust)
}

// Small numbers, 3x5.
DIGITS := [13][5]u8 {
	{7, 5, 5, 5, 7}, {2, 6, 2, 2, 7}, {7, 1, 7, 4, 7}, {7, 1, 3, 1, 7}, {5, 5, 7, 1, 1}, {7, 4, 7, 1, 7}, {7, 4, 7, 5, 7}, {7, 1, 1, 2, 2},
	{7, 5, 7, 5, 7}, {7, 5, 7, 1, 7}, {0, 0, 0, 0, 2}, {5, 5, 6, 5, 5}, {0, 7, 7, 5, 5},
}

digits_w :: proc(s: string) -> (w: f32) {
	for ch in s do w += ch == '.' ? 2 : 4
	return w - 1
}

digits :: proc(s: string, x, y: f32, c: rl.Color) {
	x := i32(math.round(x))
	y := i32(math.round(y))
	for ch in s {
		i := ch == '.' ? 10 : ch == 'k' ? 11 : ch == 'm' ? 12 : int(ch - '0')
		for row, r in DIGITS[i] do for b in 0 ..< 3 do if row & (4 >> uint(b)) != 0 do rl.DrawRectangle(x + i32(b) - (i == 10 ? 1 : 0), y + i32(r), 1, 1, c)
		x += i == 10 ? 2 : 4
	}
}

// Digits with a dark line round them, for on top of the farm. Centred.
digits_o :: proc(s: string, cx, y: f32, c: rl.Color) {
	x := math.floor(cx - digits_w(s) / 2)
	for dy in -1 ..= 1 do for dx in -1 ..= 1 do digits(s, x + f32(dx), y + f32(dy), INK)
	digits(s, x, y, c)
}

// 950, 2.5k, 18k, 1.2m
money :: proc(n: int) -> string {
	if n < 1000 do return fmt.tprintf("%d", n)
	unit, size := "k", 1000
	if n >= 1000000 do unit, size = "m", 1000000
	whole, tenth := n / size, n % size * 10 / size
	if whole >= 100 || tenth == 0 do return fmt.tprintf("%d%s", whole, unit)
	return fmt.tprintf("%d.%d%s", whole, tenth, unit)
}

box :: proc(x, y, w, h: f32, c: rl.Color) {
	rl.DrawRectangle(i32(math.round(x)), i32(math.round(y)), i32(w), i32(h), c)
}

board :: proc(x, y, w, h: f32) {
	box(x + 1, y, w - 2, h, INK)
	box(x, y + 1, w, h - 2, INK)
	box(x + 1, y + 1, w - 2, h - 2, WOOD)
	box(x + 1, y + 1, w - 2, 1, WOOD_LIGHT)
	for k := y + 9; k < y + h - 3; k += 9 do box(x + 1, k, w - 2, 1, WOOD_DARK)
	for px in ([2]f32{x + 2, x + w - 4}) do for py in ([2]f32{y + 3, y + h - 5}) do box(px, py, 2, 2, GOLD)
}

coin :: proc(x, y: f32) {
	box(x + 1, y, 3, 5, AMBER)
	box(x, y + 1, 5, 3, AMBER)
	box(x + 1, y + 1, 2, 2, GOLD)
	box(x + 3, y + 3, 1, 1, RED)
}

// ---------------------------------------------------------------- the whole picture

draw :: proc(g: ^Game, _: ^Art) {
	f := &g.farm
	t := g.time
	sun := light(g)
	dark := dark_now(g)
	m := g.input.mouse
	free := (!g.open || g.board == .Choice) && !g.placing && !on_the_way(g) // the farm answers the mouse

	if in_space(g) do draw_space_sky(g)
	else do draw_sky(g, sun, dark)
	goom.pose_begin({}, {0, sunk(g) * (H + 10)}, {1, 1}, 0) // one place goes down, the other comes up
	switch g.at {
	case .Farm:    draw_farm(g, sun, dark)
	case .Town:    draw_town(g, sun, dark)
	case .Pasture: draw_pasture(g, sun, dark)
	case .Space:   draw_space(g)
	case .City, .Uptown: draw_city(g)
	case .Casino:  draw_casino(g)
	}
	draw_face(g)
	goom.pose_end()

	if !in_space(g) do draw_rain(g, sun)
	draw_water(g)
	for y in g.flyers do if y.pay > 0 && y.t > 0 {
		u := y.t * y.t * (3 - 2 * y.t)
		to := rl.Vector2{SIGN.x + 12, SIGN.y + 8}
		p := y.from + (to - y.from) * u - {0, math.sin(u * math.PI) * 34}
		if y.crop >= SPACE_FLYER do pic(.Space_Produce, y.crop - SPACE_FLYER, p.x - 7, p.y - 7)
		else if y.crop == CRUBEL_FLYER do crubel(p.x - 3, p.y - 3)
		else if y.crop < -1 do pic(.Goods, -2 - y.crop, p.x - 6, p.y - 6)
		else if y.crop < 0 do coin(p.x - 2, p.y - 2)
		else do pic(.Produce, y.crop, p.x - 7, p.y - 7)
	}
	draw_fx(g)
	if free && g.at == .Farm do draw_hover(g)
	if free && g.at == .Pasture do draw_pasture_hover(g)
	if free && g.at == .Space do draw_space_hover(g)
	if free && in_city(g) do draw_city_hover(g)
	if g.shop > 0 do draw_shop(g)
	if g.placing do pic(.Sprinkler, int(t * 10) % 4, m.x - 5, m.y - 11)
}

draw_farm :: proc(g: ^Game, sun: rl.Color, dark: f32) {
	f := &g.farm
	t := g.time
	m := g.input.mouse
	white := rl.Fade(sun, g.air.lies)
	draw_farm_rocket(g, sun)
	draw_shed(g, sun, white)
	pic(.Island, int(t * 6) % 8, 0, 0, sun)
	pic(.Snow_Island, int(t * 6) % 8, 0, 0, white)
	if level(f, .Pump) > 0 {
		pic(.Mill, int(g.mill * 48) % 12, 182, 22, sun)
		pic(.Snow_Mill, int(g.mill * 48) % 12, 182, 22, white)
		if dark > .3 do glow({210, 67}, 9, AMBER, dark)
	}
	pic(.Tree, int(t * 6) % 16, 0, 18, sun)
	pic(.Snow_Tree, int(t * 6) % 16, 0, 18, white)

	for i in 0 ..< PLOTS do draw_bed(g, i, sun)
	stood := level(f, .Farmer) == 0
	for row in 0 ..< ROWS {
		if !stood && g.hand.at.y < plot_rect(row * COLS).y + 14 { // behind this row
			draw_farmer(g, sun)
			stood = true
		}
		for c in 0 ..< COLS do draw_crop(g, row * COLS + c, sun, dark)
		if row < ROWS - 1 do for c in 0 ..< COLS - 1 do draw_spot(g, row * (COLS - 1) + c, sun)
	}

	if !stood do draw_farmer(g, sun)

	// the hen
	h := g.hen
	up := math.sin(h.hop * math.PI) * 9
	box(h.x - 4, HEN_Y - 1, 9, 2, rl.Fade(INK, .35))
	goom.pic_play(Pic.Hen, h.p, {math.round(h.x) - 8, math.round(HEN_Y - 15 - up)}, sun, h.left)

	// the stall
	lit := goom.point_in(m, STALL) && !g.placing || g.open && g.board == .Stall
	pic(.Stall, 0, 188, 96 - (lit ? 1 : 0), lit ? rl.WHITE : sun)
	pic(.Snow_Stall, 0, 188, 96 - (lit ? 1 : 0), white)
	if dark > .3 {
		glow({213, 118}, 26, AMBER, dark * .8)
		box(212, 111, 3, 4, GOLD)
		box(213, 112, 1, 2, WHITE)
	}
	goom.place("stall", STALL)
	if can_afford_more(f) && !(g.open && g.board == .Stall) { // something at the market can be had
		b := math.abs(math.sin(t * 2.4)) * 3
		coin(211, 90 - b)
	}

	draw_farm_rocket_marks(g, sun)
	draw_life(g, sun, dark)
	draw_car(g, sun, dark)
}

can_afford_more :: proc(f: ^Farm) -> bool {
	for u in Upgrade do if cost, more := price(f, u); more && cost <= f.coins do return true
	return false
}

// Smaller than the engine's own: here a crumb is a pixel or two.
draw_fx :: proc(g: ^Game) {
	for p in g.fx.particles do if p.t > 0 {
		s: f32 = p.t > .5 ? 2 : 1
		c := p.color
		if s == 2 do box(p.pos.x, p.pos.y + 1, 2, 1, goom.mix(c, INK, .45))
		box(p.pos.x, p.pos.y, s, 1, c)
	}
	for &w in g.fx.floaters do if w.t > 0 {
		s := string(w.text[1:w.n]) // the plus is drawn by hand
		x := w.pos.x - digits_w(s) / 2 - 3
		box(x - 1, w.pos.y + 1, 5, 3, INK)
		box(x, w.pos.y, 3, 5, INK)
		digits_o(s, w.pos.x + 2, w.pos.y, w.color)
		box(x, w.pos.y + 2, 3, 1, w.color)
		box(x + 1, w.pos.y + 1, 1, 3, w.color)
	}
}

draw_bed :: proc(g: ^Game, i: int, sun: rl.Color) {
	f := &g.farm
	p := f.plots[i]
	r := plot_rect(i)
	goom.place(fmt.tprintf("bed%d", i), r)
	if !p.open do return
	l := level(f, .Tilth)
	pic(.Bed, l * 2, r.x, r.y, sun)
	// soaks in and dries out in steps, not smoothly: it is pixels
	if w := math.ceil(g.damp[i] * 4) / 4; w > 0 do pic(.Bed, l * 2 + 1, r.x, r.y, rl.Fade(sun, min(w * 1.1, 1)))
	if c := level(f, .Compost); c > 0 do pic(.Compost, c - 1, r.x, r.y, sun)
	if c := level(f, .Mulch); c > 0 do pic(.Mulch, c - 1, r.x, r.y, sun)
}

draw_crop :: proc(g: ^Game, i: int, sun: rl.Color, dark: f32) {
	f := &g.farm
	p := f.plots[i]
	r := plot_rect(i)
	mid := plot_middle(i)
	t := g.time
	blow := wind(t, r.x, r.y) * g.air.blow + g.air.lean + math.sin(t * 17) * g.rustle[i] * 2.4
	if !p.open {
		leaning(.Wild, (i * 7 + i / COLS) % 3, r.x, r.y - 9, 24, blow, sun)
		return
	}
	if p.crop < 0 do return
	age := ripe(p) ? 4 : min(int(p.grow * 4), 3)
	squash := math.sin(g.pop[i] * math.PI) * .22
	foot := rl.Vector2{mid.x, r.y + 14}
	posed := squash > .01
	if posed do goom.pose_begin(foot, {}, {1 + squash, 1 - squash}, 0)
	if p.crop == 7 && age == 4 do glow({mid.x, r.y - 7}, 15, WATER, .35 + dark * .8)
	leaning(crop_pic(p.crop), age, r.x, r.y - 17, 31, blow * (age == 0 ? .4 : 1), p.crop == 7 && age >= 3 ? goom.mix(sun, rl.WHITE, .7) : sun)
	if posed do goom.pose_end()
	if age == 4 { // a glint that wanders over what is ripe
		u := math.mod(t * .6 + f32(i) * .37, 1)
		if u < .3 {
			k := int(t * .6 + f32(i) * .37)
			at := rl.Vector2{r.x + 5 + f32((k * 7 + i * 3) % 14), r.y - 6 + f32((k * 5 + i) % 14)}
			n := u < .1 || u > .2 ? f32(0) : 1
			box(at.x - n, at.y, 1 + n * 2, 1, WHITE)
			box(at.x, at.y - n, 1, 1 + n * 2, WHITE)
		}
	}
	if thirsty(p) {
		y := r.y - (age < 2 ? 1 : 10) + math.round(math.sin(t * 3 + f32(i)) * 1.3)
		drop(mid.x, y)
	}
}

drop :: proc(x, y: f32) {
	box(x - 1, y - 1, 3, 7, INK)
	box(x - 3, y + 2, 7, 4, INK)
	box(x - 2, y + 1, 5, 6, INK)
	box(x, y, 1, 2, FOAM)
	box(x - 1, y + 2, 3, 4, WATER)
	box(x - 2, y + 3, 5, 2, WATER)
	box(x - 1, y + 3, 1, 1, WHITE)
}

draw_farmer :: proc(g: ^Game, sun: rl.Color) {
	h := g.hand
	t := g.time
	x, y := math.round(h.at.x), math.round(h.at.y)
	box(x - 5, y - 1, 11, 2, rl.Fade(INK, .35))
	goom.pic_play(Pic.Farmer, g.hand_p, {x - 11, y - 24}, sun, h.left)
	goom.place("farmer", farmer_rect(&h))
	way: f32 = h.left ? -1 : 1
	if h.busy > 0 && h.chore == .Water do for k in 0 ..< 7 {
		v := math.mod(t * 2.6 + f32(k) * .37, 1)
		box(x + way * (12 + f32(k % 3) + v * 2), y - 8 + v * 9, 1, 2, k % 3 == 0 ? WHITE : WATER)
	}
	if g.wage > 0 do coin(x - 2, y - 27 - (1 - g.wage) * 7) // the farmer's own
	if g.farm.resting && farmer_sits(&h) do for k in 0 ..< 2 {
		v := math.mod(t * .35 + f32(k) * .5, 1)
		zzz(x + 4 + v * 5 + math.round(math.sin(v * 7)), y - 19 - v * 11, rl.Fade(WHITE, min((1 - v) * 3, 1)))
	}
}

zzz :: proc(x, y: f32, c: rl.Color) {
	box(x, y, 3, 1, c)
	box(x + 1, y + 1, 1, 1, c)
	box(x, y + 2, 3, 1, c)
}

draw_spot :: proc(g: ^Game, i: int, sun: rl.Color) {
	f := &g.farm
	at := spot_at(i)
	t := g.time
	if f.spots[i] {
		on := spraying(f)
		pic(.Sprinkler, on ? int(t * 14) % 4 : 0, at.x - 5, at.y - 11, sun)
		if on do for k in 0 ..< 26 { // drops on their way out in circles
			u := math.mod(t * 1.5 + f32(k) * .381, 1)
			a := f32(k) * 2.4 + t * 3
			d := u * (13 + f32(k % 5) * 2.2)
			p := at + {math.cos(a) * d, math.sin(a) * d * .62 - 9 + u * 9 - math.sin(u * math.PI) * 9}
			box(p.x, p.y, 1, u > .6 ? 2 : 1, k % 3 == 0 ? WHITE : k % 3 == 1 ? FOAM : WATER)
		}
	} else if g.placing && spot_free(f, i) {
		goom.place(fmt.tprintf("spot%d", i), spot_rect(i))
		near := goom.point_in(g.input.mouse, spot_rect(i))
		if near do for p in spot_plots(i) do if f.plots[p].open {
			r := plot_rect(p)
			rl.DrawRectangleRec(r, rl.Fade(WATER, .4))
		}
		s := near ? f32(4) : 2 + math.round(math.sin(t * 5) * .5 + .5)
		box(at.x - s, at.y - 1, s * 2 + 1, 2, INK)
		box(at.x - 1, at.y - s, 2, s * 2 + 1, INK)
		box(at.x - s + 1, at.y - 1, s * 2 - 1, 1, FOAM)
		box(at.x - 1, at.y - s + 1, 1, s * 2 - 1, FOAM)
	}
}

// Butterflies by day, fireflies by night.
draw_life :: proc(g: ^Game, sun: rl.Color, dark: f32) {
	t := g.time
	mild := (!g.sky.known || g.sky.temp >= 8) && raining(g) < .05 && g.air.snow < .05
	if dark < .4 && mild do for k in 0 ..< 3 {
		s := f32(k) * 2.1
		x := 120 + math.sin(t * .21 + s) * 88 + math.sin(t * .9 + s * 3) * 9
		y := 88 + math.sin(t * .33 + s * 2) * 24 + math.sin(t * 2.3 + s) * 4
		goom.pic_play(Pic.Butterfly, {clip = "fly", time = t + s}, {math.round(x), math.round(y)}, k == 1 ? {164, 221, 255, 255} : k == 2 ? {255, 190, 225, 255} : sun)
	}
	if dark > .4 && mild do for k in 0 ..< 14 {
		s := f32(k) * 1.7
		b := math.sin(t * 1.1 + s * 2.3)
		if b < 0 do continue
		x := math.round(120 + math.sin(t * .13 + s) * 108)
		y := math.round(100 + math.sin(t * .19 + s * 1.9) * 38)
		glow({x + .5, y + .5}, 5, GREEN, b * dark)
		box(x, y, 1, 1, b > .5 ? WHITE : GREEN)
	}
}

// What hangs on the earth's face: the sign with the coins, and the seeds.
draw_face :: proc(g: ^Game) {
	if in_space(g) {
		draw_space_face(g)
		return
	}
	f := &g.farm
	shake := math.round(math.sin(g.shy * 28) * g.shy * 2)
	b := math.round(math.sin(g.clink * math.PI) * 2)
	x, y := SIGN.x + shake, SIGN.y - b
	board(x, y, SIGN.width, SIGN.height)
	coin(x + 6, y + 6)
	s := money(max(f.coins - g.due, 0))
	goom.txt(s, x + 14, y + 5, INK)
	goom.txt(s, x + 14, y + 4, g.shy > 0 ? RED : CREAM)
	if g.at == .Town {
		draw_ledger(g)
		return
	}
	if g.at == .Pasture {
		draw_pasture_rail(g)
		return
	}

	box(60, 152, 173, 3, INK) // a rail
	box(60, 152, 173, 1, WOOD_LIGHT)
	box(60, 153, 173, 1, WOOD)
	for c, i in CROPS {
		r := pouch_rect(i)
		goom.place(goom.lower_name(c.name), r)
		over := goom.point_in(g.input.mouse, r) && !g.placing
		held := f.seed == i
		x, y := r.x, r.y + (held ? 0 : over ? 1 : 2)
		have := f.seeds[i]
		body := held ? CREAM : have ? WOOD_LIGHT : WOOD
		box(x + 9, y, 2, 4, INK)
		box(x + 1, y + 3, 18, 18, INK)
		box(x, y + 6, 20, 14, INK)
		box(x + 2, y + 4, 16, 16, body)
		box(x + 1, y + 7, 18, 12, body)
		box(x + 1, y + 17, 18, 2, held ? rl.Color{215, 181, 148, 255} : have ? WOOD : WOOD_DARK)
		if held do box(x + 3, y + 4, 14, 1, WHITE)
		if have {
			pic(.Produce, i, x + 3, y + 4)
		} else {
			pic(.Produce, i, x + 3, y + 3, {30, 16, 34, 255})
			p := money(c.open)
			digits_o(p, x + 10, y + 15, f.coins >= c.open ? GOLD : CREAM)
		}
	}
}

// Behind the farm: the sun or the moon on their way, stars, clouds.
draw_sky :: proc(g: ^Game, sun: rl.Color, dark: f32) {
	t := g.time
	a := g.air
	clear := 1 - clamp(max(a.cloud * 1.25 - .25, a.fog, raining(g)), 0, 1)
	arc :: proc(u: f32) -> rl.Vector2 {return {math.round(38 + u * 158), math.round(92 - math.sin(u * math.PI) * 78)}}
	disc :: proc(at: rl.Vector2, r: int, c: rl.Color, shadow: f32 = 0) { // shadow: how much of the moon is dark, from the left if positive
		for y in -r ..= r {
			w := math.round(math.sqrt(f32(r * r - y * y) + f32(r) * .6))
			x0, x1 := -w, w + 1
			if shadow > 0 do x0 = math.round(-w + (2 * w + 1) * shadow)
			if shadow < 0 do x1 = math.round(w + 1 + (2 * w + 1) * shadow)
			if x1 > x0 do box(at.x + x0, at.y + f32(y), x1 - x0, 1, c)
		}
	}
	if dark > .3 do for k in 0 ..< 22 {
		s := f32(k)
		b := (math.sin(t * (.7 + f32(k % 5) * .23) + s * 2.4) * .3 + .7) * (dark - .3) / .7 * clear
		x, y := math.mod(s * 61.8 + 14, W - 16) + 8, math.mod(s * 23.7, 64) + 4
		box(x, y, 1, 1, rl.Fade(k % 4 == 0 ? FOAM : WHITE, b))
		if k % 7 == 0 { // the bright ones
			box(x - 1, y, 3, 1, rl.Fade(FOAM, b * .5))
			box(x, y - 1, 1, 3, rl.Fade(FOAM, b * .5))
		}
	}
	rise, set := sun_hours(g.farm.place)
	if u, up := way_over(g.hour, rise, set); up && clear > 0 {
		at := arc(u)
		low := abs(u - .5) * 2
		glow(at, 17, GOLD, .55 * clear)
		disc(at, 7, rl.Fade(goom.mix(GOLD, AMBER, low * low), clear))
		disc(at - {1, 1}, 4, rl.Fade(goom.mix({250, 233, 180, 255}, GOLD, low * low), clear))
	}
	if u, up := way_over(g.hour, moon_hours(g.moon)); up && dark > 0 {
		at := arc(u)
		full := 1 - abs(g.moon - .5) * 2
		seen := dark * (.25 + .75 * clear)
		glow(at, 14, FOAM, .4 * full * seen)
		disc(at, 6, rl.Fade({70, 82, 110, 255}, seen * .5))
		disc(at, 6, rl.Fade(WHITE, seen), g.moon < .5 ? 1 - full : full - 1) // it fills from the right
		if full > .6 {
			box(at.x - 1, at.y - 2, 2, 2, rl.Fade({168, 181, 178, 255}, seen))
			box(at.x + 1, at.y + 2, 2, 1, rl.Fade({168, 181, 178, 255}, seen))
		}
	}
	if g.flash > 0 { // a crooked line down to the hills
		x := g.bolt_x
		for y := f32(18); y < 84; y += 6 {
			to := x + (int(y / 6) % 2 == 0 ? 6 : -5) + math.round(math.sin(y * 7.3 + g.bolt_x) * 3)
			for k in 0 ..< 6 do box(x + (to - x) * f32(k) / 6, y + f32(k), y < 54 ? 2 : 1, 1, rl.Fade(WHITE, g.flash))
			x = to
		}
	}
	WIDE :: 72
	n := int(math.ceil(a.cloud * 4 - .3))
	way: f32 = a.lean < 0 ? -1 : 1
	c := goom.mix(sun, goom.mix(sun, {110, 122, 150, 255}, .6), clamp(raining(g) + a.snow * .3, 0, 1))
	for k in 0 ..< n {
		x := math.mod(f32(k) * 131 + way * t * (1 + a.blow * 1.6) + 1e5 * (W + WIDE), W + WIDE) - WIDE
		edge := clamp(min(x + WIDE, W - x) / 60, 0, 1) // comes out of nothing: the window ends here, the desktop does not
		some := clamp(a.cloud * 4 - .3 - f32(k), 0, 1)
		pic(.Cloud, 0, x, 3 + f32(k * 5 % 4) * 4 + math.sin(t * .4 + f32(k)) * 1.2, rl.Fade(c, .92 * edge * some))
	}
}

// What comes down, and fog.
draw_rain :: proc(g: ^Game, sun: rl.Color) {
	a := g.air
	slant: f32 = a.lean < 0 || !g.sky.known ? -10 : 10
	slant *= .4 + a.blow * .6
	for k in 0 ..< int(90 * raining(g)) {
		s := f32(k)
		v := math.mod(g.time * (1.5 + f32(k % 4) * .12) + s * .618, 1)
		px := math.mod(s * 37.7, W - 8) + 4 + v * slant
		ground := 88 + math.mod(s * 23.3, 56)
		py := v * ground
		if px < 2 || px > W - 2 do continue
		if v > .95 do box(px - 1, ground, 3, 1, FOAM)
		else do box(px, py, 1, 4, rl.Fade(k % 2 == 0 ? FOAM : WATER, .75))
	}
	for k in 0 ..< int(100 * a.snow) {
		s := f32(k)
		v := math.mod(g.time * (.13 + f32(k % 5) * .022) + s * .618, 1)
		px := math.mod(s * 37.7 + v * a.lean * 40 + math.sin(g.time * .9 + s) * 3 + W * 4, W - 6) + 3
		py := v * (90 + math.mod(s * 23.3, 56))
		big: f32 = k % 4 == 0 ? 2 : 1
		box(px, py, big, big, rl.Fade(goom.mix(sun, WHITE, .4), min((1 - v) * 8, 1)))
	}
	if a.fog > .02 do for k in 0 ..< 9 {
		s := f32(k)
		x := math.mod(s * 71 + g.time * (1.5 + f32(k % 3)), W + 140) - 70
		y := 84 + math.mod(s * 19, 58)
		for r in 0 ..< 3 do rl.DrawEllipse(i32(x), i32(y), 62 - f32(r) * 14, 9 - f32(r) * 2, rl.Fade(goom.mix(sun, {199, 207, 204, 255}, .5), .16 * a.fog))
	}
	if g.rain > 0 {
		x := -80 + (1 - g.rain / RAIN_SECS) * (W + 90)
		for k in 0 ..< 3 do pic(.Cloud, 0, x + f32(k) * 52 - 40, 2 + f32(k % 2) * 5 + math.sin(g.time + f32(k)) * 1.2, goom.mix(sun, {150, 165, 190, 255}, .5))
	}
}

draw_water :: proc(g: ^Game) {
	for p in g.pours do if p.t > 0 {
		u := 1 - p.t
		tilt := -math.sin(min(u * 1.6, 1) * math.PI * .5) * 28
		at := p.at + {4, -34 + (1 - goom.ease_back(min(u * 5, 1))) * 6}
		goom.pose_begin(at + {11, 9}, {}, {1, 1}, tilt)
		pic(.Can, 0, at.x, at.y, rl.Fade(rl.WHITE, min(p.t * 6, 1)))
		goom.pose_end()
		if u > .15 && u < .85 do for k in 0 ..< 14 {
			v := math.mod(u * 5 + f32(k) * .37, 1)
			box(at.x - 1 - f32(k % 5) * 1.5 - v * 3, at.y + 12 + v * 22, 1, 2, k % 3 == 0 ? WHITE : WATER)
		}
	}
}

// ---------------------------------------------------------------- what the mouse is over

draw_hover :: proc(g: ^Game) {
	f := &g.farm
	m := g.input.mouse
	for c, i in CROPS do if f.seeds[i] && goom.point_in(m, pouch_rect(i)) {
		// what it is, what it costs, what it brings
		r := pouch_rect(i)
		w := goom.txt_w(c.name) + digits_w(money(c.seed)) + digits_w(money(sells(f, i))) + 38
		x := math.floor(clamp(r.x + 10 - w / 2, 2, W - w - 2))
		board(x, 132, w, 16)
		goom.txt(c.name, x + 7, 136, CREAM)
		n := x + 11 + goom.txt_w(c.name)
		coin(n, 138)
		digits(money(c.seed), n + 7, 138, CREAM)
		n += 9 + digits_w(money(c.seed))
		for k in 0 ..< 3 do box(n + f32(k), 138 + f32(k), 1, 5 - f32(k) * 2, GREEN)
		digits(money(sells(f, i)), n + 6, 138, GREEN)
		return
	}
	if level(f, .Farmer) > 0 && goom.point_in(m, farmer_rect(&g.hand)) && !wants_hand(f, m) { // a rest, or back to work
		x, y := math.round(g.hand.at.x), math.round(g.hand.at.y) - 36
		box(x - 6, y - 1, 13, 11, INK)
		box(x - 1, y + 10, 3, 1, INK)
		box(x - 5, y, 11, 9, CREAM)
		if f.resting do drop(x, y + 1)
		else {
			zzz(x - 3, y + 4, INK)
			zzz(x + 1, y + 1, INK)
		}
		return
	}
	for p, i in f.plots {
		r := plot_rect(i)
		if !goom.point_in(m, r) do continue
		if !p.open {
			corners(r, CREAM)
			cost := land_price(f)
			digits_o(money(cost), r.x + 15, r.y + 6, f.coins >= cost ? GOLD : RED)
			coin(r.x + 11 - digits_w(money(cost)) / 2 - 5, r.y + 6)
			return
		}
		if thirsty(p) || p.crop >= 0 && !ripe(p) {
			for q, j in f.plots do if j != i && q.crop >= 0 && can_reaches(level(f, .Can), i, j) do corners(plot_rect(j), rl.Fade(WATER, .8))
		}
		corners(r, WHITE)
		if p.crop >= 0 && !ripe(p) {
			box(r.x + 3, r.y + 15, 18, 4, INK)
			box(r.x + 4, r.y + 16, 16, 2, WOOD)
			box(r.x + 4, r.y + 16, math.ceil(16 * p.grow), 2, GREEN)
		}
		return
	}
}

corners :: proc(r: rl.Rectangle, c: rl.Color) {
	x2, y2 := r.x + r.width - 1, r.y + r.height - 1
	for sx in 0 ..< 2 do for sy in 0 ..< 2 {
		x, y := sx == 0 ? r.x : x2, sy == 0 ? r.y : y2
		box(sx == 0 ? x : x - 3, y, 4, 1, c)
		box(x, sy == 0 ? y : y - 3, 1, 4, c)
	}
}

draw_shop :: proc(g: ^Game) {
	s := goom.ease_back(g.shop)
	goom.pose_begin({PANEL.x + PANEL.width / 2, PANEL.y + PANEL.height}, {}, {1, max(s, .02)}, 0)
	defer goom.pose_end()
	if in_space(g) do plate(PANEL.x, PANEL.y, PANEL.width, PANEL.height)
	else do board(PANEL.x, PANEL.y, PANEL.width, PANEL.height)
	switch g.board {
	case .Stall:
	case .World:
		draw_world(g)
		return
	case .City:
		draw_city_board(g)
		return
	case .Firm:
		draw_firm(g)
		return
	case .Choice:
		draw_choice(g)
		return
	case .Told:
		draw_told(g)
		return
	}
	said := Said{g = g}
	u := goom.ui_draw(&g.menu, shop_look, &said)
	shop(&u, g)
	goom.ui_end(&u)
	if g.asking do draw_looking(g)
	else if said.weather do draw_weather_line(g)
	else if said.hide do draw_hide_line()
	else if !said.card do for n, i in g.farm.picked { // what has been brought in so far
		x := PANEL.x + 12 + f32(i) * 21
		pic(.Produce, i, x, PANEL.y + 47, n > 0 ? rl.WHITE : {30, 16, 34, 255})
		if n > 0 do digits(money(n), x + 7 - math.floor(digits_w(money(n)) / 2), PANEL.y + 64, CREAM)
	}
}

draw_looking :: proc(g: ^Game) {
	says, dots := "Weather by Open-Meteo.com", "Looking..."
	switch g.looking {
	case .No:
	case .Yes:     says = dots[:8 + int(g.time * 3) % 3]
	case .Missing: says = "No such town"
	case .Nobody:  says = "No connection"
	}
	goom.txt(says, PANEL.x + 8, PANEL.y + 62, g.looking == .No ? WOOD_LIGHT : GOLD)
}

draw_hide_line :: proc() {
	key := hide_key()
	goom.txt(key != "" ? key : "Hide", PANEL.x + 8, PANEL.y + 49, GOLD)
	goom.txt(key != "" ? "Out of sight, still growing" : "Start it again to come back", PANEL.x + 8, PANEL.y + 60, CREAM)
}

draw_weather_line :: proc(g: ^Game) {
	p := &g.farm.place
	goom.txt(p.known ? string(p.name[:p.n]) : "Weather outside", PANEL.x + 8, PANEL.y + 49, GOLD)
	goom.txt(g.sky.known ? fmt.tprintf("%d C, %d F", int(math.round(g.sky.temp)), int(math.round(g.sky.temp * 1.8 + 32))) : p.known ? "No news" : "Type a town", PANEL.x + 8, PANEL.y + 60, CREAM)
}

Said :: struct {
	g:    ^Game,
	card: bool, // a card's name stands where the harvest would
	weather: bool, // the mouse is on the weather's picture
	hide:    bool, // or on the one that hides it all
}

shop_look :: proc(p: goom.Part, data: rawptr) {
	said := (^Said)(data)
	if p.kind == .Text {
		box(p.r.x, p.r.y, p.r.width, p.r.height, said.g.looking == .Missing ? RED : INK)
		box(p.r.x + 1, p.r.y + 1, p.r.width - 2, p.r.height - 2, WOOD_DARK)
		goom.text_draw(p.box, p.text, CREAM, p.edit, WOOD)
	}
	if p.kind != .Button do return
	if p.tag < len(Upgrade) {
		if said.g.asking do draw_card(said.g, Upgrade(p.tag), p.r, p.hot, false)
		else do draw_card(said.g, Upgrade(p.tag), p.r, p.hot)
		said.card ||= p.hot
	} else {
		s := Setting(p.tag - len(Upgrade))
		draw_setting(&said.g.farm, s, p.r, p.hot || s == .Weather && said.g.asking)
		said.weather ||= p.hot && s == .Weather
		said.hide ||= p.hot && s == .Hide
	}
}

draw_card :: proc(g: ^Game, u: Upgrade, r: rl.Rectangle, over: bool, says := true) {
	f := &g.farm
	cost, more := price(f, u)
	can := more && f.coins >= cost
	box(r.x, r.y, r.width, r.height, INK)
	box(r.x + 1, r.y + 1, r.width - 2, r.height - 2, over ? CREAM : can ? WOOD_LIGHT : WOOD_DARK)
	pic(.Icons, u == .Farmer ? 12 : int(u), r.x + 4, r.y + (over ? 3 : 4))
	n, l := len(UPGRADES[u].prices), level(f, u)
	pw := f32(n) * (n > 4 ? 2 : 4) - (n > 4 ? 0 : 1)
	px := math.floor(r.x + (r.width - pw) / 2)
	for k in 0 ..< n {
		c := k < l ? GREEN : INK
		if n > 4 do box(px + f32(k) * 2, r.y + 24, 1, 3, c)
		else do box(px + f32(k) * 4, r.y + 24, 3, 3, c)
	}
	if more {
		digits_o(money(cost), r.x + r.width / 2 + .5, r.y + 32, can ? GOLD : RED)
	} else {
		for k in 0 ..< 3 do box(r.x + 8 + f32(k), r.y + 33 + f32(k), 1, 2, GREEN)
		for k in 0 ..< 5 do box(r.x + 11 + f32(k), r.y + 34 - f32(k), 1, 2, GREEN)
	}
	if over && says {
		goom.txt(UPGRADES[u].name, PANEL.x + 8, PANEL.y + 49, GOLD)
		goom.txt(u == .Farmer ? FARMER_SAYS[l] : UPGRADES[u].says, PANEL.x + 8, PANEL.y + 60, CREAM)
	}
}

draw_setting :: proc(f: ^Farm, q: Setting, r: rl.Rectangle, over: bool) {
	i := 6
	switch q {
	case .Size:  i = 6
	case .Sound: i = f.quiet ? 8 : 7
	case .Pin:   i = f.unpinned ? 10 : 9
	case .Weather: i = 13
	case .Hide:  i = 14
	case .Off:   i = 11
	}
	pic(.Icons, i, r.x + 1, r.y + 2, over ? GOLD : CREAM)
}
