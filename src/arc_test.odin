package cornerfield

import "core:log"
import "core:testing"

// The whole of the game, from the first radish to the finished city, by somebody who always buys the cheapest thing there is.
// Every purchase is a level. What this is for: no long stretch without one, and none where they rain down.

Level :: struct {
	name: string,
	at:   int, // seconds
	cost: int,
}

@(private = "file")
arc :: proc(later: int, levels: ^[dynamic]Level) {
	left_earth := 0
	g := new(Game)
	defer free(g)
	game_init(g, farm_new())
	f := &g.farm
	for sec in 1 ..< 200 * 3600 {
		look := sec < 3600 ? 6 : later
		ROUND := max(look, 300) // to town and through the barn
		farm_step(f, &g.hand, 1)
		if sec % look != 0 do continue
		best := 0
		for c, i in CROPS do if f.seeds[i] && f.coins >= c.seed * 4 do best = i
		f.seed = best
		cans := look > 60 ? PLOTS : 1
		for &p, i in f.plots do if p.open {
			if ripe(p) {
				f.coins += sells(f, p.crop)
				p.crop, p.grow = -1, 0
			}
			if p.crop < 0 && f.coins >= CROPS[best].seed {
				f.coins -= CROPS[best].seed
				p.crop = best
			}
			if thirsty(p) && cans > 0 {
				cans -= 1
				for &q, j in f.plots do if q.open && can_reaches(level(f, .Can), i, j) do q.wet = 1
			}
		}
		if sec % ROUND == 0 {
			for &q in f.firms {
				f.coins += int(q.till)
				q.till = 0
			}
			for &b in f.herd do if b.kind > 0 {
				f.coins += int(b.made) * beast_pays(f, Beast(b.kind - 1))
				b.made -= f32(int(b.made))
			}
		}
		for {
			cheap, what, name := max(int), -1, ""
			offer :: proc(cheap, what: ^int, name: ^string, cost, k: int, n: string) {if cost < cheap^ do cheap^, what^, name^ = cost, k, n}
			for c, i in CROPS do if !f.seeds[i] do offer(&cheap, &what, &name, c.open, i, c.name)
			for u in Upgrade do if cost, more := price(f, u); more do offer(&cheap, &what, &name, cost, 100 + int(u), UPGRADES[u].name)
			land := -1
			for p, i in f.plots do if !p.open && land < 0 do land = i
			if land >= 0 do offer(&cheap, &what, &name, land_price(f), 200, "Bed")
			for k in Beast do if cost, more := beast_price(f, k); more do offer(&cheap, &what, &name, cost, 300 + int(k), BEASTS[k].name)
			for u in Pen_Up do if cost, more := pen_price(f, u); more do offer(&cheap, &what, &name, cost, 400 + int(u), PEN_UPS[u].name)
			if !f.car do offer(&cheap, &what, &name, CAR_COST, 500, "Car")
			else do for k in Firm {
				if !f.firms[int(k)].owned do offer(&cheap, &what, &name, firm_price(f, k), 600 + int(k), FIRMS[k].name)
				else do for up, j in FIRMS[k].ups do if cost, more := up_price(f, k, j); more do offer(&cheap, &what, &name, cost, 700 + int(k) * 10 + j, up.name)
			}
			if rocket_ready(f) do offer(&cheap, &what, &name, ROCKET_PARTS[f.parts], 800, "Rocket")
			if what < 0 {
				left_earth = sec
				break
			}
			if f.coins < cheap do break
			f.coins -= cheap
			append(levels, Level{name, sec, cheap})
			switch what / 100 {
			case 0: f.seeds[what] = true
			case 1:
				f.up[what - 100] += 1
				if what == 100 + int(Upgrade.Sprinkler) do for &on in f.spots do if !on {
					on = true
					break
				}
			case 2: f.plots[land].open = true
			case 3: for &b in f.herd do if b.kind == 0 {
				b.kind = what - 300 + 1
				break
			}
			case 4: f.pen[what - 400] += 1
			case 5: f.car = true
			case 8:
				f.parts += 1
				log.infof("rocket %d/10 after %d min, %.0f%% of the farm", f.parts, sec / 60, farm_done(f) * 100)
			case 6: f.firms[what - 600].owned = true
			case 7: f.firms[(what - 700) / 10].up[(what - 700) % 10] += 1
			}
		}
		if left_earth > 0 do break
	}
}

// Levels in each half hour, and the stretches without any. The longest of those, in minutes.
levels_log :: proc(way: string, levels: []Level) -> (longest: int) {
	many: [80]int
	was := 0
	for l, i in levels {
		many[min(l.at / 1800, len(many) - 1)] += 1
		gap := (l.at - was) / 60
		if gap > 25 do log.infof("%s: %d min without a level before %s (%d) at %d min", way, gap, l.name, l.cost, l.at / 60)
		if i > 0 do longest = max(longest, gap)
		was = l.at
	}
	log.infof("%s: %d levels in %d min; by the half hour %v", way, len(levels), was / 60, many[:min(was / 1800 + 1, len(many))])
	return
}

@(test)
test_the_whole_arc :: proc(t: ^testing.T) {
	WAYS := [2]string{"attentive", "hidden, a look every 20 min after the first hour"}
	LOOK := [2]int{6, 1200}
	for way, w in WAYS {
		levels: [dynamic]Level
		defer delete(levels)
		arc(LOOK[w], &levels)
		longest := levels_log(way, levels[:])
		testing.expect(t, longest <= (w == 0 ? 25 : 45))
	}
}
