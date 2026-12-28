package cornerfield

import "core:log"
import "core:testing"
import goom "../../goomengine/goom"
import rl "vendor:raylib"

@(private = "file")
uptown :: proc() -> ^Game {
	g := new(Game)
	game_init(g, farm_new())
	g.dry_for = 1e9
	space_begin(&g.farm.space)
	c := &g.farm.space.city
	c.lift, c.top.tram = true, true
	for k in Spot do if street(k) == .Uptown do c.owned[int(k)] = true
	g.farm.space.crubels = 1e6
	g.at = .Uptown
	next_night(c)
	c.top.sick_in = 1e6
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
	if !g.open do click(g, {r.x + r.width / 2, DECK - 6})
	stay(g, .3)
}

// As much of the planet as the lift asks for at the end.
finished_planet :: proc(s: ^Space) {
	s.seeds, s.world = true, STEPS_WORLD
	n := 0
	for &q in s.tiles {
		q.open = true
		if q.what == 0 && n < PLANET_FULL {
			q.what = int(Building.Mine) + 1
			n += 1
		}
	}
}
// And of the farm, for the rocket.
finished_farm :: proc(f: ^Farm) {
	f.seeds, f.car = true, true
	f.ask_in, f.raid_in = 1e9, 1e9 // nobody knocks
	for u in Upgrade do f.up[int(u)] = len(UPGRADES[u].prices)
	for &p in f.plots do p.open = true
	for &q in f.firms do q.owned, q.up = true, STEPS
	for u in Pen_Up do f.pen[int(u)] = len(PEN_UPS[u].prices)
}

@(test)
test_how_much_is_finished :: proc(t: ^testing.T) {
	f := farm_new()
	testing.expect_value(t, farm_done(&f), 0)
	testing.expect(t, !rocket_ready(&f))
	finished_farm(&f)
	testing.expect_value(t, farm_done(&f), 1)
	s: Space
	space_begin(&s)
	testing.expect(t, planet_done(&s) < .03 && !cable_ready(&s))
	finished_planet(&s)
	testing.expect_value(t, planet_done(&s), 1)
	for i in 1 ..< len(ROCKET_NEEDS) do testing.expect(t, ROCKET_NEEDS[i] > ROCKET_NEEDS[i - 1] && ROCKET_PARTS[i] > ROCKET_PARTS[i - 1])
	for i in 1 ..< len(CABLE_NEEDS) do testing.expect(t, CABLE_NEEDS[i] > CABLE_NEEDS[i - 1] && CABLE_PARTS[i] > CABLE_PARTS[i - 1])
	sum := 0
	for p in CABLE_PARTS do sum += p
	testing.expect_value(t, sum, CABLE_COST)
}

@(test)
test_by_tram :: proc(t: ^testing.T) {
	g := uptown()
	defer free(g)
	c := &g.farm.space.city
	g.at, c.top.tram, g.farm.space.crubels = .City, false, TRAM_COST
	click(g, middle(TRAM_CITY))
	testing.expect(t, c.top.tram && g.farm.space.crubels == 0)
	click(g, middle(TRAM_CITY))
	stay(g, 1)
	testing.expect_value(t, g.at, At.Uptown)
	c.owned = {}
	for k in Spot do if street(k) == .Uptown {
		g.farm.space.crubels = SPOTS_IN_CITY[k].cost
		open(g, k)
		testing.expect_value(t, g.spot, k)
		click(g, middle(CITY_BUY))
		testing.expect(t, c.owned[int(k)] && g.farm.space.crubels == 0)
		update(g, .01, goom.Input{mouse = {120, 172}})
		testing.expect_value(t, goom.ui_wrong(&g.menu, {W, H}), "")
		g.open = false
		stay(g, .3)
	}
	click(g, middle(TRAM_UPTOWN))
	stay(g, 1)
	testing.expect_value(t, g.at, At.City)
}

