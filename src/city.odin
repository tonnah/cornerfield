// The city over the planet, up a lift: a hotel whose rooms aliens book, a diner that wants the harvest, ships to send out,
// a museum for what they find and a trader to haggle with. Paid in crubels, like all of space. No raylib calls here either.
package cornerfield

import "core:fmt"
import "core:math"
import "core:math/rand"
import goom "../../goomengine/goom"
import rl "vendor:raylib"

// ---------------------------------------------------------------- numbers to balance with (crubels)

Spot :: enum {
	Hotel,
	Diner,
	Docks,
	Museum,
	Bazaar,
	Theatre, // from here on in the other street: uptown.odin
	Clinic,
	Vault,
	Embassy,
	Tower,
}
Spot_Info :: struct {
	name, says: string,
	cost:       int,
	better:     string, // what its upgrade is
}
SPOTS_IN_CITY := [Spot]Spot_Info {
	.Hotel  = {"Hotel", "Aliens book in for the night", 8000, "Beds: guests pay more"},
	.Diner  = {"Diner", "Cooks what you harvest below", 15000, "Kitchen: dishes pay more"},
	.Docks  = {"Docks", "Ships go out and bring things back", 40000, "More ships and room"},
	.Museum = {"Museum", "Every find makes the city richer", 60000, "Lights: visitors give more"},
	.Bazaar = {"Bazaar", "Somebody always has something", 100000, "Tea: they stay longer"},
	.Theatre = {"Theatre", "Read the crowd, pick the act", 200000, "Stage: seats pay more"},
	.Clinic  = {"Clinic", "Every ill has one cure", 280000, "Nurses: cures pay more"},
	.Vault    = {"Vault", "What lies here grows", 380000, "Safes: they hold more"},
	.Embassy = {"Embassy", "Gifts make friends", 480000, "Manners: friends give more"},
	.Tower   = {"Tower", "Floor by floor", 600000, "Lifts: flats pay more"},
}
SPOT_STEPS :: 3
SPOT_UPS := [SPOT_STEPS]f32{.75, 2, 5} // times what it cost

// What a guest needs to breathe, or not to melt. Each kind of alien is at home in one of them.
Climate :: enum {
	Hot,
	Wet,
	Dark,
	Light, // no weight at all
}
ROOMS, QUEUE :: 8, 4
ROOM_PRICES := [ROOMS]int{0, 0, 4000, 7000, 13000, 25000, 45000, 80000}
room_climate :: proc(i: int) -> Climate {return Climate(i % len(Climate))}
NIGHT_SECS :: 60
NIGHT_PAYS :: 350
WRONG_ROOM :: .4 // of the price, in a room where they can hardly breathe
VIP_ONE_IN, VIP_PAYS :: 9, 3
GUEST_LEAST, GUEST_MOST :: 15, 40 // seconds between two saucers
BEDS := [SPOT_STEPS + 1]f32{1, 1.6, 2.4, 3.6}
HEARD_OF_IT :: .75 // of the guests know there is a room for them

ORDERS :: 3
ORDER_PAYS :: .6 // times what the crops sold for, on top of that
ORDER_LEAST, ORDER_MOST :: 20, 60
KITCHEN := [SPOT_STEPS + 1]f32{1, 1.4, 1.9, 2.5}

SHIPS :: 3
Trip :: struct {
	name:      string,
	mins:      f32,
	cost, pays: int,
	finds:     f32, // the chance of one
}
TRIPS := [3]Trip {
	{"Asteroids", 5, 400, 3200, .15}, //
	{"A comet", 20, 2000, 14000, .4},
	{"The dark star", 60, 8000, 50000, .85},
}
HOLDS_MORE := [SPOT_STEPS + 1]f32{1, 1.3, 1.7, 2.2}
ships :: proc(c: ^City) -> int {return min(1 + c.up[int(Spot.Docks)], SHIPS)}

