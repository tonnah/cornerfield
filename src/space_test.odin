package cornerfield

import "core:log"
import "core:testing"
import goom "../../goomengine/goom"
import rl "vendor:raylib"

@(private = "file")
fresh :: proc() -> ^Game {
	g := new(Game)
	game_init(g, farm_new())
	g.dry_for = 1e9
	return g
}
@(private = "file")
landed :: proc() -> ^Game {
	g := fresh()
	space_begin(&g.farm.space)
	g.at = .Space
	return g
}
@(private = "file")
click :: proc(g: ^Game, m: rl.Vector2) {
	update(g, .01, goom.Input{mouse = m, down = true, click = true})
	update(g, .01, goom.Input{mouse = m})
}
@(private = "file")
stay :: proc(g: ^Game, secs: f32) {
	for _ in 0 ..< int(secs * 20) do update(g, .05, goom.Input{mouse = {120, 170}})
}
@(private = "file")
middle :: proc(r: rl.Rectangle) -> rl.Vector2 {return {r.x + r.width / 2, r.y + r.height / 2}}

@(test)
test_the_rocket_there_and_back :: proc(t: ^testing.T) {
	g := fresh()
	defer free(g)
	f := &g.farm
	f.coins = ROCKET_PARTS[0] - 1
	click(g, middle(ROCKET))
	testing.expect_value(t, f.parts, 0)
	f.coins = ROCKET_COST + 7
	click(g, middle(ROCKET)) // money is not all
	testing.expect_value(t, f.parts, 0)
	finished_farm(f)
	for _, i in ROCKET_PARTS {
		testing.expect(t, f.parts == i && !f.space.rocket)
		click(g, middle(ROCKET))
	}
	testing.expect(t, f.space.rocket)
	testing.expect_value(t, f.coins, 7)
	testing.expect_value(t, g.at, At.Farm)
	click(g, middle(ROCKET))
	stay(g, FLY + .2)
	testing.expect_value(t, g.at, At.Space)
	testing.expect_value(t, f.space.crubels, 0) // from nothing again
	testing.expect_value(t, f.coins, 7) // and the farm is still there
	again := new(Game) // the game is shut there and opened again
	defer free(again)
	game_init(again, f^)
	testing.expect_value(t, again.at, At.Space)
	click(g, middle(LANDER))
	stay(g, FLY + .2)
	testing.expect_value(t, g.at, At.Farm)
	testing.expect(t, !f.space.here)
}

@(test)
test_two_kinds_of_money :: proc(t: ^testing.T) {
	g := landed()
	defer free(g)
	s := &g.farm.space
	g.farm.coins = 1e6
	click(g, middle(space_card(2))) // coins buy nothing there
	testing.expect(t, !s.seeds[1])
	s.crubels = 50
	click(g, middle(space_card(2)))
	testing.expect(t, s.seeds[1])
	testing.expect_value(t, s.crubels, 10)
	testing.expect_value(t, g.farm.coins, 1000000)
}

@(test)
test_sowing_and_reaping_in_space :: proc(t: ^testing.T) {
	g := landed()
	defer free(g)
	s := &g.farm.space
	i := FIRST_BUBBLE + 1
	click(g, tile_middle(i))
	testing.expect_value(t, s.tiles[i].crop, 1)
	stay(g, 5)
	testing.expect_value(t, s.tiles[i].grow, 0) // dry
	click(g, tile_middle(i))
	stay(g, SPACE_CROPS[0].secs + 1)
	testing.expect(t, tile_ripe(s.tiles[i]))
	click(g, tile_middle(i))
	testing.expect_value(t, s.crubels, SPACE_CROPS[0].sells)
}

