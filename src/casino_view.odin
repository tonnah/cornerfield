// Drawing the casino: its dome on the planet, the room, and the three tables from above.
package cornerfield

import "core:fmt"
import "core:math"
import goom "../../goomengine/goom"
import rl "vendor:raylib"

BACK :: 52 // of Pic.Playing
CHIP_COLORS := [4]rl.Color{{199, 207, 204, 255}, {207, 87, 60, 255}, {79, 143, 186, 255}, {232, 193, 112, 255}}

draw_dome :: proc(g: ^Game) {
	s := &g.farm.space
	goom.place("casino", DOME)
	over := goom.point_in(g.input.mouse, DOME) && !on_the_way(g) && g.sp.plan == 0 && !(g.open && goom.point_in(g.input.mouse, PANEL))
	x, y := DOME.x - 2, DOME.y - 1 - (over ? f32(1) : 0)
	pic(.Dome, s.casino.open ? 1 : 0, x, y, over ? rl.WHITE : {230, 230, 240, 255})
	if s.casino.open {
		glow({x + 22, y + 30}, 13, AMBER, .35)
		for a in 0 ..< 14 do if int(g.time * 4) % 3 == a % 3 { // lights that run round it
			v := math.to_radians(f32(8 + a * 12))
			box(x + 21.5 + math.cos(v) * 18, y + 34 - math.sin(v) * 19, 1, 1, WHITE)
		}
	} else if over do price_o(DOME.x + 20, DOME.y + 22, DIG_COST, s.crubels >= DIG_COST)
}

draw_casino :: proc(g: ^Game) {
	switch g.cs.table {
	case 0: draw_room_of_tables(g)
	case:
		pic(.Casino, 1, 0, 0)
		if g.cs.table == int(Table.Roulette) + 1 do draw_wheel(g)
		if g.cs.table == int(Table.Blackjack) + 1 do draw_black(g)
		if g.cs.table == int(Table.Poker) + 1 do draw_poker(g)
	}
}

draw_room_of_tables :: proc(g: ^Game) {
	s := &g.farm.space
	c := &s.casino
	t := g.time
	m := g.input.mouse
	pic(.Casino, 0, 0, 0)
	for x in ([3]f32{54, 120, 186}) do glow({x, 22}, 20, AMBER, .35 + math.sin(t * 1.3 + x) * .05)
	goom.place("door", CASINO_DOOR)
	if goom.point_in(m, CASINO_DOOR) && !on_the_way(g) do box(CASINO_DOOR.x, CASINO_DOOR.y, CASINO_DOOR.width, CASINO_DOOR.height, rl.Fade(ICY, .2))
	if space_waits(s) do crubel(CASINO_DOOR.x + 11, CASINO_DOOR.y + 6 - math.abs(math.sin(t * 2.4)) * 3)
	for k in Table {
		r := table_place(k)
		goom.place(goom.lower_name(k), r)
		own := c.tables[int(k)]
		if own do for q in 0 ..< 3 { // who is there already
			kind := (int(k) * 2 + q) % KINDS + 1
			hop := math.max(math.sin(t * 2.2 + f32(q) * 2 + f32(int(k))) - .8, 0) * 8
			alien(kind, hop > 0 ? 2 : blinks(t, q + int(k) * 3), r.x + 8 + f32(q) * 20, r.y - 9 - hop, left = q == 2)
		}
		over := goom.point_in(m, r) && !on_the_way(g)
		pic(.Tables, int(k) * 2 + int(own), r.x - 1, r.y - 3 - (over ? 1 : 0), over ? rl.WHITE : {225, 225, 235, 255})
		if !over do continue
		name := TABLES[k].name
		wide := goom.txt_w(name) + 14
		x := math.floor(r.x + r.width / 2 - wide / 2)
		plate(x, r.y - 28, wide, own ? 15 : 27)
		goom.txt(name, x + 7, r.y - 25, GOLD)
		if !own do price_o(r.x + r.width / 2, r.y - 11, TABLES[k].cost, s.crubels >= TABLES[k].cost)
	}
}