FINDS := [12]string {
	"Singing stone", "Frozen flame", "Moon tooth", "Glass beetle", "Robot's hand", "Tiny black hole", //
	"Star map", "Left shoe", "Ghost fern", "Music box", "Golden egg", "Crown of dust",
}
FIND_GIVES :: .06 // of everything the city earns, each
FIND_AGAIN :: 4000 // for one the museum has already
STAR_FINDS :: .2 // of the falling stars
BOX_PAYS :: 1.6 // a second, for each find on show
LIGHTS := [SPOT_STEPS + 1]f32{1, 1.6, 2.4, 3.5}

Ware :: enum {
	Grow, // for a while everything on the planet grows twice as fast
	Sell, // harvests bring half as much again
	Tips, // so do guests and dishes
	Find, // for the museum
}
WARES := [Ware]struct {
	name, says: string,
	worth:      f32, // times what the best crop sells for
} {
	.Grow = {"Bottled summer", "Crops grow twice as fast", 14},
	.Sell = {"Silver tongue", "Crops sell for half more", 16},
	.Tips = {"Good manners", "City pays half more", 12},
	.Find = {"An old thing", "The museum lacks this one", 30},
}
WARE_SECS :: 10 * 60
HAGGLE_OFF :: .82
TRADER_LEAST, TRADER_MOST :: 90, 200
KINDS :: 4 // of aliens

// ---------------------------------------------------------------- places (art/city.py draws them there)

DECK :: 122 // the feet of the buildings
SPOT_X := [Spot][2]f32{.Hotel = {4, 60}, .Diner = {65, 42}, .Docks = {108, 42}, .Museum = {151, 42}, .Bazaar = {194, 42}, .Embassy = {5, 42}, .Theatre = {50, 56}, .Tower = {110, 32}, .Clinic = {146, 42}, .Vault = {191, 42}} // left, width
SPOT_TALL := [Spot]f32{.Hotel = 92, .Diner = 44, .Docks = 74, .Museum = 54, .Bazaar = 42, .Embassy = 56, .Theatre = 60, .Tower = 40, .Clinic = 46, .Vault = 48}
spot_place :: proc(k: Spot) -> rl.Rectangle {return {SPOT_X[k][0], DECK - SPOT_TALL[k], SPOT_X[k][1], SPOT_TALL[k]}}
LIFT_CITY :: rl.Rectangle{109, 121, 22, 24}
LIFT_SPACE :: rl.Rectangle{109, 34, 22, 52} // its foot, and the cable going up

CITY_BUY :: rl.Rectangle{PANEL.x + 66, PANEL.y + 43, 66, 20}
CITY_UP :: rl.Rectangle{PANEL.x + 144, PANEL.y + 4, 46, 13}
guest_rect :: proc(i: int) -> rl.Rectangle {return {PANEL.x + 6 + f32(i) * 17, PANEL.y + 20, 16, 19}}
room_rect :: proc(i: int) -> rl.Rectangle {return {PANEL.x + 78 + f32(i % 4) * 28.5, PANEL.y + 19 + f32(i / 4) * 26, 27, 25}}
order_rect :: proc(i: int) -> rl.Rectangle {return {PANEL.x + 6 + f32(i) * 62, PANEL.y + 20, 60, 49}}
skip_rect :: proc(i: int) -> rl.Rectangle {
	r := order_rect(i)
	return {r.x + r.width - 10, r.y + 1, 9, 9}
}
ship_rect :: proc(i: int) -> rl.Rectangle {return {PANEL.x + 6, PANEL.y + 19 + f32(i) * 17, 185, 16}}
trip_rect :: proc(ship, k: int) -> rl.Rectangle {return {PANEL.x + 24 + f32(k) * 56, PANEL.y + 19 + f32(ship) * 17, 55, 16}}
find_rect :: proc(i: int) -> rl.Rectangle {return {PANEL.x + 7 + f32(i % 6) * 22, PANEL.y + 21 + f32(i / 6) * 24, 21, 22}}
BOX_RECT :: rl.Rectangle{PANEL.x + 143, PANEL.y + 32, 46, 24}
DEAL_RECT :: rl.Rectangle{PANEL.x + 56, PANEL.y + 49, 60, 19}
HAGGLE_RECT :: rl.Rectangle{PANEL.x + 119, PANEL.y + 49, 60, 19}