@(test)
test_nothing_grows_without_air :: proc(t: ^testing.T) {
	g := landed()
	defer free(g)
	s := &g.farm.space
	i := 2 * SP_COLS + 6
	s.crubels = claim_price(s)
	click(g, tile_middle(2 * SP_COLS + 8)) // too far off
	testing.expect(t, !s.tiles[2 * SP_COLS + 8].open)
	click(g, tile_middle(i))
	testing.expect(t, s.tiles[i].open)
	click(g, tile_middle(i))
	testing.expect_value(t, s.tiles[i].crop, 0)
	s.world[int(World_Up.Air)] = STEPS_WORLD // until the whole world has it
	click(g, tile_middle(i))
	testing.expect_value(t, s.tiles[i].crop, 1)
}

@(test)
test_building_and_moving :: proc(t: ^testing.T) {
	g := landed()
	defer free(g)
	s := &g.farm.space
	s.crubels = BUILDINGS[.Mine].cost
	click(g, middle(space_card(0)))
	click(g, middle(space_card(1 + int(Building.Mine))))
	a, b := FIRST_BUBBLE - 1, 3 * SP_COLS + 3
	click(g, tile_middle(a))
	testing.expect_value(t, s.tiles[a].what, int(Building.Mine) + 1)
	testing.expect_value(t, s.crubels, 0)
	testing.expect_value(t, g.sp.plan, 0)
	stay(g, 60)
	click(g, tile_middle(a)) // what it dug
	testing.expect(t, s.crubels >= 14 && s.crubels <= 16)
	update(g, .01, goom.Input{mouse = tile_middle(a), down = true, click = true})
	update(g, .01, goom.Input{mouse = tile_middle(b), down = true})
	update(g, .01, goom.Input{mouse = tile_middle(b)})
	testing.expect_value(t, s.tiles[a].what, 0)
	testing.expect_value(t, s.tiles[b].what, int(Building.Mine) + 1)
}

@(test)
test_what_stands_next_to_what :: proc(t: ^testing.T) {
	s: Space
	space_begin(&s)
	for &q in s.tiles do q.open = true
	i := FIRST_BUBBLE - 1
	s.tiles[i].what = int(Building.Home) + 1
	alone := tile_pays(&s, i, reaches(&s)[i])
	s.tiles[i - SP_COLS].what = int(Building.Lamp) + 1
	s.misters[2 * MIST_COLS + 2] = true
	s.tiles[i - 1].what = int(Building.Home) + 1
	s.tiles[i + SP_COLS + 1].crop = 1
	testing.expect_value(t, comfort(reaches(&s)[i]), LIKES)
	testing.expect_value(t, tile_pays(&s, i, reaches(&s)[i]), alone * (1 + LIKES))
	s.tiles[FIRST_BUBBLE].what = 0
	testing.expect_value(t, tile_pays(&s, i, reaches(&s)[i]), 0) // nobody lives without air

	// a mister waters the four tiles round it and those beside them; one that touches ice, a step more
	wet :: proc(c: int) -> (n: int) {
		s: Space
		s.misters[c] = true
		for q in reaches(&s) do n += int(q.water)
		return
	}
	testing.expect_value(t, wet(MIST_COLS + 3), 12)
	testing.expect(t, corner_icy(2 * MIST_COLS + 4) && wet(2 * MIST_COLS + 4) > 12)
}

@(test)
test_misters_stand_between_the_tiles :: proc(t: ^testing.T) {
	g := landed()
	defer free(g)
	s := &g.farm.space
	s.crubels, _ = building_price(s, .Mister)
	g.sp.page, g.sp.plan = 1, int(Building.Mister) + 1
	click(g, corner_at(0)) // nothing claimed there
	testing.expect_value(t, building_count(s, .Mister), 0)
	a, b := MIST_COLS + 3, MIST_COLS + 4 // both on the bubble's tile
	click(g, corner_at(a) + {6, 4}) // near enough
	testing.expect(t, s.misters[a] && s.crubels == 0 && g.sp.plan == 0)
	for q in s.tiles do testing.expect(t, q.what != int(Building.Mister) + 1)
	move :: proc(g: ^Game, from, to: rl.Vector2) {
		update(g, .01, goom.Input{mouse = from, down = true, click = true})
		update(g, .01, goom.Input{mouse = to, down = true})
		update(g, .01, goom.Input{mouse = to})
	}
	move(g, corner_at(a), corner_at(b))
	testing.expect(t, !s.misters[a] && s.misters[b])
	move(g, corner_at(b), {120, 20}) // let go in the sky: it stays
	testing.expect_value(t, building_count(s, .Mister), 1)
	testing.expect(t, s.misters[b])
}