// Under the room: how it has gone so far. Under a table: the chips, and the way back.
draw_casino_rail :: proc(g: ^Game) {
	c := &g.farm.space.casino
	r := LEDGER
	if g.cs.table > 0 {
		u := goom.ui_draw(&g.menu, table_look, g)
		casino_table(&u, g)
		goom.ui_end(&u)
		return
	}
	plate(r.x, r.y, r.width, r.height)
	pic(.Playing, BACK, r.x + 7, r.y - 3)
	up := c.won >= 0
	for k in 0 ..< 4 do box(r.x + 33 - f32(k), r.y + (up ? 7 + f32(k) : 12 - f32(k)), f32(k) * 2 + 1, 1, up ? GREEN : RED)
	n := money(abs(c.won))
	crubel(r.x + 42, r.y + 6)
	digits(n, r.x + 52, r.y + 7, up ? GREEN : RED)
	for l, i in c.last do if l > 0 do number(l - 1, r.x + 84 + f32(i) * 8, r.y + 5, 8, 9)
}

number :: proc(n: int, x, y, w, h: f32) {
	box(x, y, w, h, n == 0 ? rl.Color{70, 130, 50, 255} : n in REDS ? rl.Color{165, 48, 48, 255} : rl.Color{21, 29, 40, 255})
	s := fmt.tprintf("%d", n)
	digits(s, x + math.ceil((w - digits_w(s)) / 2), y + math.floor((h - 5) / 2), WHITE)
}

// A pile, and what it is worth.
chips :: proc(x, y: f32, n, unit: int, tell := true) {
	if n <= 0 do return
	high := clamp(1 + n / max(unit, 1), 1, 5)
	for k in 0 ..< high {
		c := CHIP_COLORS[k % 4]
		box(x - 4, y - f32(k) * 2 - 1, 8, 3, NIGHT)
		box(x - 3, y - f32(k) * 2 - 1, 6, 2, c)
		box(x - 1, y - f32(k) * 2 - 1, 2, 2, goom.mix(c, WHITE, .6))
	}
	if tell do digits_o(money(n), x, y - f32(high) * 2 - 7, WHITE)
}

// One card on its way from the top right corner, or lying there.
card_at :: proc(c: int, x, y, fly: f32, open := true, dim := false) {
	if fly >= 1 do return
	at := rl.Vector2{x, y} + (rl.Vector2{214, 6} - {x, y}) * fly * fly
	box(at.x + 1, at.y + 2, 17, 23, rl.Fade(NIGHT, .5))
	pic(.Playing, open && fly < .3 ? c : BACK, at.x, at.y, dim ? {120, 120, 130, 255} : rl.WHITE)
}

words :: proc(s: string, cx, y: f32, c: rl.Color) {
	x := math.floor(cx - goom.txt_w(s) / 2)
	for d in ([4]rl.Vector2{{-1, 0}, {1, 0}, {0, -1}, {0, 1}}) do goom.txt(s, x + d.x, y + d.y, NIGHT)
	goom.txt(s, x, y, c)
}

big_alien :: proc(kind, f: int, x, y: f32, tint := rl.WHITE, left := false) {
	goom.pose_begin({x, y}, {}, {2, 2}, 0)
	alien(kind, f, x - 7, y - 15, tint, left)
	goom.pose_end()
}

// ---------------------------------------------------------------- roulette

