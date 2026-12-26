// Drawing the pasture, its barn as seen from the farm, the animals and whoever comes for them.
package cornerfield

import "core:fmt"
import "core:math"
import goom "../../goomengine/goom"
import rl "vendor:raylib"

exclaim :: proc(cx, y: f32, c := RED) {
	box(cx - 2, y, 5, 10, INK)
	box(cx - 1, y + 1, 3, 5, c)
	box(cx - 1, y + 7, 3, 2, c)
}

// The barn over the hedge, from the farm. It says when something is up on the other side.
draw_shed :: proc(g: ^Game, sun, white: rl.Color) {
	goom.place("barn", SHED)
	over := goom.point_in(g.input.mouse, SHED) && !on_the_way(g) && !g.placing && !(g.open && goom.point_in(g.input.mouse, PANEL))
	up: f32 = over ? 1 : 0
	pic(.Shed, 0, SHED.x, SHED.y - up, over ? rl.WHITE : sun)
	pic(.Shed, 1, SHED.x, SHED.y - up, white)
	cx := SHED.x + 23
	b := math.abs(math.sin(g.time * (g.raid.phase != .None ? 7 : 2.4))) * 3
	if g.raid.phase != .None && g.raid.phase != .Flee do exclaim(cx, SHED.y - 11 - b)
	else if g.missing > 0 do exclaim(cx, SHED.y - 11)
	else if herd_waits(&g.farm) do coin(cx - 2, SHED.y - 7 - b)
}

beast_pic :: proc(b: Beast_State) -> Pic {
	switch Beast(b.kind - 1) {
	case .Hen:   return .Hen
	case .Goat:  return .Goat
	case .Sheep: return b.made < .5 ? .Shorn : .Sheep
	case .Cow:   return .Cow
	}
	return .Hen
}
BEAST_FOOT := [Beast]rl.Vector2{.Hen = {8, 15}, .Goat = {12, 21}, .Sheep = {12, 19}, .Cow = {17, 25}} // of the picture: where it stands

shadow :: proc(at: rl.Vector2, w: f32) {box(at.x - w / 2, at.y - 1, w, 2, rl.Fade(INK, .3))}

draw_beast :: proc(g: ^Game, i: int, sun: rl.Color) {
	b := g.farm.herd[i]
	r := g.roam[i]
	k := Beast(b.kind - 1)
	at := rl.Vector2{math.round(r.at.x), math.round(r.at.y)}
	shadow(at, BEASTS[k].size.x * .8)
	goom.pic_play(beast_pic(b), r.p, at - BEAST_FOOT[k] - {0, math.round(math.sin(r.hop * math.PI) * (k == .Cow ? 3 : 7))}, sun, r.left)
}

draw_raider :: proc(g: ^Game, sun: rl.Color) {
	r := g.raid
	at := rl.Vector2{math.round(r.at.x), math.round(r.at.y)}
	if r.phase != .Prowl do shadow(at, 20)
	jolt := r.stun > .5 ? math.round(math.sin(g.time * 60)) * 1.5 : 0
	at += {jolt, -math.round(math.sin(r.hop * math.PI) * 14)}
	goom.pic_play(r.who == .Fox ? Pic.Fox : Pic.Coyote, r.p, at - {14, 17}, sun, r.left)
	goom.place("raider", raid_rect(g))
	if dark := dark_now(g); dark > .3 && r.stun <= 0 { // its eye catches the light
		eye := at + {r.left ? -7 : 6, -12}
		glow(eye + {.5, .5}, 4, GOLD, dark)
		box(eye.x, eye.y, 1, 1, GOLD)
	}
	if r.mouth.kind > 0 {
		k := Beast(r.mouth.kind - 1)
		way: f32 = r.left ? -1 : 1
		goom.pic(beast_pic(r.mouth), at + {way * (k == .Hen ? 13 : 18), k == .Hen ? -3 : 1} - BEAST_FOOT[k], 2 + int(g.time * 12) % 3, sun, !r.left)
	}
}

