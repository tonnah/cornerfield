// Drawing the city's second street, and its buildings' panels.
package cornerfield

import "core:fmt"
import "core:math"
import goom "../../goomengine/goom"
import rl "vendor:raylib"

TOWER_FEET :: DECK - 20 // where its first floor lies
FLOOR_TALL :: 9
FLOOR_ROOF :: 3 // the crane, of Pic.Floors

draw_tram :: proc(g: ^Game) {
	c := &g.farm.space.city
	r := g.at == .Uptown ? TRAM_UPTOWN : TRAM_CITY
	goom.place("tram", r)
	over := goom.point_in(g.input.mouse, r) && !on_the_way(g)
	pic(.Tram, c.top.tram ? 1 : 0, r.x - 1, r.y - 2 - (over ? 1 : 0), over ? rl.WHITE : {230, 230, 240, 255})
	if !c.top.tram do return
	for k in Spot do if street(k) != g.at && spot_waits(c, k) {
		crubel(r.x + 8, r.y - 8 - math.abs(math.sin(g.time * 2.4)) * 3)
		return
	}
}

// Before the clinic, each with what ails them.
draw_waiting_room :: proc(g: ^Game) {
	for p, i in g.farm.space.city.top.sick do if p.kind > 0 {
		x := 153 + f32(i) * 13
		box(x - 4, 131, 9, 2, rl.Fade(NIGHT, .35))
		draw_patient(g, p, x, 132, 1, i)
	}
}

// What one of them has can be seen from how it stands there.
draw_patient :: proc(g: ^Game, p: Patient, x, y, big: f32, seed: int) {
	t := g.time + f32(seed) * 1.7
	at := rl.Vector2{x, y}
	size := rl.Vector2{big, big}
	tint := rl.WHITE
	switch p.ill {
	case 1:
		at.x += math.sin(t * 45) * .8 * big // shivers
		tint = {190, 215, 255, 255}
	case 2:
		h := math.mod(t, 1.6)
		if h < .22 do at.y -= math.sin(h / .22 * math.PI) * 4 * big // hiccups
	case 3: at.x += math.sin(t * 2) * 1.5 * big
	case 4: size *= {1.35 + math.sin(t * 2) * .04, 1.1}
	case 5: tint = {150, 235, 130, 255}
	}
	goom.pose_begin(at, {}, size, p.ill == 3 ? math.sin(t * 2) * 9 : 0)
	alien(p.kind, p.ill == 5 || p.ill == 3 ? 1 : blinks(t, seed), at.x - 7, at.y - 15, tint)
	if p.ill == 0 do for d in ([5]rl.Vector2{{-3, -8}, {2, -5}, {-1, -4}, {3, -9}, {0, -11}}) do box(at.x + d.x, at.y + d.y, 1, 1, RED)
	if p.ill == 3 do for k in 0 ..< 3 {
		a := t * 4 + f32(k) * 2.1
		box(at.x + math.cos(a) * 7, at.y - 14 + math.sin(a) * 2, 1, 1, GOLD)
	}
	goom.pose_end()
	if p.ill == 1 do for s in ([2]f32{-1, 1}) do box(x + s * 8 * big, y - 9 * big, 1, 3 * big, ICY)
}

draw_uptown_life :: proc(g: ^Game, k: Spot, x, y: f32) {
	c := &g.farm.space.city
	q := &c.top
	t := g.time
	#partial switch k {
	case .Theatre:
		for i in 0 ..< 13 do if (int(t * 6) + i) % 4 == 0 do box(x + 10 + f32(i) * 3, y + 45, 2, 1, WHITE) // bulbs
		if q.show > 0 && q.left > 0 {
			glow({x + 29, y + 58}, 13, GOLD, .5 + math.sin(t * 7) * .15)
			for i in 0 ..< 2 { // two beams over the roof
				a := math.sin(t * .8 + f32(i) * 2) * .5 + (i == 0 ? f32(-.35) : .35)
				for d in 4 ..< 18 do box(x + 30 + math.sin(a) * f32(d) * 2, y + 10 - math.cos(a) * f32(d) * 2, 2, 2, rl.Fade(GOLD, .4 - f32(d) * .02))
			}
		}
	case .Clinic: glow({x + 23, y + 13}, 9, {165, 48, 48, 255}, .25 + math.sin(t * 2) * .1)
	case .Vault:
		full := 0
		for b in q.safes do full += int(b.term > 0)
		for i in 0 ..< SAFES do box(x + 17 + f32(i) * 5, y + 48, 3, 2, i < full ? GREEN : NIGHT)
	case .Embassy: for l, i in q.friends do for j in 0 ..< l do box(x + 8 + f32(i) * 9 + f32(j), y + 29, 1, 1, PINK)
	case .Tower:
		n := floors_n(c)
		for i in 0 ..< n do pic(.Floors, q.floors[i] - 1, x + 2, TOWER_FEET - f32(i + 1) * FLOOR_TALL)
		top := TOWER_FEET - f32(n + 1) * FLOOR_TALL
		if n < FLOORS do pic(.Floors, FLOOR_ROOF, x + 2, top)
		else { // finished: a light for ships
			box(x + 17, top + 3, 2, 6, STEEL_LIGHT)
			glow({x + 18, top + 2}, 12, PINK, .5 + math.sin(t * 3) * .3)
			box(x + 17, top + 1, 2, 2, WHITE)
		}
	}
}