// ---------------------------------------------------------------- state

Guest :: struct {
	kind:   int, // of alien, counted from 1; also the climate it wants
	nights: int,
	vip:    bool,
}
Room :: struct {
	open:  bool,
	guest: Guest,
	left:  f32, // seconds of the stay
	pays:  int, // on the way out
}
Order :: struct {
	kind:   int, // who is waiting for it, counted from 1
	crop:   int, // of SPACE_CROPS
	n, got: int,
}
Ship :: struct {
	to:   int, // of TRIPS, counted from 1; 0: at home
	left: f32,
	loot: int, // known when it is back
	find: int, // counted from 1; 0: none
}
Trader :: struct {
	kind:    int, // counted from 1; 0: nobody there
	ware:    Ware,
	find:    int,
	price:   int,
	haggled: int,
}

// Kept, in Space.
City :: struct {
	lift:      bool,
	cable:     int, // parts of the lift that are done
	owned:     [len(Spot)]bool,
	up:        [len(Spot)]int,
	rooms:     [ROOMS]Room,
	queue:     [QUEUE]Guest,
	guest_in:  f32,
	orders:    [ORDERS]Order,
	order_in:  f32,
	ships:     [SHIPS]Ship,
	finds:     [len(FINDS)]bool,
	box:       f32,
	trader:    Trader,
	trader_in: f32,
	boosts:    [len(Ware)]f32, // seconds left of each
	stayed:    int, // guests so far
	top:       Uptown,
}

// Only for show.
City_Show :: struct {
	pick:    int, // the guest at the desk
	saucer:  f32, // one is bringing somebody, 1..0
	queued:  int,
	away:    [SHIPS]f32, // a ship leaving (1..0) or coming in (-1..0)
	was:     [SHIPS]int, // 0 home, 1 out, 2 back
	sulk:    f32, // the trader has had enough
	pop:     [len(Spot)]f32,
	guest:   Guest, // who has just been shown to a room
	to_room: f32,
	glad:    struct {kind: int, left: f32}, // somebody cured, or given something
	sour:    f32, // that was the wrong cure
}

in_space :: proc(g: ^Game) -> bool {return g.at == .Space || in_city(g) || g.at == .Casino}

// ---------------------------------------------------------------- what things come to

spot_level :: proc(c: ^City, k: Spot) -> int {return c.up[int(k)]}
spot_up_price :: proc(c: ^City, k: Spot) -> (int, bool) {
	l := spot_level(c, k)
	if l >= SPOT_STEPS do return 0, false
	return tidy(f32(SPOTS_IN_CITY[k].cost) * (street(k) == .Uptown ? UPTOWN_UPS[l] : SPOT_UPS[l])), true
}
find_count :: proc(c: ^City) -> (n: int) {
	for on in c.finds do n += int(on)
	return
}
fame :: proc(c: ^City) -> f32 {return 1 + FIND_GIVES * f32(find_count(c)) + GARDEN_GIVES * f32(floors_of(c, .Garden))}
tips :: proc(c: ^City) -> f32 {return c.boosts[int(Ware.Tips)] > 0 ? 1.5 : 1}

guest_pays :: proc(c: ^City, q: Guest, room: int) -> int {
	v := f32(NIGHT_PAYS * q.nights) * BEDS[spot_level(c, .Hotel)] * fame(c) * tips(c) * friend_gives(c, .Hotel)
	if q.vip do v *= VIP_PAYS
	if int(room_climate(room)) != q.kind - 1 do v *= WRONG_ROOM
	return tidy(v)
}
room_done :: proc(r: Room) -> bool {return r.guest.kind > 0 && r.left <= 0}
order_pays :: proc(s: ^Space, o: Order) -> int {
	c := &s.city
	return max(tidy(f32(space_sells(s, o.crop) * o.n) * ORDER_PAYS * KITCHEN[spot_level(c, .Diner)] * fame(c) * tips(c) * friend_gives(c, .Diner)), 1)
}
order_ready :: proc(o: Order) -> bool {return o.kind > 0 && o.got >= o.n}
box_pays :: proc(c: ^City) -> f32 {return BOX_PAYS * f32(find_count(c)) * LIGHTS[spot_level(c, .Museum)] * tips(c) * friend_gives(c, .Museum)}
ship_back :: proc(h: Ship) -> bool {return h.to > 0 && h.left <= 0}

