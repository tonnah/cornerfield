package cornerfield

import "core:log"
import "core:testing"
import goom "../../goomengine/goom"
import rl "vendor:raylib"

@(private = "file")
city :: proc(owned: ..Spot) -> ^Game {
	g := new(Game)
	game_init(g, farm_new())
	g.dry_for = 1e9
	space_begin(&g.farm.space)
	c := &g.farm.space.city
	c.lift = true
	for k in owned do c.owned[int(k)] = true
	c.guest_in, c.order_in, c.trader_in = 1e6, 1e6, 1e6
	c.rooms[0].open, c.rooms[1].open = true, true
	g.at = .City
	return g
}
@(private = "file")
click :: proc(g: ^Game, m: rl.Vector2) {
	update(g, .01, goom.Input{mouse = m, down = true, click = true})
	update(g, .01, goom.Input{mouse = m})
}
@(private = "file")
stay :: proc(g: ^Game, secs: f32) {
	for _ in 0 ..< int(secs * 20) do update(g, .05, goom.Input{mouse = {120, 172}})
}
@(private = "file")
middle :: proc(r: rl.Rectangle) -> rl.Vector2 {return {r.x + r.width / 2, r.y + r.height / 2}}
@(private = "file")
open :: proc(g: ^Game, k: Spot) {
	r := spot_place(k)
	click(g, {r.x + r.width / 2, DECK - 6})
	stay(g, .3)
}

@(test)
test_up_and_down_in_the_lift :: proc(t: ^testing.T) {
	g := city()
	defer free(g)
	s := &g.farm.space
	g.at, s.city = .Space, {}
	click(g, middle(LIFT_SPACE))
	testing.expect(t, !s.city.lift)
	s.crubels = CABLE_COST
	click(g, middle(LIFT_SPACE)) // money is not all
	testing.expect(t, s.city.cable == 0 && s.crubels == CABLE_COST)
	finished_planet(s)
	for _, i in CABLE_PARTS {
		testing.expect(t, s.city.cable == i && !s.city.lift)
		click(g, middle(LIFT_SPACE))
	}
	testing.expect(t, s.city.lift && s.crubels == 0 && g.at == .Space)
	click(g, middle(LIFT_SPACE))
	stay(g, 1)
	testing.expect_value(t, g.at, At.City)
	click(g, middle(LIFT_CITY))
	stay(g, 1)
	testing.expect_value(t, g.at, At.Space)
	g.at = .Farm // the barn still leads where it did
	click(g, middle(SHED))
	stay(g, 1)
	testing.expect_value(t, g.at, At.Pasture)
}

@(test)
test_a_night_in_the_hotel :: proc(t: ^testing.T) {
	g := city()
	defer free(g)
	s := &g.farm.space
	c := &s.city
	open(g, .Hotel)
	s.crubels = SPOTS_IN_CITY[.Hotel].cost
	click(g, middle(CITY_BUY))
	testing.expect(t, c.owned[int(Spot.Hotel)] && s.crubels == 0)
	c.guest_in = 1e6
	c.queue[0], c.queue[1] = {kind = 1, nights = 1}, {kind = 2, nights = 2}
	click(g, middle(guest_rect(1))) // the second one first, into the room for its kind
	click(g, middle(room_rect(1)))
	testing.expect_value(t, c.rooms[1].guest.kind, 2)
	testing.expect_value(t, c.queue[0].kind, 1) // the other one moved nowhere
	testing.expect_value(t, c.queue[1].kind, 0)
	pays := c.rooms[1].pays
	testing.expect_value(t, pays, 2 * NIGHT_PAYS)
	click(g, middle(room_rect(1))) // not to be disturbed
	testing.expect_value(t, s.crubels, 0)
	stay(g, 2 * NIGHT_SECS + 1)
	click(g, middle(room_rect(1)))
	testing.expect_value(t, s.crubels, pays)
	testing.expect_value(t, c.rooms[1].guest.kind, 0)
	testing.expect_value(t, c.stayed, 1)
	// a room it can hardly breathe in
	testing.expect(t, guest_pays(c, c.queue[0], 1) < guest_pays(c, c.queue[0], 0) / 2)
}