heart :: proc(x, y: f32, c: rl.Color) {
	box(x, y, 2, 2, c)
	box(x + 3, y, 2, 2, c)
	box(x, y + 1, 5, 2, c)
	box(x + 1, y + 3, 3, 1, c)
	box(x + 2, y + 4, 1, 1, c)
}

// What cannot be clicked, under what can.
draw_uptown_board :: proc(g: ^Game) {
	c := &g.farm.space.city
	q := &c.top
	#partial switch g.spot {
	case .Theatre:
		hover := -1 // whom would that please?
		if q.show > 0 do hover = q.show - 1
		else do for a, i in q.bill do if a > 0 && goom.point_in(g.input.mouse, act_rect(i)) do hover = a - 1
		box(PANEL.x + 6, PANEL.y + 20, 184, 21, STEEL_DARK)
		for k, i in q.crowd do if k > 0 {
			x, y := PANEL.x + 9 + f32(i) * 16, PANEL.y + 24
			loves := hover >= 0 && act_loved(hover, k)
			if loves do y -= math.abs(math.sin(g.time * 6 + f32(i))) * 3
			alien(k, hover < 0 ? blinks(g.time, i) : loves ? 2 : 1, x, y, hover >= 0 && !loves ? {150, 150, 170, 255} : rl.WHITE)
		}
		box(PANEL.x + 6, PANEL.y + 38, 184, 3, WOOD_DARK)
		if hover >= 0 do price_o(PANEL.x + 164, PANEL.y + 27, q.show > 0 ? q.pays : act_pays(c, hover), true)
		if q.show == 0 || show_over(c) do return
		r := STAGE_RECT
		box(r.x, r.y, r.width, r.height, STEEL_DARK)
		pic(.Acts, q.show - 1, r.x + r.width / 2 - 8, r.y + 4 - math.abs(math.sin(g.time * 4)) * 3)
		box(r.x + 2, r.y + r.height - 5, r.width - 4, 3, NIGHT)
		box(r.x + 2, r.y + r.height - 5, math.ceil((r.width - 4) * (1 - q.left / SHOW_SECS)), 3, GOLD)
	case .Clinic:
		box(PANEL.x + 6, PANEL.y + 20, 90, 50, STEEL_DARK)
		if g.ct.glad.left > 0 && g.ct.glad.kind > 0 {
			for i in 0 ..< 3 do heart(PANEL.x + 14 + f32(i) * 9, PANEL.y + 24 + math.sin(g.time * 5 + f32(i)) * 2, PINK)
		}
		for p, i in q.sick do if p.kind > 0 {
			if i == 0 {
				shake := g.ct.sour > 0 ? math.round(math.sin(g.time * 50) * 2) : 0
				draw_patient(g, p, PANEL.x + 28 + shake, PANEL.y + 67, 2, 0)
				price_o(PANEL.x + 74, PANEL.y + 25, cure_pays(c, p), true)
			} else do draw_patient(g, p, PANEL.x + 52 + f32(i) * 13, PANEL.y + 67, 1, i)
		}
	case .Vault: for b, i in q.safes {
		r := ship_rect(i)
		box(r.x, r.y, r.width, r.height, STEEL_DARK)
		box(r.x + 2, r.y + 2, 12, 12, NIGHT)
		box(r.x + 3, r.y + 3, 10, 10, b.term > 0 ? STEEL_LIGHT : STEEL)
		box(r.x + 6, r.y + 6, 4, 4, b.term > 0 ? GOLD : NIGHT)
		if b.term == 0 || safe_open(b) do continue
		u := 1 - b.left / (TERMS[b.term - 1].mins * 60)
		crubel(r.x + 20, r.y + 5)
		digits(money(b.sum), r.x + 30, r.y + 6, CREAM)
		box(r.x + 56, r.y + 6, 60, 4, NIGHT)
		box(r.x + 57, r.y + 7, math.ceil(58 * u), 2, GREEN)
		digits(money(b.gain), r.x + 122, r.y + 6, GREEN)
		clock(r.x + 152, r.y + 4)
		digits(fmt.tprintf("%d", int(math.ceil(b.left / 60))), r.x + 164, r.y + 6, CREAM)
	}
	case .Tower: for v, i in q.floors {
		x := PANEL.x + 6 + f32(i) * 13
		box(x, PANEL.y + 21, 12, 21, NIGHT)
		COLORS := [4]rl.Color{STEEL_DARK, {79, 143, 186, 255}, {70, 130, 50, 255}, {162, 62, 140, 255}}
		box(x + 1, PANEL.y + 22, 10, 19, COLORS[v])
		if v > 0 do for w in 0 ..< 4 do box(x + 3 + f32(w % 2) * 4, PANEL.y + 25 + f32(w / 2) * 7, 2, 4, goom.mix(COLORS[v], WHITE, .6))
	}
	}
}

