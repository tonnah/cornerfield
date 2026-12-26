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
	g.farm.car = true
	return g
}
@(private = "file")
click :: proc(g: ^Game, r: rl.Rectangle) {
	update(g, DT, goom.click_at(r))
	update(g, DT, {mouse = {r.x + r.width / 2, r.y + r.height / 2}, released = true})
}
@(private = "file")
wait :: proc(g: ^Game, secs: f32) {
	for _ in 0 ..< int(secs * 60) do update(g, DT, {mouse = {-50, -50}})
}

@(test)
test_the_car :: proc(t: ^testing.T) {
	g := fresh()
	defer free(g)
	g.farm.car, g.farm.coins = false, CAR_COST - 1
	click(g, car_rect(.Farm))
	testing.expect(t, !g.farm.car)
	g.farm.coins = CAR_COST
	click(g, car_rect(.Farm))
	testing.expect(t, g.farm.car && g.farm.coins == 0 && g.trip == 0)
	click(g, car_rect(.Farm))
	testing.expect(t, g.trip > 0 && g.at == .Farm && car_left(g))
	click(g, plot_rect(1)) // nobody is there to plant
	testing.expect_value(t, g.farm.plots[1].crop, -1)
	wait(g, TRIP + .1)
	testing.expect(t, g.at == .Town && g.trip == 0 && car_x(g) == CAR_TOWN.x)
	click(g, plot_rect(1)) // a building stands there now
	testing.expect_value(t, g.farm.plots[1].crop, -1)
	click(g, car_rect(.Town))
	wait(g, TRIP + .1)
	testing.expect(t, g.at == .Farm && g.trip == 0 && car_x(g) == CAR_FARM.x)
}

@(test)
test_a_business :: proc(t: ^testing.T) {
	g := fresh()
	defer free(g)
	f := &g.farm
	g.at, f.coins = .Town, 2500 + 750
	click(g, firm_rect(.Bakery))
	testing.expect(t, g.open && g.board == .Firm && g.visit == .Bakery)
	click(g, FIRM_BUY)
	testing.expect(t, f.firms[0].owned && f.coins == 750)
	click(g, firm_row(0))
	testing.expect(t, f.firms[0].up == {1, 0, 0} && f.coins == 0)
	testing.expect_value(t, goom.ui_wrong(&g.menu, {W, H}), "")
	click(g, firm_row(1)) // no coins
	testing.expect_value(t, f.firms[0].up[1], 0)
	f.ask_in = 1e6
	wait(g, 20)
	click(g, firm_rect(.Bakery))
	testing.expect(t, f.coins >= 38 && f.coins <= 40 && f.firms[0].till < 1) // 1.95 a second
	wait(g, 1.5)
	testing.expect_value(t, g.due, 0) // all landed on the sign
}

@(test)
test_tills_fill_up_and_stop :: proc(t: ^testing.T) {
	f := farm_new()
	f.firms[0] = {owned = true}
	farm_away(&f, 300)
	testing.expect(t, abs(f.firms[0].till - 450) < 1)
	farm_away(&f, AWAY_MOST)
	testing.expect(t, abs(f.firms[0].till - 900) < 1 && till_full(&f, .Bakery) && f.coins == 0)
	f.firms[0].shut = STRIKE_SECS
	f.firms[0].till = 0
	farm_away(&f, STRIKE_SECS)
	testing.expect_value(t, f.firms[0].till, 0)
}