@(test)
test_a_show_and_a_cure :: proc(t: ^testing.T) {
	g := uptown()
	defer free(g)
	s := &g.farm.space
	c := &s.city
	q := &c.top
	q.crowd, q.bill = {1, 1, 1, 1, 2, 2, 4, 4}, {4, 1, 6} // opera, fire, magician
	testing.expect(t, act_pays(c, 0) > act_pays(c, 5) && act_pays(c, 5) == act_pays(c, 3)) // six love fire; two each the others
	open(g, .Theatre)
	click(g, middle(act_rect(1)))
	testing.expect(t, q.show == 1 && s.crubels == 1000000 - ACTS[0].fee)
	pays := q.pays
	click(g, middle(STAGE_RECT)) // not before the end
	testing.expect_value(t, s.crubels, 1000000 - ACTS[0].fee)
	q.left = .1
	stay(g, .3)
	click(g, middle(STAGE_RECT))
	testing.expect(t, q.show == 0 && s.crubels == 1000000 - ACTS[0].fee + pays)

	q.sick = {{2, 3, 0}, {1, 0, 0}, {}}
	open(g, .Clinic)
	had := s.crubels
	click(g, middle(cure_rect(1)))
	testing.expect(t, q.sick[0].wrong == 1 && s.crubels == had)
	half := cure_pays(c, q.sick[0])
	testing.expect_value(t, half, 1300)
	click(g, middle(cure_rect(3)))
	testing.expect(t, s.crubels == had + half && q.sick[0] == {1, 0, 0} && q.sick[1].kind == 0)
	for _ in 0 ..< 3 do click(g, middle(cure_rect(5)))
	testing.expect(t, q.sick[0].kind == 0 && s.crubels == had + half) // gone home cross
}

@(test)
test_vault_embassy_and_tower :: proc(t: ^testing.T) {
	g := uptown()
	defer free(g)
	s := &g.farm.space
	c := &s.city
	q := &c.top
	open(g, .Vault)
	click(g, middle(trip_rect(0, 1)))
	testing.expect(t, q.safes[0].sum == 100000 && q.safes[0].gain == 14000 && s.crubels == 900000)
	q.safes[0].left = .1
	stay(g, .3)
	click(g, middle(ship_rect(0)))
	testing.expect(t, q.safes[0] == {} && s.crubels == 1014000)
	s.crubels = SAFE_LEAST - 1
	click(g, middle(trip_rect(0, 1)))
	testing.expect_value(t, q.safes[0].term, 0)

	s.crubels = GIFTS[0]
	was := guest_pays(c, {1, 4, false}, 0)
	open(g, .Embassy)
	click(g, middle(gift_rect(0)))
	testing.expect(t, q.friends[0] == 1 && s.crubels == 0 && guest_pays(c, {1, 4, false}, 0) > was)

	open(g, .Tower)
	for i in 0 ..< FLOORS {
		cost, more := floor_price(c)
		testing.expect(t, more)
		s.crubels = cost
		click(g, middle(floor_rect(i % 3)))
		testing.expect(t, floors_n(c) == i + 1 && s.crubels == 0)
	}
	_, more := floor_price(c)
	testing.expect(t, !more && sooner(c) > 1 && fame(c) > 1.1)
	for _ in 0 ..< 60 do city_step(s, 1)
	testing.expect(t, abs(q.rent - rent_pays(c) * 60) < rent_pays(c) * 2)
	testing.expect_value(t, goom.ui_wrong(&g.menu, {W, H}), "")
}

@(test)
test_saves_keep_uptown :: proc(t: ^testing.T) {
	g := uptown()
	defer free(g)
	q := &g.farm.space.city.top
	q.floors, q.friends[2], q.sick[1] = {0 = 2, 3 = 1, 5 = 77}, 99, {kind = 3, ill = 2}
	q.safes[1] = {2, 1e9, 5000, 700}
	text, ok := goom.save_text(&g.farm)
	back := farm_new()
	testing.expect(t, ok && goom.save_from(text, &back))
	farm_mend(&back)
	b := &back.space.city.top
	testing.expect(t, b.tram && b.floors[0] == 2 && b.floors[1] == 1 && b.floors[2] == 0 && b.friends[2] == len(GIFTS))
	testing.expect(t, b.sick[0].kind == 3 && b.safes[1].sum == 5000 && b.safes[1].left <= 45 * 60)
	old := farm_new() // from version 1.1, when there were five buildings
	testing.expect(t, goom.save_from(string(`{"version":1,"space":{"rocket":true,"crubels":5,"city":{"lift":true,"owned":[true,true,false,true,true],"up":[3,1,0,2,1]}}}`), &old))
	farm_mend(&old)
	c := &old.space.city
	testing.expect(t, old.space.crubels == 5 && c.lift && c.owned[0] && c.owned[4] && !c.owned[5] && c.up[0] == 3 && c.up[4] == 1 && c.cable == len(CABLE_PARTS))
}