@(test)
test_old_misters_move_to_a_corner :: proc(t: ^testing.T) {
	f := farm_new()
	s := &f.space
	space_begin(s)
	for &q in s.tiles do q.open = true
	olds := [6]int{0, 3, 8, 19, 24, 32}
	for i in olds do s.tiles[i].what = int(Building.Mister) + 1
	farm_mend(&f)
	testing.expect_value(t, building_count(s, .Mister), len(olds))
	for i in olds {
		testing.expect_value(t, s.tiles[i].what, 0)
		near := false
		for on, c in s.misters do near ||= on && corner_steps(c, i) == 0
		testing.expect(t, near)
	}
	was := s.misters
	farm_mend(&f)
	testing.expect_value(t, s.misters, was)
}

@(test)
test_drones_pick_and_plant :: proc(t: ^testing.T) {
	s: Space
	space_begin(&s)
	i := FIRST_BUBBLE - 1
	s.tiles[i].what = int(Building.Hive) + 1
	s.tiles[i + SP_COLS] = {open = true, crop = 2, grow = 1}
	did: [TILES]Job
	for _ in 0 ..< 4 do if did[i].tile == 0 do space_step(&s, 1, true, &did)
	testing.expect_value(t, did[i].tile, i + SP_COLS + 1)
	testing.expect_value(t, s.crubels, SPACE_CROPS[1].sells - SPACE_CROPS[1].seed)
	testing.expect(t, s.tiles[i + SP_COLS].crop == 2 && s.tiles[i + SP_COLS].grow == 0)
}

@(test)
test_a_star_comes_down :: proc(t: ^testing.T) {
	g := landed()
	defer free(g)
	s := &g.farm.space
	for _ in 0 ..< STAR_MOST * 20 do if s.star == 0 do update(g, .05, goom.Input{mouse = {120, 170}})
	testing.expect(t, s.star > 0)
	stay(g, 2)
	had := s.crubels
	click(g, tile_middle(s.star - 1))
	testing.expect_value(t, s.crubels - had, star_pays(s))
	testing.expect_value(t, s.star, 0)
	s.star_in, g.about = 5, 0 // none while nobody is there
	for _ in 0 ..< 2000 do update(g, .1, goom.Input{mouse = {-50, -50}})
	testing.expect_value(t, s.star, 0)
}

@(test)
test_the_farm_waits_for_whoever_is_in_space :: proc(t: ^testing.T) {
	g := landed()
	defer free(g)
	f := &g.farm
	f.herd[0].kind = 1
	f.raid_in, f.ask_in = 1, 1
	f.firms[0].owned = true
	stay(g, 30)
	testing.expect_value(t, g.raid.phase, Raid_Phase.None)
	testing.expect_value(t, f.choice, 0)
	testing.expect(t, f.firms[0].till > 30) // but business goes on
	testing.expect(t, f.herd[0].made > .4)
}

@(test)
test_saves_with_and_without_space :: proc(t: ^testing.T) {
	f := farm_new()
	testing.expect(t, goom.save_from(string(`{"version":1,"coins":60274,"car":true}`), &f))
	farm_mend(&f)
	testing.expect(t, !f.space.rocket && f.coins == 60274)
	space_begin(&f.space)
	f.space.crubels, f.space.world[2], f.space.tiles[3] = 77, 9, {what = 3, crop = 2} // not claimed, and one level too many
	text, ok := goom.save_text(&f)
	back := farm_new()
	testing.expect(t, ok && goom.save_from(text, &back))
	farm_mend(&back)
	testing.expect_value(t, back.space.crubels, 77)
	testing.expect_value(t, back.space.world[2], STEPS_WORLD)
	testing.expect_value(t, back.space.tiles[3], Tile{})
	testing.expect_value(t, back.space.tiles[FIRST_BUBBLE].what, int(Building.Bubble) + 1)
}

