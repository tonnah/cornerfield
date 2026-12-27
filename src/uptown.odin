// The city's second street, a tram ride away: a theatre, a clinic, a vault, the embassy and a tower that grows floor by floor.
// It runs on the same rules as the first one (city.odin): owned, up to three times better, and what waits is taken with a click.
package cornerfield

import "core:fmt"
import "core:math/rand"
import goom "../../goomengine/goom"
import rl "vendor:raylib"

// ---------------------------------------------------------------- numbers to balance with (crubels)

TRAM_COST :: 150_000
UPTOWN_UPS := [SPOT_STEPS]f32{.6, 1.2, 2.2} // times what the building cost

SEATS, BILL :: 8, 3
SHOW_SECS :: 4 * 60
SEAT_PAYS :: 2400
BORED :: .3 // of that, from who did not care for it
STAGE := [SPOT_STEPS + 1]f32{1, 1.4, 1.9, 2.5}
Act :: struct {
	name:  string,
	loved: [2]int, // by these kinds of alien, counted from 0
	fee:   int,
}
ACTS := [6]Act {
	{"Fire eater", {0, 1}, 2000},
	{"Drums", {0, 2}, 1500},
	{"Acrobat", {0, 3}, 3000},
	{"Opera", {1, 2}, 4000},
	{"Bubbles", {1, 3}, 1000},
	{"Magician", {2, 3}, 2500},
}

ILLS :: 6 // each has its own cure
CURES := [ILLS]string{"Ointment", "Blanket", "Sugar", "Pillow", "Needle", "Hot tea"} // for spots, shivers, hiccups, dizziness, swelling, green faces
WAITING :: 3
CURE_PAYS :: 2600
WRONG_CURE :: .5 // of what is left, each time; and the third time they leave
ILL_LEAST, ILL_MOST :: 25, 60
NURSES := [SPOT_STEPS + 1]f32{1, 1.4, 1.9, 2.5}

SAFES :: 3
Term :: struct {
	mins, gives: f32,
}
TERMS := [3]Term{{15, .04}, {45, .14}, {120, .42}}
SAFE_HOLDS := [SPOT_STEPS + 1]int{100_000, 200_000, 400_000, 800_000}
SAFE_LEAST :: 1000

GIFTS := [5]int{50_000, 90_000, 160_000, 280_000, 480_000}
FRIEND_GIVES := [SPOT_STEPS + 1]f32{.05, .06, .08, .1} // each gift, for what that kind cares for

FLOORS :: 10
Floor :: enum {
	Flats, // rent
	Garden, // the whole city earns more
	Studio, // more of them hear of the city, and come sooner
}
FLOOR_SAYS := [Floor]string{.Flats = "Flats pay rent", .Garden = "City earns 4% more", .Studio = "Aliens come sooner"}
FLOOR_FIRST, FLOOR_DEARER :: 90_000, 1.27
FLAT_PAYS :: 9 // a second
GARDEN_GIVES :: .04
STUDIO_GIVES :: .08
RENTS := [SPOT_STEPS + 1]f32{1, 1.4, 1.9, 2.5}

// ---------------------------------------------------------------- places

TRAM_CITY :: rl.Rectangle{214, 120, 22, 25}
TRAM_UPTOWN :: rl.Rectangle{5, 120, 22, 25}

act_rect :: proc(i: int) -> rl.Rectangle {return {PANEL.x + 6 + f32(i) * 62, PANEL.y + 43, 60, 27}}
STAGE_RECT :: rl.Rectangle{PANEL.x + 6, PANEL.y + 43, 184, 27}
cure_rect :: proc(i: int) -> rl.Rectangle {return {PANEL.x + 100 + f32(i % 3) * 30, PANEL.y + 20 + f32(i / 3) * 26, 29, 24}}
gift_rect :: proc(i: int) -> rl.Rectangle {return {PANEL.x + 6 + f32(i) * 46.5, PANEL.y + 20, 45, 50}}
floor_rect :: proc(i: int) -> rl.Rectangle {return {PANEL.x + 6 + f32(i) * 62, PANEL.y + 46, 60, 24}}
RENT_RECT :: rl.Rectangle{PANEL.x + 143, PANEL.y + 20, 46, 23}