// Somebody who reads the crowd and knows the cures. Money goes into the vault only when there is plenty.
uptown_work :: proc(g: ^Game, saves := true) {
	s := &g.farm.space
	c := &s.city
	q := &c.top
	if c.owned[int(Spot.Theatre)] && q.show == 0 {
		best := 0
		for a, i in q.bill do if act_pays(c, a - 1) - ACTS[a - 1].fee > act_pays(c, q.bill[best] - 1) - ACTS[q.bill[best] - 1].fee do best = i
		a := q.bill[best]
		if s.crubels > ACTS[a - 1].fee {
			s.crubels -= ACTS[a - 1].fee
			q.show, q.left, q.pays = a, SHOW_SECS, act_pays(c, a - 1)
		}
	}
	if q.sick[0].kind > 0 do cure(g, q.sick[0].ill)
	if saves && c.owned[int(Spot.Vault)] do for &b in q.safes do if b.term == 0 {
		sum, gain := safe_takes(s, 2)
		if s.crubels < sum * 2 do break
		s.crubels -= sum
		b = {3, TERMS[2].mins * 60, sum, gain}
	}
}

@(test)
test_uptown_pays :: proc(t: ^testing.T) {
	pays: [2]f32
	for stage in 0 ..< 2 {
		g := uptown()
		defer free(g)
		s := &g.farm.space
		c := &s.city
		c.top.sick_in = 0
		if stage == 1 {
			c.up, c.top.friends = SPOT_STEPS, len(GIFTS)
			c.finds, c.owned = true, true
			c.top.floors = {1, 1, 1, 1, 1, 2, 2, 2, 3, 3}
		} else do c.top.floors[0] = 1
		s.crubels = 1e8
		by: [len(Spot)]int
		HOURS :: 4
		for sec in 0 ..< HOURS * 3600 {
			city_step(s, 1)
			if sec % 6 != 0 do continue
			for k in Spot do if street(k) == .Uptown {
				had := s.crubels
				if k == .Vault do for b in c.top.safes do if safe_open(b) do by[int(k)] -= b.sum
				uptown_collect(g, k)
				by[int(k)] += s.crubels - had
			}
			had := s.crubels
			if c.top.sick[0].kind > 0 do cure(g, c.top.sick[0].ill)
			by[int(Spot.Clinic)] += s.crubels - had
			uptown_work(g)
		}
		sum := 0
		for v in by do sum += v
		pays[stage] = f32(sum) / (HOURS * 3600)
		log.infof("uptown %d: %.0f a second; theatre %d clinic %d vault %d tower %d in %d h", stage, pays[stage], by[5], by[6], by[7], by[9], HOURS)
	}
	testing.expect(t, pays[0] > 60 && pays[1] > pays[0] * 3)
}

@(test)
test_the_car_beckons :: proc(t: ^testing.T) {
	g := new(Game)
	defer free(g)
	game_init(g, farm_new())
	f := &g.farm
	finished_farm(f)
	f.coins, f.parts = 1_000_000, 5
	f.firms[2].up, f.firms[1].up, f.firms[3].up = 0, 0, 0
	click(g, middle(ROCKET))
	testing.expect(t, f.parts == 5 && f.coins == 1_000_000 && g.beckon > .9) // refused, and shown where to go
	stay(g, BECKON_SECS + .2)
	testing.expect(t, g.beckon == 0)
	finished_farm(f)
	f.seeds, f.up, f.pen = false, 0, 0 // the town has nothing left to give
	click(g, middle(ROCKET))
	testing.expect(t, f.parts == 5 && g.beckon == 0)
	finished_farm(f)
	click(g, middle(ROCKET))
	testing.expect(t, f.parts == 6 && g.beckon == 0)
}