draw_pasture :: proc(g: ^Game, sun: rl.Color, dark: f32) {
	f := &g.farm
	t := g.time
	white := rl.Fade(sun, g.air.lies)
	m := g.input.mouse
	pic(.Pasture, 0, 0, 0, sun)
	pic(.Snow_Pasture, 0, 0, 0, white)
	if g.raid.phase == .Prowl do draw_raider(g, sun) // on the other side
	l := pen_level(f, .Fence)
	pic(.Fence, l, 0, 76, sun)
	pic(.Snow_Fence, l, 0, 76, white)

	over := goom.point_in(m, BARN) && !on_the_way(g)
	up: f32 = over ? 1 : 0
	pic(.Barn, 0, BARN.x, BARN.y - up, over ? rl.WHITE : sun)
	pic(.Barn, 1, BARN.x, BARN.y - up, white)
	goom.place("barn", BARN)
	if dark > .3 {
		glow({BARN.x + 32, BARN.y + 20}, 12, AMBER, dark * .8)
		box(BARN.x + 31, BARN.y + 14, 3, 4, GOLD)
	}
	pic(.Coop, 0, 196, 77, sun)
	pic(.Coop, 1, 196, 77, white)
	for k in 0 ..< pen_level(f, .Clover) * 16 { // in flower
		x, y := 12 + math.mod(f32(k) * 61.8, 216), 105 + math.mod(f32(k) * 23.7, 37)
		box(x, y, 2, 1, goom.mix(k % 3 == 0 ? rl.Color{223, 132, 165, 255} : WHITE, sun, .3))
		box(x, y + 1, 1, 1, goom.mix(LEAFY, sun, .3))
	}
	if g.raid.phase == .Prowl do exclaim(math.round(g.raid.at.x), BEHIND - 27 - math.abs(math.sin(t * 7)) * 2, GOLD) // also over the barn
	dog := pen_level(f, .Dog) > 0
	if dog {
		pic(.Kennel, 0, KENNEL_AT.x - 11, KENNEL_AT.y - 18, sun)
		pic(.Kennel, 1, KENNEL_AT.x - 11, KENNEL_AT.y - 18, white)
	}

	for u in g.tufts do if u.t > 0 do for k in 0 ..< 7 { // what is left
		x, y := math.round(u.at.x + math.sin(f32(k) * 2.4) * 8), math.round(u.at.y - 1 + math.cos(f32(k) * 2.4) * 3)
		box(x, y, k % 2 == 0 ? 2 : 1, 1, rl.Fade(goom.mix(u.kind == .Goat ? CREAM : WHITE, sun, .3), min(u.t / 5, 1)))
	}

	// who stands further back is behind
	order: [HERD + 2]int
	n := 0
	y_of :: proc(g: ^Game, i: int) -> f32 {return i == HERD ? g.dog.at.y : i > HERD ? g.raid.at.y : g.roam[i].at.y}
	for i in 0 ..< HERD + 2 {
		if i < HERD && f.herd[i].kind == 0 || i == HERD && !dog || i > HERD && (g.raid.phase == .None || g.raid.phase == .Prowl) do continue
		j := n
		for j > 0 && y_of(g, order[j - 1]) > y_of(g, i) {
			order[j] = order[j - 1]
			j -= 1
		}
		order[j] = i
		n += 1
	}
	for i in order[:n] {
		switch {
		case i < HERD:  draw_beast(g, i, sun)
		case i == HERD:
			at := rl.Vector2{math.round(g.dog.at.x), math.round(g.dog.at.y)}
			shadow(at, 14)
			goom.pic_play(Pic.Dog, g.dog.p, at - {12, 17}, sun, g.dog.left)
			goom.place("dog", {at.x - 9, at.y - 15, 18, 17})
		case:           draw_raider(g, sun)
		}
	}
	for b, i in f.herd do if b.kind > 0 {
		goom.place(fmt.tprintf("beast%d", i), beast_rect(g, i))
		if b.made < 1 do continue
		at := g.roam[i].at
		x, y := math.round(at.x), math.round(at.y - BEASTS[Beast(b.kind - 1)].size.y - 13 + math.sin(t * 3 + f32(i)) * 1.3)
		for k in 1 ..< int(b.made) do box(x + 5, y + 10 - f32(k) * 3, 2, 2, GOLD) // and one more behind it
		pic(.Goods, b.kind - 1, x - 6, y)
	}
}