draw_wheel :: proc(g: ^Game) {
	w, c := &g.cs, &g.farm.space.casino
	at := WHEEL_AT
	rl.DrawCircleV(at + {2, 3}, 40, rl.Fade(NIGHT, .5))
	goom.pose_begin(at, {}, {1, 1}, w.wheel)
	pic(.Wheel, 0, at.x - 40, at.y - 40)
	goom.pose_end()
	if w.spin > 0 || c.last[0] > 0 { // the ball, against the wheel at first and then with it
		n := w.spin > 0 ? w.number : c.last[0] - 1
		slot := 0
		for v, i in WHEEL do if v == n do slot = i
		u := w.spin > 0 ? min(w.spin / (SPIN_SECS - .4), 1) : 1
		a := math.to_radians(w.wheel + f32(slot) * 360 / 37 - 90 - 2160 * (1 - u) * (1 - u))
		r := 35 - 7 * goom.smooth(clamp((u - .7) / .3, 0, 1))
		if u > .75 && u < 1 do r += math.abs(math.sin((u - .75) * 40)) * 4 * (1 - u) * 4
		p := at + {math.cos(a), math.sin(a)} * r
		box(p.x - 2, p.y - 1, 4, 3, NIGHT)
		box(p.x - 1, p.y - 2, 2, 4, NIGHT)
		box(p.x - 1, p.y - 1, 2, 2, WHITE)
	}
	for l, i in c.last do if l > 0 && i < 7 do number(l - 1, 84 + f32(i) * 11, i == 0 ? 16 : 17, 10, i == 0 ? 12 : 10)
	for k in 0 ..< 6 { // who else looks on, from behind
		kind := (k * 3 + 1) % KINDS + 1
		glad := w.glad > 0
		alien(kind, glad ? 2 : blinks(g.time, k), 18 + f32(k) * 22, 127 - (glad ? math.abs(math.sin(g.time * 9 + f32(k))) * 4 : 0), left = k > 3)
	}
	if n := bets_all(g); n > 0 do price_o(114, 102, n, g.farm.space.crubels >= n || w.spin > 0)
}

// ---------------------------------------------------------------- blackjack

draw_black :: proc(g: ^Game) {
	w, b := &g.cs, &g.farm.space.casino.black
	t := g.time
	sad := b.phase == .Done && black_pays(b) > b.bet
	big_alien(3, sad ? 1 : b.phase == .Done && b.said == .Lose ? 2 : blinks(t, 2), 34, 42)
	over := b.phase == .Done || b.phase == .Dealer
	step := min(19, 118 / f32(max(b.bank_n, 1)))
	for k in 0 ..< b.bank_n do card_at(b.bank[k], 64 + f32(k) * step, 16, w.fly[min(8 + k, 15)], k != 1 || over)
	step = min(19, 118 / f32(max(b.you_n, 1)))
	for k in 0 ..< b.you_n do card_at(b.you[k], 64 + f32(k) * step, 76, w.fly[min(k, 7)])
	if b.phase == .None {
		for k in 0 ..< 2 do for y in ([2]f32{16, 76}) do corners({64 + f32(k) * 19, y, 17, 23}, rl.Fade(WHITE, .25))
		return
	}
	if w.fly[1] <= 0 && w.fly[9] <= 0 {
		digits_o(fmt.tprintf("%d", you_have(b)), 54, 85, you_have(b) > 21 ? RED : WHITE)
		if over do digits_o(fmt.tprintf("%d", bank_has(b)), 54, 25, bank_has(b) > 21 ? RED : WHITE)
	}
	chips(210, 92, b.bet, max(b.bet / 3, 1))
	if b.phase != .Done do return
	SAYS := [Verdict]string{.None = "", .Win = "You win", .Lose = you_have(b) > 21 ? "Bust" : "The bank wins", .Push = "Nobody wins", .Natural = "Blackjack!"}
	words(SAYS[b.said], 120, 51, b.said == .Lose ? RED : b.said == .Push ? CREAM : GOLD)
}

// ---------------------------------------------------------------- poker