// Somebody who looks in every few seconds, builds in a fixed order and buys what is cheapest.
@(test)
test_space_pace :: proc(t: ^testing.T) {space_pace(t, false)}
@(test)
test_space_and_city_pace :: proc(t: ^testing.T) {space_pace(t, true)}

@(private = "file")
space_pace :: proc(t: ^testing.T, city: bool) {
	g := new(Game)
	defer free(g)
	game_init(g, farm_new())
	s := &g.farm.space
	c := &s.city
	made := 0
	levels: [dynamic]Level
	defer delete(levels)
	space_begin(s)
	LOOKS :: 6
	ORDER := [?]Building{.Mine, .Mister, .Bubble, .Lamp, .Mine, .Hive, .Mister, .Home, .Lamp, .Bubble, .Home, .Mister, .Hive, .Home, .Beacon, .Home, .Lamp, .Home, .Beacon, .Home}
	built, all, last := 0, 0, 0
	for sec in 0 ..< 40 * 3600 {
		space_step(s, 1)
		if sec % LOOKS != 0 do continue
		if c.lift {
			had := s.crubels
			for k in Spot do if c.owned[int(k)] do city_collect(g, k)
			desk_work(g)
			uptown_work(g, false)
			if c.owned[int(Spot.Docks)] do for i in 0 ..< ships(c) do if c.ships[i].to == 0 && s.crubels > TRIPS[1].cost * 2 {
				c.ships[i] = {to = 2, left = TRIPS[1].mins * 60}
				s.crubels -= TRIPS[1].cost
			}
			made += s.crubels - had
		}
		r := reaches(s)
		best := 0
		for c, i in SPACE_CROPS do if s.seeds[i] && s.crubels >= c.seed * 4 do best = i
		watered := false
		for &q, i in s.tiles do if q.open {
			if tile_ripe(q) do space_gather(s, i)
			if q.what > 0 {
				s.crubels += int(q.till)
				q.till -= f32(int(q.till))
			} else if q.crop == 0 && r[i].air && s.crubels >= SPACE_CROPS[best].seed {
				s.crubels -= SPACE_CROPS[best].seed
				q.crop, q.grow = best + 1, 0
			}
			if q.crop > 0 && q.wet <= 0 && !watered {
				watered = true
				space_soak(s, i)
			}
		}
		cheap, what := max(int), -1
		for c, i in SPACE_CROPS do if !s.seeds[i] && c.open < cheap do cheap, what = c.open, i
		for u in World_Up do if cost, more := world_price(s, u); more && cost < cheap do cheap, what = cost, 10 + int(u)
		if built < len(ORDER) do if cost, _ := building_price(s, ORDER[built]); cost < cheap do cheap, what = cost, 20
		land := -1
		for i in 0 ..< TILES do if land < 0 && frontier(s, i) do land = i
		if land >= 0 && claim_price(s) < cheap do cheap, what = claim_price(s), 30
		if city {
			if !s.casino.open {
				if DIG_COST < cheap do cheap, what = DIG_COST, 90
			} else do for k in Table do if !s.casino.tables[int(k)] && TABLES[k].cost < cheap do cheap, what = TABLES[k].cost, 90 + int(k)
		}
		if city && !c.lift && cable_ready(s) && CABLE_PARTS[c.cable] < cheap do cheap, what = CABLE_PARTS[c.cable], 40
		if c.lift && !c.top.tram && TRAM_COST < cheap do cheap, what = TRAM_COST, 41
		if c.lift do for k in Spot do if street(k) == .City || c.top.tram {
			if !c.owned[int(k)] {
				if SPOTS_IN_CITY[k].cost < cheap do cheap, what = SPOTS_IN_CITY[k].cost, 50 + int(k)
			} else if cost, more := spot_up_price(c, k); more && cost < cheap do cheap, what = cost, 60 + int(k)
		}
		if c.owned[int(Spot.Hotel)] do for q, i in c.rooms do if !q.open {
			if ROOM_PRICES[i] < cheap do cheap, what = ROOM_PRICES[i], 70 + i
			break
		}
		if c.owned[int(Spot.Embassy)] do for l, i in c.top.friends do if l < len(GIFTS) && GIFTS[l] < cheap do cheap, what = GIFTS[l], 100 + i
		if c.owned[int(Spot.Tower)] do if cost, more := floor_price(c); more && cost < cheap do cheap, what = cost, 110
		if what < 0 {
			all = sec
			break
		}
		if s.crubels < cheap do continue
		switch {
		case what == 110:
			n := floors_n(c)
			c.top.floors[n] = n % 5 == 3 ? 2 : n % 5 == 4 ? 3 : 1
		case what >= 100: c.top.friends[what - 100] += 1
		case what >= 90:
			s.casino.open, s.casino.tables[0], s.casino.tables[what - 90] = true, true, true
			log.infof("casino, table %d after %d min", what - 90, sec / 60)
		case what >= 70: c.rooms[what - 70].open = true
		case what >= 60: c.up[what - 60] += 1
		case what >= 50:
			c.owned[what - 50] = true
			uptown_bought(c, Spot(what - 50))
			if what == 50 do c.rooms[0].open, c.rooms[1].open = true, true
			log.infof("%v after %d min", Spot(what - 50), sec / 60)
		case what == 40:
			c.cable += 1
			c.lift = c.cable == len(CABLE_PARTS)
			log.infof("lift %d/5 after %d min, %.0f%% of the planet", c.cable, sec / 60, planet_done(s) * 100)
		case what == 41:
			c.top.tram = true
			log.infof("tram after %d min", sec / 60)
		case what == 30: s.tiles[land].open = true
		case what == 20:
			k := ORDER[built]
			spot := -1
			for q, i in s.tiles do if q.open && q.what == 0 && (r[i].air == (k != .Bubble && k != .Mine)) && spot < 0 do spot = i
			if spot < 0 do for q, i in s.tiles do if q.open && q.what == 0 && spot < 0 do spot = i
			if k == .Mister {
				best, most := -1, -1
				for c in 0 ..< CORNERS do if corner_free(s, c) {
					n := 0
					for q, i in s.tiles do n += int(q.open && !r[i].water && mister_wets(c, i))
					if n > most do best, most = c, n
				}
				s.misters[best] = true
				built += 1
				break
			}
			if spot < 0 do continue
			s.tiles[spot] = {open = true, what = int(k) + 1}
			built += 1
		case what >= 10:
			s.world[what - 10] += 1
			if world_done(s) % 4 == 0 do log.infof("world %d/16 after %d min", world_done(s), sec / 60)
		case:
			s.seeds[what] = true
			log.infof("%s after %d min", SPACE_CROPS[what].name, sec / 60)
			if what == 6 do last = sec
		}
		s.crubels -= cheap
		name := what == 110 ? "floor" : what >= 100 ? "gift" : what >= 90 ? "casino" : what == 30 ? "land" : what == 20 ? "building" : what >= 70 ? "room" : what >= 60 ? "city upgrade" : what >= 50 ? "city building" : what == 41 ? "tram" : what == 40 ? "lift" : what >= 10 ? "world" : "crop"
		append(&levels, Level{name, sec, cheap})
	}
	longest := levels_log(city ? "space and city" : "space alone", levels[:])
	if city do testing.expect(t, longest <= 30)
	log.infof("with the city: %v; it made %d", city, made)
	night := s^
	for i in 0 ..< AWAY_MOST do space_step(&night, 1, i < DRONE_SHIFT)
	waits := 0
	for q in night.tiles do waits += int(q.till)
	log.infof("everything after %d min; then a night brings %d, and %d wait", all / 60, night.crubels - s.crubels, waits)
	testing.expect(t, last > 60 * 60)
	testing.expect(t, all > last && all < 20 * 3600)
}