// ---------------------------------------------------------------- state, kept in City

Patient :: struct {
	kind:  int, // counted from 1; 0: nobody
	ill:   int,
	wrong: int, // cures tried
}
Safe :: struct {
	term: int, // counted from 1; 0: empty
	left: f32,
	sum:  int,
	gain: int,
}
Uptown :: struct {
	tram:    bool,
	crowd:   [SEATS]int, // kinds, counted from 1
	bill:    [BILL]int, // acts, counted from 1
	show:    int, // the act on stage, counted from 1; 0: none
	left:    f32,
	pays:    int,
	sick:    [WAITING]Patient,
	sick_in: f32,
	safes:   [SAFES]Safe,
	friends: [KINDS]int, // gifts so far
	floors:  [FLOORS]int, // of Floor, counted from 1
	rent:    f32,
}

// ---------------------------------------------------------------- what things come to

street :: proc(k: Spot) -> At {return k < .Theatre ? .City : .Uptown}
in_city :: proc(g: ^Game) -> bool {return g.at == .City || g.at == .Uptown}

floors_of :: proc(c: ^City, k: Floor) -> (n: int) {
	for v in c.top.floors do n += int(v == int(k) + 1)
	return
}
floors_n :: proc(c: ^City) -> (n: int) {
	for v in c.top.floors do n += int(v > 0)
	return
}
floor_price :: proc(c: ^City) -> (int, bool) {
	n := floors_n(c)
	v := f32(FLOOR_FIRST)
	for _ in 0 ..< n do v *= FLOOR_DEARER
	return tidy(v), n < FLOORS
}
// Every kind cares for two buildings: the ones that stand at the same place in both streets.
friend_gives :: proc(c: ^City, k: Spot) -> f32 {
	KIND_OF := [Spot]int{.Hotel = 0, .Diner = 1, .Docks = 2, .Museum = 3, .Bazaar = -1, .Theatre = 0, .Clinic = 1, .Vault = 2, .Embassy = -1, .Tower = 3}
	who := KIND_OF[k]
	return who < 0 ? 1 : 1 + FRIEND_GIVES[spot_level(c, .Embassy)] * f32(c.top.friends[who])
}
sooner :: proc(c: ^City) -> f32 {return 1 + STUDIO_GIVES * f32(floors_of(c, .Studio))}

act_loved :: proc(act, kind: int) -> bool {return ACTS[act].loved[0] == kind - 1 || ACTS[act].loved[1] == kind - 1}
act_pays :: proc(c: ^City, act: int) -> int {
	v: f32
	for q in c.top.crowd do if q > 0 do v += act_loved(act, q) ? 1 : BORED
	return tidy(v * SEAT_PAYS * STAGE[spot_level(c, .Theatre)] * fame(c) * tips(c) * friend_gives(c, .Theatre))
}
show_over :: proc(c: ^City) -> bool {return c.top.show > 0 && c.top.left <= 0}
cure_pays :: proc(c: ^City, p: Patient) -> int {
	v := f32(CURE_PAYS) * NURSES[spot_level(c, .Clinic)] * fame(c) * tips(c) * friend_gives(c, .Clinic)
	for _ in 0 ..< p.wrong do v *= WRONG_CURE
	return tidy(v)
}
safe_open :: proc(q: Safe) -> bool {return q.term > 0 && q.left <= 0}
// What would go in now, and what it would grow by.
safe_takes :: proc(s: ^Space, term: int) -> (sum, gain: int) {
	sum = min(s.crubels, SAFE_HOLDS[spot_level(&s.city, .Vault)])
	return sum, int(f32(sum) * TERMS[term].gives * friend_gives(&s.city, .Vault))
}
rent_pays :: proc(c: ^City) -> f32 {return FLAT_PAYS * f32(floors_of(c, .Flats)) * RENTS[spot_level(c, .Tower)] * fame(c) * friend_gives(c, .Tower)}

uptown_waits :: proc(c: ^City, k: Spot) -> bool {
	#partial switch k {
	case .Theatre: return show_over(c)
	case .Vault:    for q in c.top.safes do if safe_open(q) do return true
	case .Tower:   return c.top.rent > 0 && c.top.rent >= rent_pays(c) * STORE_SECS * .99
	}
	return false
}
uptown_asks :: proc(c: ^City, k: Spot) -> bool {
	#partial switch k {
	case .Theatre: return c.top.show == 0
	case .Clinic:  return c.top.sick[0].kind > 0
	}
	return false
}