@(test)
test_rooms_are_bought_in_order :: proc(t: ^testing.T) {
	g := city(.Hotel)
	defer free(g)
	s := &g.farm.space
	s.crubels = 1e6
	open(g, .Hotel)
	click(g, middle(room_rect(5)))
	testing.expect(t, !s.city.rooms[5].open)
	for i in 2 ..< ROOMS do click(g, middle(room_rect(i)))
	for r in s.city.rooms do testing.expect(t, r.open)
	click(g, middle(CITY_UP))
	testing.expect_value(t, spot_level(&s.city, .Hotel), 1)
}

@(test)
test_guests_come_by_themselves_but_no_more_than_fit :: proc(t: ^testing.T) {
	g := city(.Hotel)
	defer free(g)
	s := &g.farm.space
	s.city.guest_in = 0
	for _ in 0 ..< 3600 do city_step(s, 1)
	for q in s.city.queue do testing.expect(t, q.kind >= 1 && q.kind <= KINDS && q.nights >= 1)
}

@(test)
test_the_diner_wants_the_harvest :: proc(t: ^testing.T) {
	g := city(.Diner)
	defer free(g)
	s := &g.farm.space
	c := &s.city
	c.orders[0] = {kind = 1, crop = 0, n = 2}
	c.orders[1] = {kind = 1, crop = 1, n = 5}
	open(g, .Diner)
	r := order_rect(0)
	i := FIRST_BUBBLE + 1
	for _ in 0 ..< 2 {
		click(g, {r.x + 20, r.y + 40}) // not ready
		testing.expect(t, c.orders[0].kind > 0)
		s.tiles[i].crop, s.tiles[i].grow = 1, 1
		space_gather(s, i)
	}
	testing.expect(t, order_ready(c.orders[0]) && c.orders[1].got == 0)
	had, pays := s.crubels, order_pays(s, c.orders[0])
	click(g, {r.x + 20, r.y + 40})
	testing.expect_value(t, s.crubels, had + pays)
	click(g, middle(skip_rect(1))) // the other one is sent away
	testing.expect_value(t, c.orders[1].kind, 0)
}

@(test)
test_ships_go_out_and_come_back :: proc(t: ^testing.T) {
	g := city(.Docks, .Museum)
	defer free(g)
	s := &g.farm.space
	c := &s.city
	s.crubels = TRIPS[0].cost
	open(g, .Docks)
	click(g, middle(trip_rect(1, 0))) // there is no second ship yet
	testing.expect_value(t, c.ships[1].to, 0)
	click(g, middle(trip_rect(0, 0)))
	testing.expect_value(t, c.ships[0].to, 1)
	testing.expect_value(t, s.crubels, 0)
	for _ in 0 ..< 5 * 60 + 1 do city_step(s, 1)
	testing.expect(t, ship_back(c.ships[0]) && c.ships[0].loot > TRIPS[0].cost)
	c.ships[0].find = 4
	loot := c.ships[0].loot
	click(g, middle(ship_rect(0)))
	testing.expect_value(t, s.crubels, loot)
	testing.expect(t, c.finds[3])
	testing.expect_value(t, find_take(g, 3), FIND_AGAIN) // a second one is sold
	testing.expect(t, fame(c) > 1 && box_pays(c) > 0)
}

@(test)
test_haggling :: proc(t: ^testing.T) {
	g := city(.Bazaar)
	defer free(g)
	s := &g.farm.space
	c := &s.city
	left, cheaper := 0, 0
	for _ in 0 ..< 400 {
		c.trader = {kind = 1, ware = .Grow, price = 1000}
		haggle(g)
		if c.trader.kind == 0 do left += 1
		else {
			cheaper += 1
			testing.expect_value(t, c.trader.price, 820)
		}
	}
	testing.expect(t, left > 15 && left < 100 && cheaper > 300)
	c.trader = {kind = 1, ware = .Sell, price = 1000}
	was := space_sells(s, 3)
	open(g, .Bazaar)
	click(g, middle(DEAL_RECT)) // not enough
	testing.expect_value(t, c.trader.kind, 1)
	s.crubels = 1000
	click(g, middle(DEAL_RECT))
	testing.expect(t, c.trader.kind == 0 && s.crubels == 0 && space_sells(s, 3) == was * 3 / 2)
	for _ in 0 ..= WARE_SECS do space_step(s, 1)
	testing.expect_value(t, space_sells(s, 3), was)
}