// Something there can be taken.
spot_waits :: proc(c: ^City, k: Spot) -> bool {
	if !c.owned[int(k)] do return false
	switch k {
	case .Hotel:  for r in c.rooms do if room_done(r) do return true
	case .Diner:  for o in c.orders do if order_ready(o) do return true
	case .Docks:  for h in c.ships do if ship_back(h) do return true
	case .Museum: return c.box > 0 && c.box >= box_pays(c) * STORE_SECS * .99
	case .Bazaar:
	case .Theatre ..= .Tower: return uptown_waits(c, k)
	}
	return false
}
// Nothing to take, but somebody would like a word.
spot_asks :: proc(c: ^City, k: Spot) -> bool {
	if !c.owned[int(k)] do return false
	#partial switch k {
	case .Hotel:
		if c.queue[0].kind == 0 do return false
		for r in c.rooms do if r.open && r.guest.kind == 0 do return true
	case .Docks:  for h, i in c.ships do if i < ships(c) && h.to == 0 do return true
	case .Bazaar: return c.trader.kind > 0
	case .Theatre ..= .Tower: return uptown_asks(c, k)
	}
	return false
}
city_waits :: proc(c: ^City) -> bool {
	for k in Spot do if spot_waits(c, k) do return true
	return false
}

// ---------------------------------------------------------------- going on by itself, also while the game is shut

between_secs :: proc(least, most: f32) -> f32 {return least + rand.float32() * (most - least)}

city_step :: proc(s: ^Space, dt: f32) {
	c := &s.city
	if !c.lift do return
	for &b in c.boosts do b = max(b - dt, 0)
	uptown_step(c, dt)
	if c.owned[int(Spot.Hotel)] {
		for &r in c.rooms do if r.guest.kind > 0 do r.left = max(r.left - dt, 0)
		if c.queue[QUEUE - 1].kind == 0 {
			c.guest_in -= dt * sooner(c)
			if c.guest_in <= 0 {
				c.guest_in = between_secs(GUEST_LEAST, GUEST_MOST)
				for &q in c.queue do if q.kind == 0 {
					q = {guest_kind(c), 1 + rand.int_max(4), rand.int_max(VIP_ONE_IN) == 0}
					break
				}
			}
		}
	}
	if c.owned[int(Spot.Diner)] {
		c.order_in -= dt * sooner(c)
		if c.order_in <= 0 do for &o in c.orders do if o.kind == 0 {
			best := 0
			for on, i in s.seeds do if on do best = i
			o = {kind = 1 + rand.int_max(KINDS), crop = max(best - rand.int_max(3), 0), n = 4 + rand.int_max(8)}
			c.order_in = between_secs(ORDER_LEAST, ORDER_MOST)
			break
		}
	}
	for &h in c.ships do if h.to > 0 && h.left > 0 {
		h.left -= dt
		if h.left <= 0 do ship_home(c, &h)
	}
	if c.owned[int(Spot.Museum)] do c.box = max(c.box, min(c.box + box_pays(c) * dt, box_pays(c) * STORE_SECS))
	if c.owned[int(Spot.Bazaar)] && c.trader.kind == 0 {
		c.trader_in -= dt
		if c.trader_in <= 0 do trader_comes(s)
	}
}

// Most of them come for a room that is there; the rest just come.
guest_kind :: proc(c: ^City) -> int {
	n := 0
	for r in c.rooms do n += int(r.open)
	if n == 0 || rand.float32() > HEARD_OF_IT do return 1 + rand.int_max(KINDS)
	return int(room_climate(rand.int_max(n))) + 1 // they are bought in order
}

