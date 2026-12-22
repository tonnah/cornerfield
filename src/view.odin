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

Art :: struct {
	island, tree, mill, stall, bed, mulch, compost, wild, sprinkler, cloud, hen, farmer, butterfly, can, icons, produce: goom.Anim,
	crops: [8]goom.Anim,
}
art: Art

art_load :: proc(dir: string) -> (ok: bool) {
	get :: proc(dir, name: string) -> goom.Anim {return goom.anim_load(fmt.tprintf("%s/%s.png", dir, name))}
	art = {
		island = get(dir, "island"), tree = get(dir, "tree"), mill = get(dir, "mill"), stall = get(dir, "stall"), bed = get(dir, "bed"),
		mulch = get(dir, "mulch"), compost = get(dir, "compost"), wild = get(dir, "wild"), sprinkler = get(dir, "sprinkler"), cloud = get(dir, "cloud"),
		hen = get(dir, "hen"), farmer = get(dir, "farmer"), butterfly = get(dir, "butterfly"), can = get(dir, "can"), icons = get(dir, "icons"), produce = get(dir, "produce"),
	}
	for c, i in CROPS do art.crops[i] = get(dir, goom.lower_name(c.name))
	for a in art.crops do if a.tex.id == 0 do return false
	return art.island.tex.id != 0 && art.farmer.tex.id != 0 && art.icons.tex.id != 0
}

// ---------------------------------------------------------------- light

// 0 by day, 1 in the middle of the night.
night :: proc(hour: f32) -> f32 {
	if hour < 12 do return 1 - goom.smooth((hour - 5) / 2.5)
	return goom.smooth((hour - 18.5) / 3)
}

// What the hour does to every colour outdoors.
light :: proc(hour: f32) -> rl.Color {
	n := night(hour)
	c := goom.mix(rl.WHITE, {112, 124, 190, 255}, n)
	low := max(0, 1 - abs(hour - 18.8) / 1.6) * .8 + max(0, 1 - abs(hour - 6.6) / 1.2) * .6 // the sun is low: gold
	return goom.mix(c, {255, 205, 160, 255}, min(low, 1) * .8)
}

glow :: proc(at: rl.Vector2, r: f32, c: rl.Color, strength: f32) {
	for k in 1 ..= 5 do rl.DrawCircleV(at, r * f32(k) / 5, rl.Fade(c, strength * .13))
}

// ---------------------------------------------------------------- pieces

frame_src :: proc(a: ^goom.Anim, f: int) -> rl.Rectangle {
	return {f32(f % a.cols) * f32(a.w), f32(f / a.cols) * f32(a.h), f32(a.w), f32(a.h)}
}

pic :: proc(a: ^goom.Anim, f: int, x, y: f32, tint := rl.WHITE) {
	rl.DrawTextureRec(a.tex, frame_src(a, f), {math.round(x), math.round(y)}, tint)
}