// ---------------------------------------------------------------- going on by itself

uptown_step :: proc(c: ^City, dt: f32) {
	q := &c.top
	if c.owned[int(Spot.Theatre)] {
		if q.show > 0 do q.left = max(q.left - dt, 0)
		if q.crowd[0] == 0 do next_night(c)
	}
	if c.owned[int(Spot.Clinic)] && q.sick[WAITING - 1].kind == 0 {
		q.sick_in -= dt * sooner(c)
		if q.sick_in <= 0 {
			q.sick_in = between_secs(ILL_LEAST, ILL_MOST)
			for &p in q.sick do if p.kind == 0 {
				p = {kind = 1 + rand.int_max(KINDS), ill = rand.int_max(ILLS)}
				break
			}
		}
	}
	for &b in q.safes do if b.term > 0 do b.left = max(b.left - dt, 0)
	if c.owned[int(Spot.Tower)] do q.rent = max(q.rent, min(q.rent + rent_pays(c) * dt, rent_pays(c) * STORE_SECS))
}

// Other people in the seats, and three others who would like to go on. Most of a crowd is of one or two kinds.
next_night :: proc(c: ^City) {
	q := &c.top
	q.show, q.left, q.pays = 0, 0, 0
	a, b := 1 + rand.int_max(KINDS), 1 + rand.int_max(KINDS)
	for &k in q.crowd do k = rand.float32() < .65 ? rand.float32() < .5 ? a : b : 1 + rand.int_max(KINDS)
	for i in 0 ..< BILL do for again := true; again; {
		q.bill[i] = 1 + rand.int_max(len(ACTS))
		again = false
		for j in 0 ..< i do again ||= q.bill[j] == q.bill[i]
	}
}

uptown_mend :: proc(c: ^City) {
	q := &c.top
	if !q.tram do for k in Spot do if street(k) == .Uptown do c.owned[int(k)] = false
	for k in Spot do if street(k) == .Uptown && !c.owned[int(k)] do c.up[int(k)] = 0
	bad := q.show < 0 || q.show > len(ACTS)
	for k in q.crowd do bad ||= k < 1 || k > KINDS
	for a in q.bill do bad ||= a < 1 || a > len(ACTS)
	if bad do q.crowd, q.show = {}, 0
	q.left, q.pays = clamp(q.left, 0, SHOW_SECS), clamp(q.pays, 0, 1e7)
	for &p in q.sick do if p.kind < 1 || p.kind > KINDS || p.ill < 0 || p.ill >= ILLS || p.wrong < 0 || p.wrong > 2 do p = {}
	for k in 1 ..< WAITING do for j := k; j > 0 && q.sick[j - 1].kind == 0; j -= 1 do q.sick[j - 1], q.sick[j] = q.sick[j], {}
	for &b in q.safes {
		if b.term < 1 || b.term > len(TERMS) do b = {}
		b.left = clamp(b.left, 0, TERMS[max(b.term, 1) - 1].mins * 60)
		b.sum, b.gain = clamp(b.sum, 0, SAFE_HOLDS[SPOT_STEPS]), clamp(b.gain, 0, SAFE_HOLDS[SPOT_STEPS])
	}
	for &l in q.friends do l = clamp(l, 0, len(GIFTS))
	n := 0 // no floor hangs in the air
	for v in q.floors do if v >= 1 && v <= len(Floor) {
		q.floors[n] = v
		n += 1
	}
	for i in n ..< FLOORS do q.floors[i] = 0
	q.rent = clamp(q.rent, 0, 1e7)
}

// ---------------------------------------------------------------- the hand

uptown_collect :: proc(g: ^Game, k: Spot) -> bool {
	s := &g.farm.space
	c := &s.city
	q := &c.top
	#partial switch k {
	case .Theatre:
		if !show_over(c) do return false
		n := q.pays
		next_night(c)
		earn(g, k, n)
		say(g, .Good, 1.2)
		return true
	case .Vault:
		took := false
		for &b in q.safes do if safe_open(b) {
			n := b.sum + b.gain
			b = {}
			earn(g, k, n)
			say(g, .Coin, .7)
			took = true
		}
		return took
	case .Tower:
		n := int(q.rent)
		if n < 1 do return false
		q.rent -= f32(n)
		earn(g, k, n)
		say(g, .Coin)
		return true
	}
	return false
}