ship_home :: proc(c: ^City, h: ^Ship) {
	t := TRIPS[h.to - 1]
	h.left = 0
	h.loot = tidy(f32(t.pays) * (.75 + rand.float32() * .5) * HOLDS_MORE[spot_level(c, .Docks)] * fame(c) * friend_gives(c, .Docks))
	if rand.float32() < t.finds do h.find = 1 + rand.int_max(len(FINDS))
}

trader_comes :: proc(s: ^Space) {
	c := &s.city
	c.trader = {kind = 1 + rand.int_max(KINDS), ware = Ware(rand.int_max(len(Ware)))}
	if c.trader.ware == .Find {
		missing: [len(FINDS)]int
		n := 0
		for on, i in c.finds do if !on {
			missing[n] = i
			n += 1
		}
		if n == 0 || !c.owned[int(Spot.Museum)] do c.trader.ware = Ware(rand.int_max(3))
		else do c.trader.find = missing[rand.int_max(n)] + 1
	}
	best := 0
	for on, i in s.seeds do if on do best = i
	c.trader.price = tidy(f32(SPACE_CROPS[best].sells) * WARES[c.trader.ware].worth * (.9 + rand.float32() * .5))
}

// What was picked on the planet also counts for the first dish that needs it.
diner_gets :: proc(c: ^City, crop, n: int) {
	if !c.owned[int(Spot.Diner)] do return
	left := n
	for &o in c.orders do if o.kind > 0 && o.crop == crop && left > 0 {
		take := min(left, o.n - o.got)
		o.got += take
		left -= take
	}
}

city_mend :: proc(c: ^City) {
	c.cable = c.lift ? len(CABLE_PARTS) : clamp(c.cable, 0, len(CABLE_PARTS) - 1)
	if !c.lift {
		c^ = {cable = c.cable}
		return
	}
	uptown_mend(c)
	for &l in c.up do l = clamp(l, 0, SPOT_STEPS)
	guest_mend :: proc(q: ^Guest) {
		if q.kind < 1 || q.kind > KINDS do q^ = {}
		else do q.nights = clamp(q.nights, 1, 4)
	}
	for &q in c.queue do guest_mend(&q)
	for k in 1 ..< QUEUE do for j := k; j > 0 && c.queue[j - 1].kind == 0; j -= 1 do c.queue[j - 1], c.queue[j] = c.queue[j], {}
	for &r, i in c.rooms {
		guest_mend(&r.guest)
		r.open ||= i < 2 && c.owned[int(Spot.Hotel)]
		if !r.open do r = {}
		r.left, r.pays = clamp(r.left, 0, 4 * NIGHT_SECS), clamp(r.pays, 0, 1e7)
	}
	for &o in c.orders do if o.kind < 1 || o.kind > KINDS || o.crop < 0 || o.crop >= len(SPACE_CROPS) || o.n < 1 do o = {}
	for &h in c.ships {
		if h.to < 0 || h.to > len(TRIPS) do h = {}
		h.find = clamp(h.find, 0, len(FINDS))
		h.loot = clamp(h.loot, 0, 1e7)
		h.left = clamp(h.left, 0, 3600)
	}
	c.box = clamp(c.box, 0, 1e7)
	if c.trader.kind < 0 || c.trader.kind > KINDS || int(c.trader.ware) < 0 || int(c.trader.ware) >= len(Ware) || c.trader.ware == .Find && (c.trader.find < 1 || c.trader.find > len(FINDS)) do c.trader = {}
	c.trader.price = max(c.trader.price, 1)
	for &b in c.boosts do b = clamp(b, 0, WARE_SECS)
}

// ---------------------------------------------------------------- a frame