// A picture that leans with the wind, row by row, the more the higher up. `foot` is the row that stays put.
leaning :: proc(a: ^goom.Anim, f: int, x, y, foot, lean: f32, tint: rl.Color) {
	src := frame_src(a, f)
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

draw :: proc(g: ^Game) {
	f := &g.farm
	t := g.time
	sun := light(g.hour)
	dark := night(g.hour)
	m := g.input.mouse
	free := !g.open && !g.placing // the farm answers the mouse

	pic(&art.island, int(t * 6) % 8, 0, 0, sun)
	if level(f, .Pump) > 0 {
		pic(&art.mill, int(g.mill * 48) % 12, 182, 22, sun)
		if dark > .3 do glow({210, 67}, 9, AMBER, dark)
	}
	pic(&art.tree, int(t * 6) % 16, 0, 18, sun)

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
	goom.anim_draw(&art.hen, h.p, {math.round(h.x) - 8, math.round(HEN_Y - 15 - up)}, sun, h.left)

	// the stall
	lit := goom.point_in(m, STALL) && !g.placing || g.open
	pic(&art.stall, 0, 188, 96 - (lit ? 1 : 0), lit ? rl.WHITE : sun)
	if dark > .3 {
		glow({213, 118}, 26, AMBER, dark * .8)
		box(212, 111, 3, 4, GOLD)
		box(213, 112, 1, 2, WHITE)
	}
	if can_afford_more(f) && !g.open { // something at the market can be had
		b := math.abs(math.sin(t * 2.4)) * 3
		coin(211, 90 - b)
	}

	draw_life(g, sun, dark)
	draw_face(g)
	draw_rain(g, sun)
	draw_water(g)
	for y in g.flyers do if y.pay > 0 && y.t > 0 {
		u := y.t * y.t * (3 - 2 * y.t)
		to := rl.Vector2{SIGN.x + 12, SIGN.y + 8}
		p := y.from + (to - y.from) * u - {0, math.sin(u * math.PI) * 34}
		pic(&art.produce, y.crop, p.x - 7, p.y - 7)
	}
	draw_fx(g)
	if free do draw_hover(g)
	if g.shop > 0 do draw_shop(g)
	if g.placing do pic(&art.sprinkler, int(t * 10) % 4, m.x - 5, m.y - 11)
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
	if !p.open do return
	l := level(f, .Tilth)
	pic(&art.bed, l * 2, r.x, r.y, sun)
	// soaks in and dries out in steps, not smoothly: it is pixels
	if w := math.ceil(g.damp[i] * 4) / 4; w > 0 do pic(&art.bed, l * 2 + 1, r.x, r.y, rl.Fade(sun, min(w * 1.1, 1)))
	if c := level(f, .Compost); c > 0 do pic(&art.compost, c - 1, r.x, r.y, sun)
	if c := level(f, .Mulch); c > 0 do pic(&art.mulch, c - 1, r.x, r.y, sun)
}

draw_crop :: proc(g: ^Game, i: int, sun: rl.Color, dark: f32) {
	f := &g.farm
	p := f.plots[i]
	r := plot_rect(i)
	mid := plot_middle(i)
	t := g.time
	blow := wind(t, r.x, r.y) + math.sin(t * 17) * g.rustle[i] * 2.4
	if !p.open {
		leaning(&art.wild, (i * 7 + i / COLS) % 3, r.x, r.y - 9, 24, blow, sun)
		return
	}
	if p.crop < 0 do return
	a := &art.crops[p.crop]
	age := ripe(p) ? 4 : min(int(p.grow * 4), 3)
	squash := math.sin(g.pop[i] * math.PI) * .22
	foot := rl.Vector2{mid.x, r.y + 14}
	posed := squash > .01
	if posed do goom.pose_begin(foot, {}, {1 + squash, 1 - squash}, 0)
	if p.crop == 7 && age == 4 do glow({mid.x, r.y - 7}, 15, WATER, .35 + dark * .8)
	leaning(a, age, r.x, r.y - 17, 31, blow * (age == 0 ? .4 : 1), p.crop == 7 && age >= 3 ? goom.mix(sun, rl.WHITE, .7) : sun)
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
	goom.anim_draw(&art.farmer, g.hand_p, {x - 11, y - 24}, sun, h.left)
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
		pic(&art.sprinkler, on ? int(t * 14) % 4 : 0, at.x - 5, at.y - 11, sun)
		if on do for k in 0 ..< 26 { // drops on their way out in circles
			u := math.mod(t * 1.5 + f32(k) * .381, 1)
			a := f32(k) * 2.4 + t * 3
			d := u * (13 + f32(k % 5) * 2.2)
			p := at + {math.cos(a) * d, math.sin(a) * d * .62 - 9 + u * 9 - math.sin(u * math.PI) * 9}
			box(p.x, p.y, 1, u > .6 ? 2 : 1, k % 3 == 0 ? WHITE : k % 3 == 1 ? FOAM : WATER)
		}
	} else if g.placing && spot_free(f, i) {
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
	if dark < .4 && g.rain == 0 do for k in 0 ..< 3 {
		s := f32(k) * 2.1
		x := 120 + math.sin(t * .21 + s) * 88 + math.sin(t * .9 + s * 3) * 9
		y := 88 + math.sin(t * .33 + s * 2) * 24 + math.sin(t * 2.3 + s) * 4
		goom.anim_draw(&art.butterfly, {clip = "fly", time = t + s}, {math.round(x), math.round(y)}, k == 1 ? {164, 221, 255, 255} : k == 2 ? {255, 190, 225, 255} : sun)
	}
	if dark > .4 do for k in 0 ..< 14 {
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
	f := &g.farm
	shake := math.round(math.sin(g.shy * 28) * g.shy * 2)
	b := math.round(math.sin(g.clink * math.PI) * 2)
	x, y := SIGN.x + shake, SIGN.y - b
	board(x, y, SIGN.width, SIGN.height)
	coin(x + 6, y + 6)
	s := money(max(f.coins - g.due, 0))
	goom.txt(s, x + 14, y + 5, INK)
	goom.txt(s, x + 14, y + 4, g.shy > 0 ? RED : CREAM)

	box(60, 152, 173, 3, INK) // a rail
	box(60, 152, 173, 1, WOOD_LIGHT)
	box(60, 153, 173, 1, WOOD)
	for c, i in CROPS {
		r := pouch_rect(i)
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
			pic(&art.produce, i, x + 3, y + 4)
		} else {
			pic(&art.produce, i, x + 3, y + 3, {30, 16, 34, 255})
			p := money(c.open)
			digits_o(p, x + 10, y + 15, f.coins >= c.open ? GOLD : CREAM)
		}
	}
}

draw_rain :: proc(g: ^Game, sun: rl.Color) {
	if g.rain <= 0 do return
	u := 1 - g.rain / RAIN_SECS
	x := -80 + u * (W + 90)
	wet := clamp(min(u * 8 - .8, (1 - u) * 8), 0, 1)
	for k in 0 ..< int(90 * wet) {
		s := f32(k)
		v := math.mod(g.time * (1.5 + f32(k % 4) * .12) + s * .618, 1)
		px := math.mod(s * 37.7, W - 8) + 4 - v * 10
		ground := 88 + math.mod(s * 23.3, 56)
		py := v * ground
		if px < 2 do continue
		if v > .95 do box(px - 1, ground, 3, 1, FOAM)
		else do box(px, py, 1, 4, rl.Fade(k % 2 == 0 ? FOAM : WATER, .75))
	}
	for k in 0 ..< 3 do pic(&art.cloud, 0, x + f32(k) * 52 - 40, 2 + f32(k % 2) * 5 + math.sin(g.time + f32(k)) * 1.2, goom.mix(sun, {150, 165, 190, 255}, .5))
}

draw_water :: proc(g: ^Game) {
	for p in g.pours do if p.t > 0 {
		u := 1 - p.t
		tilt := -math.sin(min(u * 1.6, 1) * math.PI * .5) * 28
		at := p.at + {4, -34 + (1 - goom.ease_back(min(u * 5, 1))) * 6}
		goom.pose_begin(at + {11, 9}, {}, {1, 1}, tilt)
		pic(&art.can, 0, at.x, at.y, rl.Fade(rl.WHITE, min(p.t * 6, 1)))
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
		w := goom.txt_w(c.name) + digits_w(money(c.seed)) + digits_w(money(c.sells)) + 38
		x := math.floor(clamp(r.x + 10 - w / 2, 2, W - w - 2))
		board(x, 132, w, 16)
		goom.txt(c.name, x + 7, 136, CREAM)
		n := x + 11 + goom.txt_w(c.name)
		coin(n, 138)
		digits(money(c.seed), n + 7, 138, CREAM)
		n += 9 + digits_w(money(c.seed))
		for k in 0 ..< 3 do box(n + f32(k), 138 + f32(k), 1, 5 - f32(k) * 2, GREEN)
		digits(money(c.sells), n + 6, 138, GREEN)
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
	f := &g.farm
	m := g.input.mouse
	s := goom.ease_back(g.shop)
	goom.pose_begin({PANEL.x + PANEL.width / 2, PANEL.y + PANEL.height}, {}, {1, max(s, .02)}, 0)
	defer goom.pose_end()
	board(PANEL.x, PANEL.y, PANEL.width, PANEL.height)
	shown := false
	for u in Upgrade {
		r := card_rect(u)
		cost, more := price(f, u)
		over := g.open && goom.point_in(m, r)
		can := more && f.coins >= cost
		box(r.x, r.y, r.width, r.height, INK)
		box(r.x + 1, r.y + 1, r.width - 2, r.height - 2, over ? CREAM : can ? WOOD_LIGHT : WOOD_DARK)
		pic(&art.icons, u == .Farmer ? 12 : int(u), r.x + 4, r.y + (over ? 3 : 4))
		n, l := len(UPGRADES[u].prices), level(f, u)
		pw := f32(n) * (n > 4 ? 2 : 4) - (n > 4 ? 0 : 1)
		px := math.floor(r.x + (r.width - pw) / 2)
		for k in 0 ..< n {
			c := k < l ? GREEN : INK
			if n > 4 do box(px + f32(k) * 2, r.y + 24, 1, 3, c)
			else do box(px + f32(k) * 4, r.y + 24, 3, 3, c)
		}
		if more {
			p := money(cost)
			digits_o(p, r.x + r.width / 2 + .5, r.y + 32, can ? GOLD : RED)
		} else {
			for k in 0 ..< 3 do box(r.x + 8 + f32(k), r.y + 33 + f32(k), 1, 2, GREEN)
			for k in 0 ..< 5 do box(r.x + 11 + f32(k), r.y + 34 - f32(k), 1, 2, GREEN)
		}
		if over {
			shown = true
			goom.txt(UPGRADES[u].name, PANEL.x + 8, PANEL.y + 49, GOLD)
			goom.txt(u == .Farmer ? FARMER_SAYS[l] : UPGRADES[u].says, PANEL.x + 8, PANEL.y + 60, CREAM)
		}
	}
	if !shown do for n, i in f.picked { // what has been brought in so far
		x := PANEL.x + 12 + f32(i) * 21
		pic(&art.produce, i, x, PANEL.y + 47, n > 0 ? rl.WHITE : {30, 16, 34, 255})
		if n > 0 do digits(money(n), x + 7 - math.floor(digits_w(money(n)) / 2), PANEL.y + 64, CREAM)
	}
	for q in Setting {
		r := setting_rect(q)
		i := 6
		switch q {
		case .Size:  i = 6
		case .Sound: i = f.quiet ? 8 : 7
		case .Pin:   i = f.unpinned ? 10 : 9
		case .Off:   i = 11
		}
		pic(&art.icons, i, r.x + 1, r.y + 3, goom.point_in(m, r) ? GOLD : CREAM)
	}
}