@(test)
test_choices :: proc(t: ^testing.T) {
	for good in ([2]bool{true, false}) {
		g := fresh()
		defer free(g)
		f := &g.farm
		f.firms[0], f.coins, f.ask_in = {owned = true}, 1000, 1
		wait(g, 2)
		testing.expect(t, f.choice > 0 && g.open && g.board == .Choice)
		update(g, DT, {mouse = {-50, -50}, right = true})
		click(g, STALL)
		testing.expect(t, g.open && g.board == .Choice) // there is no way round it
		click(g, plot_rect(1)) // but the farm goes on
		testing.expect_value(t, f.plots[1].crop, 0)

		again := new(Game) // nor is closing the game one
		defer free(again)
		game_init(again, f^)
		update(again, DT, {mouse = {-50, -50}})
		testing.expect(t, again.open && again.board == .Choice && again.farm.stake == f.stake)

		c := CHOICES[f.choice - 1]
		n := side_coins(f, good ? c.good : c.bad)
		click(g, side_rect(good == g.swap ? 1 : 0))
		testing.expect(t, f.choice == 0 && g.open && g.board == .Told && n >= 10)
		testing.expect_value(t, f.coins, good ? 1000 - n : 1000 + n)
		testing.expect_value(t, f.moral, good ? c.good.moral : -c.bad.moral)
		testing.expect(t, f.ask_in >= ASK_LEAST - 1)
		wait(g, 4)
		testing.expect(t, !g.open && abs(g.needle - f32(f.moral)) < .1)
	}
}

@(test)
test_nobody_asks_who_owns_nothing :: proc(t: ^testing.T) {
	g := fresh()
	defer free(g)
	wait(g, 30)
	testing.expect(t, g.farm.choice == 0 && !g.open)
}

// Every choice turns up once before any comes again, and only from businesses one has.
@(test)
test_choices_take_turns :: proc(t: ^testing.T) {
	f := farm_new()
	for &s in f.firms do s.owned = true
	for _ in 0 ..< 3 {
		seen: [len(CHOICES)]int
		for _ in CHOICES {
			testing.expect(t, choice_next(&f))
			seen[f.choice - 1] += 1
		}
		for n in seen do testing.expect_value(t, n, 1)
	}
	f.firms, f.heard = {}, 0
	testing.expect(t, !choice_next(&f))
	f.firms[1].owned = true
	for _ in 0 ..< 40 {
		choice_next(&f)
		who := CHOICES[f.choice - 1].firm
		testing.expect(t, who == ANY || who == 1)
	}
	for c in CHOICES do testing.expect(t, c.good.mins > 0 && c.bad.mins > 0 && c.good.moral > 0 && c.bad.moral > 0)
}

@(test)
test_giving_what_there_is :: proc(t: ^testing.T) {
	f := farm_new()
	f.coins = 30
	f.firms[0], f.firms[1] = {owned = true, till = 50}, {owned = true, till = 100}
	testing.expect_value(t, give(&f, 100), 100)
	testing.expect(t, f.coins == 0 && f.firms[0].till == 0 && f.firms[1].till == 80)
	testing.expect_value(t, give(&f, 500), 80)
	testing.expect_value(t, wealth(&f), 0)
}

@(test)
test_both_sides_have_their_price :: proc(t: ^testing.T) {
	for m, i in ([7]int{-80, -50, -20, 19, 20, 50, 80}) do testing.expect_value(t, tier(m) + 3, i)
	f := farm_new()
	f.firms[0] = {owned = true}
	radish, pays, holds := sells(&f, 3), firm_pays(&f, .Bakery), firm_holds(&f, .Bakery)
	f.moral = 85
	testing.expect(t, sells(&f, 3) > radish && firm_pays(&f, .Bakery) < pays && firm_holds(&f, .Bakery) > holds)
	good := f
	for q in ([2]^Farm{&good, &f}) do q.plots[1] = {open = true, crop = 1, wet = 1}
	f.moral = -85
	testing.expect(t, sells(&f, 3) < radish && firm_pays(&f, .Bakery) > pays && firm_price(&f, .Bank) < 150000)
	h: Hand
	for _ in 0 ..< 20 {
		farm_step(&good, &h, 1)
		farm_step(&f, &h, 1)
	}
	testing.expect(t, good.plots[1].grow > f.plots[1].grow * 1.1)
	// the neighbours
	good.plots[2] = {open = true, crop = 1}
	farm_away(&good, HELP_EVERY + 1)
	testing.expect(t, good.plots[2].grow > 0)
	f.plots[2] = {open = true, crop = 1}
	farm_away(&f, HELP_EVERY + 1)
	testing.expect_value(t, f.plots[2].grow, 0)
}