city_live :: proc(g: ^Game, dt: f32) {
	c, w := &g.farm.space.city, &g.ct
	if !c.lift do return
	for &p in w.pop do p = max(p - dt * 3.5, 0)
	w.saucer = max(w.saucer - dt * .45, 0)
	w.sulk = max(w.sulk - dt, 0)
	w.to_room = max(w.to_room - dt * .8, 0)
	w.glad.left = max(w.glad.left - dt, 0)
	w.sour = max(w.sour - dt, 0)
	here := g.at == .City && g.near > 0
	n := 0
	for q in c.queue do n += int(q.kind > 0)
	if n > w.queued && g.at == .City && !on_the_way(g) {
		w.saucer = 1
		if here do say(g, .Saucer, .95 + rand.float32() * .1, .6)
	}
	w.queued = n
	w.pick = clamp(w.pick, 0, max(n - 1, 0))
	for h, i in c.ships {
		now := h.to == 0 ? 0 : h.left > 0 ? 1 : 2
		if now == 1 && w.was[i] == 0 do w.away[i] = 1
		if now == 2 && w.was[i] == 1 do w.away[i] = -1
		w.was[i] = now
		w.away[i] = w.away[i] > 0 ? max(w.away[i] - dt * .5, 0) : min(w.away[i] + dt * .5, 0)
	}
}

earn :: proc(g: ^Game, k: Spot, n: int) {
	r := spot_place(k)
	g.farm.space.crubels += n
	crubels_fly(g, {r.x + r.width / 2, DECK - 14}, n)
	g.ct.pop[int(k)] = .6
	g.dirty = true
}

// Everything that waits there at once.
city_collect :: proc(g: ^Game, k: Spot) -> bool {
	s := &g.farm.space
	c := &s.city
	took := false
	switch k {
	case .Hotel:  for _, i in c.rooms do took |= check_out(g, i)
	case .Diner:  for _, i in c.orders do took |= serve(g, i)
	case .Docks:  for _, i in c.ships do took |= unload(g, i)
	case .Museum: took = empty_box(g)
	case .Bazaar:
	case .Theatre ..= .Tower: took = uptown_collect(g, k)
	}
	return took
}

check_out :: proc(g: ^Game, i: int) -> bool {
	c := &g.farm.space.city
	r := &c.rooms[i]
	if !room_done(r^) do return false
	n := r.pays
	r.guest, r.left, r.pays = {}, 0, 0
	c.stayed += 1
	earn(g, .Hotel, n)
	say(g, .Bell, 1.1)
	return true
}
serve :: proc(g: ^Game, i: int) -> bool {
	s := &g.farm.space
	o := &s.city.orders[i]
	if !order_ready(o^) do return false
	n := order_pays(s, o^)
	o^ = {}
	s.city.order_in = max(s.city.order_in, ORDER_LEAST)
	earn(g, .Diner, n)
	say(g, .Pick, .9)
	return true
}
unload :: proc(g: ^Game, i: int) -> bool {
	c := &g.farm.space.city
	h := &c.ships[i]
	if !ship_back(h^) do return false
	n, found := h.loot, h.find
	h^ = {}
	if found > 0 do n += find_take(g, found - 1)
	earn(g, .Docks, n)
	say(g, .Coin, .8)
	return true
}
empty_box :: proc(g: ^Game) -> bool {
	c := &g.farm.space.city
	n := int(c.box)
	if n < 1 do return false
	c.box -= f32(n)
	earn(g, .Museum, n)
	say(g, .Coin)
	return true
}

// Into the museum; or, if there is one like it or no museum, sold for what comes back.
find_take :: proc(g: ^Game, i: int) -> int {
	c := &g.farm.space.city
	if c.finds[i] do return FIND_AGAIN
	c.finds[i] = true // it is kept, even if there is no museum yet to show it
	say(g, .Good, 1.1, wait = .3)
	r := spot_place(.Museum)
	goom.burst(&g.fx, {r.x + r.width / 2, r.y + 10}, 26, 90, rl.Color{232, 193, 112, 255}, {14, 6})
	return 0
}

// ---------------------------------------------------------------- the hand in the city

ride :: proc(g: ^Game, to: At) {
	if on_the_way(g) do return
	g.walk, g.walk_to = .001, to
	g.placing, g.hold, g.open = false, .None, false
	g.sp.plan, g.sp.carry, g.sp.lifted = 0, 0, 0
	say(g, .World, 1.5, .5)
}