@(test)
test_saves_keep_the_city :: proc(t: ^testing.T) {
	g := city(.Hotel, .Bazaar)
	defer free(g)
	c := &g.farm.space.city
	c.queue[2] = {kind = 3, nights = 2} // with a gap before it
	c.rooms[1].guest, c.rooms[1].left = {kind = 77}, 5
	c.trader = {kind = 2, ware = .Find, find = 99, price = 5}
	c.finds[4], c.stayed = true, 31
	text, ok := goom.save_text(&g.farm)
	back := farm_new()
	testing.expect(t, ok && goom.save_from(text, &back))
	farm_mend(&back)
	b := &back.space.city
	testing.expect(t, b.lift && b.owned[int(Spot.Hotel)] && b.finds[4] && b.stayed == 31)
	testing.expect_value(t, b.queue[0].kind, 3)
	testing.expect_value(t, b.rooms[1].guest.kind, 0)
	testing.expect_value(t, b.trader.kind, 0)
	old := farm_new() // from before there was a city
	testing.expect(t, goom.save_from(string(`{"version":1,"space":{"rocket":true,"crubels":5}}`), &old))
	farm_mend(&old)
	testing.expect(t, old.space.rocket && !old.space.city.lift)
}

// Everybody into the room they like; when the desk is full, somebody into any.
desk_work :: proc(g: ^Game) {
	c := &g.farm.space.city
	for r, i in c.rooms do if r.open && r.guest.kind == 0 {
		at := -1
		for q, j in c.queue do if at < 0 && q.kind - 1 == int(room_climate(i)) do at = j
		if at < 0 && c.queue[QUEUE - 1].kind > 0 do at = 0
		if at >= 0 do book(g, at, i)
	}
}

// What it earns with somebody who looks in every six seconds: at the start, half way, and with everything.
@(test)
test_city_pays :: proc(t: ^testing.T) {
	pays: [3]f32
	open_rooms, seeds := [3]int{2, 5, 8}, [3]int{5, 6, 7}
	for stage in 0 ..< 3 {
		g := city()
		defer free(g)
		s := &g.farm.space
		c := &s.city
		c.owned = stage == 0 ? {0 = true} : stage == 1 ? {0 = true, 1 = true, 2 = true} : {0 ..= 4 = true}
		c.up = stage == 0 ? {} : stage == 1 ? {0 = 1} : {0 ..= 4 = 3}
		for &r, i in c.rooms do r.open = i < open_rooms[stage]
		for &on, i in s.seeds do on = i < seeds[stage]
		c.guest_in, c.order_in, c.trader_in = 0, 0, 1e9
		by: [len(Spot)]int
		s.crubels = 1e6
		HOURS :: 3
		for sec in 0 ..< HOURS * 3600 {
			city_step(s, 1)
			if sec % 6 != 0 do continue
			for k in Spot {
				had := s.crubels
				if c.owned[int(k)] do city_collect(g, k)
				by[int(k)] += s.crubels - had
			}
			desk_work(g)
			if sec % 60 == 0 do for o in c.orders do if o.kind > 0 do diner_gets(c, o.crop, 1)
			if c.owned[int(Spot.Docks)] do for i in 0 ..< ships(c) do if c.ships[i].to == 0 {
				c.ships[i] = {to = 2, left = TRIPS[1].mins * 60}
				by[int(Spot.Docks)] -= TRIPS[1].cost
			}
		}
		sum := 0
		for v in by do sum += v
		pays[stage] = f32(sum) / (HOURS * 3600)
		log.infof("stage %d: %.0f crubels a second; hotel %d diner %d docks %d museum %d in %d h; %d stayed, %d finds", stage, pays[stage], by[0], by[1], by[2], by[3], HOURS, c.stayed, find_count(c))
	}
	testing.expect(t, pays[0] > 3 && pays[1] > pays[0] * 2 && pays[2] > pays[1] * 2)
}