draw_poker :: proc(g: ^Game) {
	w, p := &g.cs, &g.farm.space.casino.poker
	t := g.time
	SEAT := [2]rl.Vector2{{32, 44}, {208, 44}}
	DIDS := [Did]string{.None = "", .Check = "Check", .Call = "Call", .Bet = "Bet", .Raise = "Raise", .Fold = "Fold"}
	seen := p.kinds[0] > 0 ? p.kinds : [2]int{1, 4}
	for i in 0 ..< 2 {
		at, who := SEAT[i], i + 1
		out := p.phase != .None && p.out[who]
		f := p.phase == .Done ? (p.won[who] ? 2 : 1) : p.phase == .Bet && w.faces[i] > 0 && math.mod(t + f32(i), 3) < 1.6 ? w.faces[i] : blinks(t, i * 4)
		turn := p.phase == .Bet && p.turn == who
		big_alien(seen[i], f, at.x, at.y - (turn ? math.abs(math.sin(t * 6)) * 2 : 0), out ? {110, 110, 130, 255} : rl.WHITE, i == 1)
		if p.phase == .None do continue
		cx := i == 0 ? at.x + 18 : at.x - 53
		if !out do for k in 0 ..< 2 do card_at(p.deck[who * 2 + k], cx + f32(k) * 18, 18, w.fly[who * 2 + k], p.shown, p.shown && !p.won[who])
		if p.did[who] != .None && p.phase == .Bet do words(DIDS[p.did[who]], at.x, 48, p.did[who] == .Fold ? CREAM : p.did[who] == .Raise || p.did[who] == .Bet ? PINK : ICY)
		if p.put[who] > 0 do chips(i == 0 ? at.x + 2 : at.x - 2, 76, p.put[who] * p.unit, p.unit)
	}
	if p.phase == .None {
		for k in 0 ..< 5 do corners({73 + f32(k) * 19, 56, 17, 23}, rl.Fade(WHITE, .25))
		return
	}
	for k in 0 ..< 5 {
		if k < board_n(p) do card_at(p.deck[BOARD_AT + k], 73 + f32(k) * 19, 56, w.fly[6 + k])
		else do corners({73 + f32(k) * 19, 56, 17, 23}, rl.Fade(WHITE, .25))
	}
	for k in 0 ..< 2 do card_at(p.deck[k], 101 + f32(k) * 20, 97, w.fly[k], true, p.out[0])
	chips(120, 50, p.pot * p.unit, p.unit * 3)
	if p.put[0] > 0 && p.phase == .Bet do chips(86, 112, p.put[0] * p.unit, p.unit)
	if p.phase != .Done do return
	if !p.shown {
		words(p.won[0] ? "They fold" : "You fold", 120, 84, p.won[0] ? GOLD : CREAM)
		return
	}
	best := 0
	for won, i in p.won do if won do best = i
	h := seven(p, best)
	words(HAND_NAMES[hand_worth(h[:]) >> 20], 120, 84, p.won[0] ? GOLD : RED)
}

// ---------------------------------------------------------------- what can be clicked at a table

word_button :: proc(p: goom.Part, says: string, can: bool, cost := 0) {
	r := p.r
	press_plate(r, p.hot, can)
	c := p.hot && can ? NIGHT : can ? WHITE : STEEL_LIGHT
	if cost <= 0 {
		goom.txt(says, r.x + math.floor((r.width - goom.txt_w(says)) / 2), r.y + 4, c)
		return
	}
	n := money(cost)
	x := r.x + math.floor((r.width - goom.txt_w(says) - 4 - digits_w(n)) / 2)
	goom.txt(says, x, r.y + 4, c)
	digits_o(n, x + goom.txt_w(says) + 4 + digits_w(n) / 2, r.y + 6, can ? GOLD : RED)
}

table_look :: proc(p: goom.Part, data: rawptr) {
	g := (^Game)(data)
	if p.kind != .Button do return
	s := &g.farm.space
	c, w := &s.casino, &g.cs
	r := p.r
	k := Table(w.table - 1)
	if p.tag == TAG_LEAVE {
		press_plate(r, p.hot, w.spin <= 0)
		x, y := r.x + 7, r.y + 8 // an arrow
		col := p.hot ? NIGHT : WHITE
		for q in 0 ..< 4 do box(x + f32(q), y - f32(q), 1, f32(q) * 2 + 1, col)
		box(x + 4, y - 1, 7, 3, col)
		return
	}
	if p.tag >= TAG_CHIP {
		i := p.tag - TAG_CHIP
		held := w.chip == i
		n := chip_worth(s, k, i)
		press_plate(r, p.hot || held, true)
		at := rl.Vector2{r.x + 12.5, r.y + (held ? 7 : 8)}
		rl.DrawCircleV(at, 7, NIGHT)
		rl.DrawCircleV(at, 6, CHIP_COLORS[i])
		for q in 0 ..< 4 {
			v := f32(q) * math.PI / 2 + .8
			box(at.x + math.cos(v) * 5 - 1, at.y + math.sin(v) * 5 - 1, 2, 2, WHITE)
		}
		digits_o(money(n), at.x + .5, at.y - 2, s.crubels >= n ? WHITE : RED)
		return
	}
	switch k {
	case .Roulette:
		switch p.tag {
		case 100: word_button(p, "Clear", w.spin <= 0 && bets_all(g) > 0)
		case 101: word_button(p, "Spin", w.spin <= 0 && bets_all(g) > 0 && s.crubels >= bets_all(g))
		case: draw_bet(g, p.tag, r, p.hot)
		}
	case .Blackjack:
		switch p.tag {
		case 0: word_button(p, "Deal", s.crubels >= stake(g), stake(g))
		case 1: word_button(p, "Hit", true)
		case 2: word_button(p, "Stand", true)
		case 3: word_button(p, "Double", s.crubels >= c.black.bet)
		}
	case .Poker:
		q := &c.poker
		owes := poker_owes(q, 0)
		switch p.tag {
		case 0: word_button(p, "Deal", s.crubels >= stake(g) * MOST_UNITS, stake(g))
		case 1: word_button(p, "Fold", true)
		case 2: word_button(p, owes > 0 ? "Call" : "Check", s.crubels >= owes * q.unit, owes * q.unit)
		case 3:
			n := (owes + poker_unit(q)) * q.unit
			word_button(p, q.bet > 0 ? "Raise" : "Bet", s.crubels >= n, n)
		}
	}
}