city_press :: proc(g: ^Game, m: rl.Vector2) {
	c := &g.farm.space.city
	if g.at == .Uptown {
		if goom.point_in(m, TRAM_UPTOWN) {
			ride(g, .City)
			return
		}
	} else if goom.point_in(m, LIFT_CITY) {
		ride(g, .Space)
		return
	} else if goom.point_in(m, TRAM_CITY) {
		if c.top.tram {
			ride(g, .Uptown)
			return
		}
		if !spend(g, TRAM_COST) do return
		c.top.tram = true
		say(g, .Buy)
		goom.burst(&g.fx, {TRAM_CITY.x + 11, TRAM_CITY.y + 12}, 26, 90, rl.Color{223, 132, 165, 255}, {10, 8})
		return
	}
	for k in Spot do if street(k) == g.at && goom.point_in(m, spot_place(k)) {
		took := c.owned[int(k)] && city_collect(g, k)
		if g.open && g.board == .City && g.spot == k && !took {
			g.open = false
			say(g, .Tick, .85)
			return
		}
		g.spot, g.ct.pick = k, 0
		show_board(g, .City)
		if !took do say(g, .Tick)
		return
	}
	g.open = false
	if solid(g, m) do g.hold = .Window
}

// Tags, for the drawing: a building's own parts count from 0.
TAG_BUY, TAG_BETTER :: 900, 901
TAG_ROOM, TAG_SKIP, TAG_BACK, TAG_BOX :: 10, 20, 100, 50

// The panel of whatever stands there: run by the rules and by the drawing, as the stall is.
city_panel :: proc(u: ^goom.Ui, g: ^Game) {
	s := &g.farm.space
	c := &s.city
	k := g.spot
	if !c.owned[int(k)] {
		if !goom.ui_button(u, CITY_BUY, "Buy", tag = TAG_BUY) || !spend(g, SPOTS_IN_CITY[k].cost) do return
		c.owned[int(k)] = true
		#partial switch k {
		case .Hotel:
			c.rooms[0].open, c.rooms[1].open = true, true
			c.guest_in = 2
		case .Bazaar: c.trader_in = 5
		case .Theatre ..= .Tower: uptown_bought(c, k)
		}
		g.ct.pop[int(k)] = 1
		say(g, .Buy)
		r := spot_place(k)
		goom.burst(&g.fx, {r.x + r.width / 2, r.y + 14}, 26, 90, rl.Color{223, 132, 165, 255}, {18, 10})
		return
	}
	if goom.ui_button(u, CITY_UP, "Better", tag = TAG_BETTER) {
		if cost, more := spot_up_price(c, k); more && spend(g, cost) {
			c.up[int(k)] += 1
			g.ct.pop[int(k)] = 1
			say(g, .Buy)
		}
	}
	switch k {
	case .Hotel:  hotel_panel(u, g)
	case .Diner:
		for o, i in c.orders do if o.kind > 0 {
			skip := goom.ui_button(u, skip_rect(i), "", id = fmt.tprintf("skip%d", i), tag = TAG_SKIP + i)
			r := order_rect(i)
			r.y, r.height = r.y + 11, r.height - 11 // under the cross
			if goom.ui_button(u, r, "", id = fmt.tprintf("order%d", i), tag = i) && !serve(g, i) do say(g, .No)
			if skip {
				c.orders[i] = {}
				c.order_in = max(c.order_in, ORDER_LEAST)
				say(g, .Tick, .85)
				g.dirty = true
			}
		}
	case .Docks:
		for h, i in c.ships {
			if i >= ships(c) do break
			if h.to == 0 {
				for t, j in TRIPS do if goom.ui_button(u, trip_rect(i, j), "", id = fmt.tprintf("trip%d%d", i, j), tag = i * 10 + j) && spend(g, t.cost) {
					c.ships[i] = {to = j + 1, left = t.mins * 60}
					say(g, .Rocket, 1.4, .5)
				}
			} else if ship_back(h) && goom.ui_button(u, ship_rect(i), "", id = fmt.tprintf("back%d", i), tag = TAG_BACK + i) do unload(g, i)
		}
	case .Museum:
		for _, i in FINDS do goom.ui_button(u, find_rect(i), "", id = fmt.tprintf("find%d", i), tag = i)
		if goom.ui_button(u, BOX_RECT, "Box", tag = TAG_BOX) && !empty_box(g) do say(g, .No)
	case .Bazaar:
		if c.trader.kind == 0 do return
		deal := goom.ui_button(u, DEAL_RECT, "Deal", tag = 0)
		less := goom.ui_button(u, HAGGLE_RECT, "Haggle", tag = 1)
		if deal do trade(g)
		else if less do haggle(g)
	case .Theatre ..= .Tower: uptown_panel(u, g)
	}
}