@(test)
test_trouble :: proc(t: ^testing.T) {
	g := fresh()
	defer free(g)
	f := &g.farm
	strikes, thefts := 0, 0
	for _ in 0 ..< 60 {
		f.moral, f.firms = -90, {}
		f.firms[2] = {owned = true, till = 100}
		trouble(g)
		strikes += int(f.firms[2].shut > 0)
		thefts += int(f.firms[2].till == 50)
	}
	testing.expect(t, strikes > 5 && thefts > 5 && strikes + thefts == 60)
	f.firms[2].shut = 0
	f.moral, f.ask_in, g.trouble = 60, 1e6, 0 // and nothing of it to somebody who is liked
	wait(g, 5)
	testing.expect_value(t, g.trouble, 0)
}

// The user's farm from before there was a town, and one that was tampered with.
@(test)
test_save_without_a_town :: proc(t: ^testing.T) {
	f := farm_new()
	testing.expect(t, goom.save_from(string(`{"version":1,"coins":1841,"up":[4,2,3,2,1,5,3],"seeds":[true,true,true,true,true,true,true,false],"seed":6}`), &f))
	farm_mend(&f)
	testing.expect(t, f.coins == 1841 && !f.car && f.moral == 0 && f.choice == 0)
	f.firms[1], f.moral, f.choice = {owned = true, up = {9, -2, 1}, till = -5}, 700, 1 // the bakery's, which is not theirs
	farm_mend(&f)
	testing.expect(t, f.car && f.moral == 100 && f.choice == 0 && f.firms[1].up == {3, 0, 1} && f.firms[1].till == 0)

	was := f
	was.choice, was.stake, was.heard, was.moral = 5, 123.5, 77, -43
	text, ok := goom.save_text(&was)
	back := farm_new()
	testing.expect(t, ok && goom.save_from(text, &back))
	testing.expect_value(t, back, was)
}

// How long the town takes to earn, for a saint, a crook, and somebody in between who all empty the tills every five minutes.
@(test)
test_town_pace :: proc(t: ^testing.T) {
	took: [3]int
	WAYS := [3]string{"saint", "crook", "nobody"}
	for way in 0 ..< 3 {
		f := farm_new()
		f.car, f.firms[0].owned = true, true
		f.coins = 0
		FARM :: 12 // what the farm brings in a second meanwhile, before anybody has an opinion
		part: f32
		until_asked := ASK_FIRST
		for s in 1 ..< 100 * 3600 {
			town_step(&f, 1)
			part += FARM * FARM_SELLS[standing(&f)] * (1 + gives(&f, .Sells))
			until_asked -= 1
			if until_asked == 0 {
				until_asked = 9 * 60
				choice_next(&f)
				c := CHOICES[f.choice - 1]
				if way == 0 {
					give(&f, side_coins(&f, c.good))
					f.moral = min(f.moral + c.good.moral, 100)
				} else if way == 1 {
					f.coins += side_coins(&f, c.bad)
					f.moral = max(f.moral - c.bad.moral, -100)
				}
			}
			if s % 300 != 0 do continue
			f.coins += int(part)
			part = 0
			for &q in f.firms {
				f.coins += int(q.till)
				q.till = 0
			}
			for {
				best, what := max(int), -1
				for q, k in f.firms {
					if !q.owned {
						if p := firm_price(&f, Firm(k)); p < best do best, what = p, k * 10 + 9
						continue
					}
					for j in 0 ..< 3 do if p, more := up_price(&f, Firm(k), j); more && p < best do best, what = p, k * 10 + j
				}
				if what < 0 {
					took[way] = s
					break
				}
				if f.coins < best do break
				f.coins -= best
				if what % 10 == 9 {
					f.firms[what / 10].owned = true
					log.infof("%s: %v after %d min", WAYS[way], Firm(what / 10), s / 60)
				} else do f.firms[what / 10].up[what % 10] += 1
			}
			if took[way] > 0 do break
		}
		log.infof("%s: all of it after %d min, morality %d", WAYS[way], took[way] / 60, f.moral)
	}
	testing.expect(t, took[0] > 0 && took[1] > 0 && took[1] < took[2] && took[2] < took[0]) // power corrupts
	testing.expect(t, took[0] < took[1] * 5 / 2) // but being good is no dead end
}
