package cornerfield

import "core:log"
import "core:testing"

// Somebody who looks in every few seconds and buys whatever they can: how long until they have it all?
// Shows the pace after changing the numbers at the top of game.odin.
@(test)
test_pace :: proc(t: ^testing.T) {
	f := farm_new()
	h := hand_new()
	first, last, all: int
	LOOKS :: 6 // seconds between looking in
	for s in 0 ..< 60 * 3600 {
		farm_step(&f, &h, 1)
		if s % LOOKS != 0 do continue
		best := 0
		for c, i in CROPS do if f.seeds[i] && f.coins >= c.seed * 4 do best = i
		watered := false
		for &p, i in f.plots do if p.open {
			if ripe(p) {
				f.coins += CROPS[p.crop].sells
				p.crop, p.grow = -1, 0
			}
			if p.crop < 0 && f.coins >= CROPS[best].seed {
				f.coins -= CROPS[best].seed
				p.crop = best
			}
			if thirsty(p) && !watered { // one can a look
				watered = true
				for &q, j in f.plots do if q.open && can_reaches(level(&f, .Can), i, j) do q.wet = 1
			}
		}
		// the cheapest thing there is to buy
		cheap, what := max(int), -1
		for c, i in CROPS do if !f.seeds[i] && c.open < cheap do cheap, what = c.open, i
		for u in Upgrade do if cost, more := price(&f, u); more && cost < cheap do cheap, what = cost, 10 + int(u)
		land := -1
		for p, i in f.plots do if !p.open && land < 0 do land = i
		if land >= 0 && land_price(&f) < cheap do cheap, what = land_price(&f), 100
		if what < 0 {
			all = s
			break
		}
		if f.coins < cheap do continue
		f.coins -= cheap
		if what == 100 do f.plots[land].open = true
		else if what >= 10 {
			f.up[what - 10] += 1
			if what - 10 == int(Upgrade.Sprinkler) do for &on in f.spots do if !on {
				on = true
				break
			}
		} else {
			f.seeds[what] = true
			log.infof("%s after %d min", CROPS[what].name, s / 60)
			night := f // what the farmer makes of eight hours with the game shut
			night.seed = what
			before, l := night.coins, level(&f, .Farmer)
			farm_away(&night, AWAY_MOST)
			log.infof("   farmer %d, a night brings %d", l, night.coins - before)
			if what == 1 do first = s
			if what == 7 do last = s
		}
	}
	log.infof("everything after %d min", all / 60)
	testing.expect(t, first > 20 && first < 5 * 60)
	testing.expect(t, last > 90 * 60)
	testing.expect(t, all > last && all < 30 * 3600)
}