hotel_panel :: proc(u: ^goom.Ui, g: ^Game) {
	c := &g.farm.space.city
	for q, i in c.queue do if q.kind > 0 && goom.ui_button(u, guest_rect(i), "", id = fmt.tprintf("guest%d", i), tag = i) {
		g.ct.pick = i
		say(g, .Tick, .9 + f32(q.kind) * .08)
	}
	bought := false
	for r, i in c.rooms {
		if !r.open && bought || !goom.ui_button(u, room_rect(i), "", id = fmt.tprintf("room%d", i), tag = TAG_ROOM + i) {
			bought ||= !r.open // only the next one can be had
			continue
		}
		switch {
		case !r.open:
			bought = true
			if !spend(g, ROOM_PRICES[i]) do continue
			c.rooms[i].open = true
			say(g, .Build)
		case room_done(r): check_out(g, i)
		case r.guest.kind > 0: say(g, .Tick, .85) // do not disturb
		case: book(g, g.ct.pick, i)
		}
	}
}

// Guest number `q` of the queue gets the key to that room.
book :: proc(g: ^Game, q, room: int) -> bool {
	c := &g.farm.space.city
	who := c.queue[q]
	if who.kind == 0 || !c.rooms[room].open || c.rooms[room].guest.kind > 0 {
		say(g, .No)
		return false
	}
	right := int(room_climate(room)) == who.kind - 1
	c.rooms[room] = {open = true, guest = who, left = f32(who.nights) * NIGHT_SECS, pays = guest_pays(c, who, room)}
	for k in q ..< QUEUE - 1 do c.queue[k] = c.queue[k + 1]
	c.queue[QUEUE - 1] = {}
	g.ct.pick, g.ct.guest, g.ct.to_room = 0, who, 1
	g.ct.queued = max(g.ct.queued - 1, 0)
	say(g, .Bell, right ? 1 : .75)
	g.dirty = true
	return true
}

trade :: proc(g: ^Game) {
	c := &g.farm.space.city
	t := c.trader
	if t.kind == 0 || !spend(g, t.price) do return
	if t.ware == .Find do find_take(g, t.find - 1)
	else do c.boosts[int(t.ware)] = WARE_SECS
	say(g, .Good)
	trader_goes(c)
}
trader_goes :: proc(c: ^City) {
	c.trader = {}
	c.trader_in = between_secs(TRADER_LEAST, TRADER_MOST)
}
haggle_risk :: proc(c: ^City) -> f32 {return max(.12 + .17 * f32(c.trader.haggled) - .07 * f32(spot_level(c, .Bazaar)), 0)}
// Every time it gets cheaper, or the trader has had enough and packs up.
haggle :: proc(g: ^Game) {
	c := &g.farm.space.city
	if c.trader.kind == 0 do return
	g.dirty = true
	if rand.float32() < haggle_risk(c) {
		trader_goes(c)
		g.ct.sulk = 2.5
		say(g, .Bad)
		return
	}
	c.trader.haggled += 1
	c.trader.price = max(tidy(f32(c.trader.price) * HAGGLE_OFF), 1)
	say(g, .Coin, 1 + f32(c.trader.haggled) * .08)
}