uptown_bought :: proc(c: ^City, k: Spot) {
	#partial switch k {
	case .Theatre: next_night(c)
	case .Clinic:  c.top.sick_in = 3
	}
}

// Tags: 0.. for what the building has, TAG_BACK.. for a safe that is open, TAG_BOX for a till.
uptown_panel :: proc(u: ^goom.Ui, g: ^Game) {
	s := &g.farm.space
	c := &s.city
	q := &c.top
	#partial switch g.spot {
	case .Theatre:
		if q.show > 0 {
			if show_over(c) && goom.ui_button(u, STAGE_RECT, "Bow", tag = TAG_BOX) do uptown_collect(g, .Theatre)
			return
		}
		for a, i in q.bill do if a > 0 && goom.ui_button(u, act_rect(i), "", id = fmt.tprintf("act%d", i), tag = i) && spend(g, ACTS[a - 1].fee) {
			q.show, q.left, q.pays = a, SHOW_SECS, act_pays(c, a - 1)
			say(g, .Bell, .8)
			return
		}
	case .Clinic: for i in 0 ..< ILLS do if goom.ui_button(u, cure_rect(i), "", id = fmt.tprintf("cure%d", i), tag = i) do cure(g, i)
	case .Vault:
		for b, i in q.safes {
			if b.term == 0 {
				for j in 0 ..< len(TERMS) do if goom.ui_button(u, trip_rect(i, j), "", id = fmt.tprintf("term%d%d", i, j), tag = i * 10 + j) {
					sum, gain := safe_takes(s, j)
					if sum < SAFE_LEAST {
						say(g, .No)
						continue
					}
					if !spend(g, sum) do continue
					q.safes[i] = {j + 1, TERMS[j].mins * 60, sum, gain}
					say(g, .Coin, .6)
				}
			} else if safe_open(b) && goom.ui_button(u, ship_rect(i), "", id = fmt.tprintf("safe%d", i), tag = TAG_BACK + i) do uptown_collect(g, .Vault)
		}
	case .Embassy:
		for l, i in q.friends do if goom.ui_button(u, gift_rect(i), "", id = fmt.tprintf("gift%d", i), tag = i) && l < len(GIFTS) && spend(g, GIFTS[l]) {
			q.friends[i] += 1
			g.ct.glad = {i + 1, 1.5}
			say(g, .Good, 1 + f32(l) * .06)
		}
	case .Tower:
		if goom.ui_button(u, RENT_RECT, "Rent", tag = TAG_BOX) && !uptown_collect(g, .Tower) do say(g, .No)
		cost, more := floor_price(c)
		if more do for k in Floor do if goom.ui_button(u, floor_rect(int(k)), "", id = fmt.tprintf("floor%d", int(k)), tag = int(k)) && spend(g, cost) {
			n := floors_n(c)
			q.floors[n] = int(k) + 1
			g.ct.pop[int(Spot.Tower)] = 1
			say(g, .Build)
			r := spot_place(.Tower)
			goom.burst(&g.fx, {r.x + r.width / 2, TOWER_FEET - f32(n) * FLOOR_TALL}, 20, 70, rl.Color{199, 207, 204, 255}, {16, 4})
			return
		}
	}
}

// Whoever is first in the waiting room gets that.
cure :: proc(g: ^Game, with: int) {
	c := &g.farm.space.city
	q := &c.top
	p := &q.sick[0]
	if p.kind == 0 {
		say(g, .No)
		return
	}
	g.dirty = true
	if p.ill == with {
		g.ct.glad = {p.kind, 1.5}
		earn(g, .Clinic, cure_pays(c, p^))
		say(g, .Good, 1.15)
	} else {
		p.wrong += 1
		g.ct.sour = .5
		say(g, .Bad, 1.2)
		if p.wrong < 3 do return
	}
	for k in 0 ..< WAITING - 1 do q.sick[k] = q.sick[k + 1]
	q.sick[WAITING - 1] = {}
}