uptown_look :: proc(said: ^City_Said, p: goom.Part) {
	g := said.g
	s := &g.farm.space
	c := &s.city
	q := &c.top
	r := p.r
	#partial switch g.spot {
	case .Theatre:
		if p.tag == TAG_BOX {
			press_plate(r, p.hot, true)
			price_o(r.x + r.width / 2, r.y + 10, q.pays, true)
			return
		}
		a := q.bill[p.tag] - 1
		can := s.crubels >= ACTS[a].fee
		press_plate(r, p.hot, can)
		pic(.Acts, a, r.x + 5, r.y + 5)
		price_o(r.x + 40, r.y + 10, ACTS[a].fee, can)
		if p.hot do said.says = ACTS[a].name
	case .Clinic:
		press_plate(r, p.hot, q.sick[0].kind > 0)
		pic(.Cures, p.tag, r.x + 6, r.y + 3)
		if p.hot do said.says = CURES[p.tag]
	case .Vault:
		if p.tag >= TAG_BACK {
			b := q.safes[p.tag - TAG_BACK]
			press_plate(r, p.hot, true)
			price_o(r.x + r.width / 2, r.y + 5, b.sum + b.gain, true)
			return
		}
		term := p.tag % 10
		sum, gain := safe_takes(s, term)
		press_plate(r, p.hot, sum >= SAFE_LEAST)
		digits_o(fmt.tprintf("%d", int(TERMS[term].mins)), r.x + 10, r.y + 5, CREAM)
		clock(r.x + 18, r.y + 3)
		digits_o(money(gain), r.x + 41, r.y + 5, GREEN)
		if p.hot && sum >= SAFE_LEAST do said.says = fmt.tprintf("Puts away %s", money(sum))
	case .Embassy:
		l := q.friends[p.tag]
		more := l < len(GIFTS)
		can := more && s.crubels >= GIFTS[min(l, len(GIFTS) - 1)]
		press_plate(r, p.hot, can)
		glad := g.ct.glad.left > 0 && g.ct.glad.kind == p.tag + 1
		alien(p.tag + 1, glad || !more ? 2 : blinks(g.time, p.tag * 2), r.x + 15, r.y + 6 - (glad ? math.abs(math.sin(g.time * 9)) * 4 : 0))
		for i in 0 ..< len(GIFTS) do heart(r.x + 5 + f32(i) * 7, r.y + 26, i < l ? PINK : NIGHT)
		if more do price_o(r.x + r.width / 2, r.y + 38, GIFTS[l], s.crubels >= GIFTS[l])
		CARES := [KINDS]string{"Hotel, theatre earn more", "Diner, clinic earn more", "Docks, vault earn more", "Museum, tower earn more"}
		if p.hot do said.says = CARES[p.tag]
	case .Tower:
		if p.tag == TAG_BOX {
			press_plate(r, p.hot, q.rent >= 1)
			price_o(r.x + r.width / 2, r.y + 5, int(q.rent), true)
			digits_o(money(int(math.round(rent_pays(c) * 60))), r.x + r.width / 2 - 6, r.y + 14, GREEN)
			clock(r.x + r.width / 2 + 5, r.y + 12)
			return
		}
		cost, _ := floor_price(c)
		press_plate(r, p.hot, s.crubels >= cost)
		pic(.Floors, p.tag, r.x + 14, r.y + 3)
		price_o(r.x + r.width / 2, r.y + 14, cost, s.crubels >= cost)
		if p.hot do said.says = FLOOR_SAYS[Floor(p.tag)]
	}
}