draw_pasture_rail :: proc(g: ^Game) {
	f := &g.farm
	box(60, 152, 173, 3, INK)
	box(60, 152, 173, 1, WOOD_LIGHT)
	box(60, 153, 173, 1, WOOD)
	for i in 0 ..< PEN_CARDS {
		r := pen_card(i)
		cost: int
		more: bool
		if i < len(Beast) {
			cost, more = beast_price(f, Beast(i))
			goom.place(fmt.tprintf("buy_%s", goom.lower_name(BEASTS[Beast(i)].name)), r)
		} else {
			cost, more = pen_price(f, Pen_Up(i - len(Beast)))
			goom.place(fmt.tprintf("buy_%s", goom.lower_name(PEN_UPS[Pen_Up(i - len(Beast))].name)), r)
		}
		can := more && f.coins >= cost
		over := goom.point_in(g.input.mouse, r) && !on_the_way(g)
		y := r.y + (over ? 0 : 1)
		box(r.x, y, r.width, 23, INK)
		box(r.x + 1, y + 1, r.width - 2, 21, over ? CREAM : can ? WOOD_LIGHT : WOOD_DARK)
		pic(.Cards, i, r.x + 1, y + 1)
		if more do digits_o(money(cost), r.x + r.width / 2 + .5, y + 16, can ? GOLD : RED)
		else {
			for k in 0 ..< 3 do box(r.x + 8 + f32(k), y + 17 + f32(k), 1, 2, GREEN)
			for k in 0 ..< 5 do box(r.x + 11 + f32(k), y + 18 - f32(k), 1, 2, GREEN)
		}
	}
}

draw_pasture_hover :: proc(g: ^Game) {
	f := &g.farm
	pips :: proc(x, y: f32, have, most: int) {
		for k in 0 ..< most do box(x + f32(k) * 4, y, 3, 3, k < have ? GREEN : INK)
	}
	for i in 0 ..< PEN_CARDS {
		r := pen_card(i)
		if !goom.point_in(g.input.mouse, r) do continue
		if i >= len(Beast) {
			u := Pen_Up(i - len(Beast))
			info := PEN_UPS[u]
			n := len(info.prices)
			w := max(goom.txt_w(info.says), goom.txt_w(info.name) + f32(n) * 4 + 6) + 14
			x := math.floor(clamp(r.x + 11 - w / 2, 2, W - w - 2))
			board(x, 121, w, 27)
			goom.txt(info.name, x + 7, 124, GOLD)
			pips(x + w - 7 - f32(n) * 4, 128, pen_level(f, u), n)
			goom.txt(info.says, x + 7, 135, CREAM)
			return
		}
		// what it gives, how much that brings, how often
		k := Beast(i)
		info := BEASTS[k]
		pays, secs := money(beast_pays(f, k)), fmt.tprintf("%d", int(math.round(beast_secs(f, k))))
		w := max(goom.txt_w(info.name) + f32(info.most) * 4 + 6, digits_w(pays) + digits_w(secs) + 46) + 14
		x := math.floor(clamp(r.x + 11 - w / 2, 2, W - w - 2))
		board(x, 121, w, 27)
		goom.txt(info.name, x + 7, 124, GOLD)
		pips(x + w - 7 - f32(info.most) * 4, 128, beast_count(f, k), info.most)
		pic(.Goods, i, x + 6, 134)
		coin(x + 21, 138)
		digits(pays, x + 28, 138, GREEN)
		cx := x + 34 + digits_w(pays)
		clock(cx, 136)
		digits(secs, cx + 12, 138, CREAM)
		return
	}
}