draw_bet :: proc(g: ^Game, i: int, r: rl.Rectangle, hot: bool) {
	w, c := &g.cs, &g.farm.space.casino
	box(r.x, r.y, r.width + 1, r.height + 1, {150, 180, 140, 255})
	in_ := rl.Rectangle{r.x + 1, r.y + 1, r.width - 1, r.height - 1}
	DARK :: rl.Color{25, 51, 45, 255}
	if i <= 36 do number(i, in_.x, in_.y, in_.width, in_.height)
	else {
		box(in_.x, in_.y, in_.width, in_.height, i == 45 ? rl.Color{165, 48, 48, 255} : i == 46 ? rl.Color{21, 29, 40, 255} : DARK)
		cx, cy := r.x + r.width / 2, r.y + r.height / 2
		switch i {
		case 37 ..= 39, 43, 48:
			a, b := (i - 37) * 12 + 1, (i - 37) * 12 + 12
			if i == 43 do a, b = 1, 18
			if i == 48 do a, b = 19, 36
			sa, sb := fmt.tprintf("%d", a), fmt.tprintf("%d", b)
			x := math.floor(cx - (digits_w(sa) + digits_w(sb) + 4) / 2) + (i < 40 ? f32(1) : 0)
			digits(sa, x, cy - 2, WHITE)
			box(x + digits_w(sa) + 1, cy, 2, 1, WHITE)
			digits(sb, x + digits_w(sa) + 4, cy - 2, WHITE)
		case 40 ..= 42: // the row
			for q in 0 ..< 3 do box(cx - 3 + f32(q) * 3, cy, 2, 1, WHITE)
		case 44: // pairs of pips, or one too many
			for q in 0 ..< 4 do box(cx - 3 + f32(q % 2) * 4, cy - 3 + f32(q / 2) * 4, 2, 2, WHITE)
		case 47:
			for q in 0 ..< 3 do box(cx - 3 + f32(q % 2) * 4, cy - 3 + f32(q / 2) * 4, 2, 2, WHITE)
		}
	}
	came := w.spin <= 0 && c.last[0] > 0 && bet_wins(i, c.last[0] - 1) && i <= 36
	if came && int(g.time * 4) % 2 == 0 do corners(r, GOLD)
	n := w.bets[i]
	if hot { // which numbers it is for
		for q in 0 ..= 36 do if q == i || i > 36 && bet_wins(i, q) do corners(bet_rect(q), WHITE)
		if i > 36 do corners(r, WHITE)
	}
	if n > 0 {
		x, y := r.x + r.width / 2, r.y + r.height / 2 + 2
		big := 0
		for q in 0 ..< len(CHIPS) do if n >= chip_worth(&g.farm.space, .Roulette, q) do big = q
		rl.DrawCircleV({x, y - 1}, 4.5, NIGHT)
		rl.DrawCircleV({x, y - 1}, 3.5, CHIP_COLORS[big])
		box(x - 1, y - 2, 2, 2, WHITE)
	}
	if hot && n > 0 do price_o(120, 116, n, true)
}
