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
pasture :: proc(kinds: ..Beast) -> ^Game {
	g := fresh()
	g.at = .Pasture
	g.farm.coins = 0
	for k, i in kinds do g.farm.herd[i].kind = int(k) + 1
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
test_there_and_back_through_the_barn :: proc(t: ^testing.T) {
	g := fresh()
	defer free(g)
	click(g, middle(SHED))
	stay(g, 1)
	testing.expect_value(t, g.at, At.Pasture)
	click(g, middle(BARN))
	stay(g, 1)
	testing.expect_value(t, g.at, At.Farm)
}

@(test)
test_buying_and_collecting :: proc(t: ^testing.T) {
	g := pasture()
	defer free(g)
	f := &g.farm
	click(g, middle(pen_card(0)))
	testing.expect_value(t, beast_count(f, .Hen), 0)
	f.coins = 1e6
	for _ in 0 ..< 20 do click(g, middle(pen_card(0)))
	testing.expect_value(t, beast_count(f, .Hen), BEASTS[.Hen].most)
	_, more := beast_price(f, .Hen)
	testing.expect(t, !more)
	click(g, middle(pen_card(4)))
	testing.expect_value(t, pen_level(f, .Clover), 1)

	f.herd = {}
	f.herd[3] = {int(Beast.Goat) + 1, 2.5}
	f.coins = 0
	click(g, middle(beast_rect(g, 3)))
	testing.expect_value(t, f.coins, BEASTS[.Goat].pays * 2)
	testing.expect(t, f.herd[3].made < 1)
	click(g, middle(beast_rect(g, 3)))
	testing.expect_value(t, f.coins, BEASTS[.Goat].pays * 2)
}

@(test)
test_away_fills_but_takes_nobody :: proc(t: ^testing.T) {
	f := farm_new()
	for &b in f.herd[:4] do b.kind = 1
	farm_away(&f, AWAY_MOST)
	testing.expect_value(t, beast_count(&f, .Hen), 4)
	testing.expect_value(t, f.herd[0].made, HOLDS)
}

@(test)
test_a_fox_takes_some :: proc(t: ^testing.T) {
	g := pasture(.Hen, .Hen, .Hen, .Hen, .Hen, .Cow, .Goat)
	defer free(g)
	raid_begin(g, .Fox)
	stay(g, PROWL_SECS - 1)
	testing.expect_value(t, beast_count(&g.farm, .Hen), 5)
	stay(g, 60)
	testing.expect_value(t, beast_count(&g.farm, .Hen), 5 - PROWLERS[.Fox].takes)
	testing.expect(t, beast_count(&g.farm, .Cow) == 1 && beast_count(&g.farm, .Goat) == 1)
	testing.expect_value(t, g.raid.phase, Raid_Phase.None)
}

@(test)
test_the_hand_gets_one_back :: proc(t: ^testing.T) {
	g := pasture(.Sheep, .Sheep)
	defer free(g)
	raid_begin(g, .Coyote)
	for _ in 0 ..< 2000 {
		stay(g, .1)
		if g.raid.phase == .Drag do break
	}
	testing.expect_value(t, beast_count(&g.farm, .Sheep), 1)
	click(g, g.raid.at - {0, 6})
	testing.expect_value(t, beast_count(&g.farm, .Sheep), 2)
	testing.expect_value(t, g.raid.phase, Raid_Phase.Hunt)
	click(g, g.raid.at - {0, 6})
	click(g, g.raid.at - {0, 6})
	testing.expect_value(t, g.raid.phase, Raid_Phase.Flee)
	stay(g, 10)
	testing.expect_value(t, g.raid.phase, Raid_Phase.None)
	testing.expect_value(t, beast_count(&g.farm, .Sheep), 2)
}

// How many are lost in a raid nobody sees to, by the dog's level.
@(test)
test_a_dog_is_worth_having :: proc(t: ^testing.T) {
	lost: [Prowler][4]int
	RAIDS :: 40
	for who in Prowler do for dog in 0 ..< 4 do for _ in 0 ..< RAIDS {
		g := who == .Fox ? pasture(.Hen, .Hen, .Hen, .Hen, .Hen) : pasture(.Goat, .Sheep, .Goat, .Sheep, .Goat)
		g.farm.pen[int(Pen_Up.Dog)] = dog
		raid_begin(g, who)
		for g.raid.phase != .None do stay(g, .5)
		for b in g.farm.herd[:5] do lost[who][dog] += int(b.kind == 0)
		free(g)
	}
	for who in Prowler do log.infof("%v, %d raids: %v lost, by the dog's level", who, RAIDS, lost[who])
	for who in Prowler do testing.expect(t, lost[who][3] < lost[who][1] && lost[who][1] < lost[who][0] && lost[who][0] == RAIDS * PROWLERS[who].takes)
}

@(test)
test_raids_only_while_somebody_is_about :: proc(t: ^testing.T) {
	g := pasture(.Hen, .Hen, .Hen)
	defer free(g)
	for _ in 0 ..< 20 * 3600 do update(g, .05, goom.Input{mouse = {-50, -50}}) // an hour
	testing.expect_value(t, beast_count(&g.farm, .Hen), 3)
	raids := 0
	for _ in 0 ..< 3600 {
		was := g.raid.phase
		stay(g, 1)
		if was == .None && g.raid.phase != .None do raids += 1
		for &b in g.farm.herd[:3] do b.kind = 1
	}
	testing.expect(t, raids >= 5 && raids <= 13)
	log.infof("%d raids in an hour", raids)
}

// Each earns itself back in a time that makes sense, the dearer the later.
@(test)
test_beasts_pay :: proc(t: ^testing.T) {
	f := farm_new()
	last: f32
	for k in Beast {
		mins := f32(BEASTS[k].cost) / (f32(beast_pays(&f, k)) / beast_secs(&f, k)) / 60
		log.infof("%v: back after %.0f min; all of them bring %.1f a second", k, mins, f32(BEASTS[k].most * beast_pays(&f, k)) / beast_secs(&f, k))
		testing.expect(t, mins > last && mins < 60)
		last = mins
	}
	n := 0
	for k in Beast do n += BEASTS[k].most
	testing.expect_value(t, n, HERD)
}

@(test)
test_saving_the_herd :: proc(t: ^testing.T) {
	f := farm_new()
	testing.expect(t, goom.save_from(string(`{"version":1,"coins":1841,"car":true}`), &f))
	farm_mend(&f)
	for b in f.herd do testing.expect_value(t, b.kind, 0)
	for &b in f.herd do b = {4, 99}
	f.herd[0].kind, f.pen = 77, {9, -1, 2}
	farm_mend(&f)
	testing.expect(t, f.herd[0].kind == 0 && beast_count(&f, .Cow) == BEASTS[.Cow].most && f.pen == {4, 0, 2} && f.herd[1].made == HOLDS)
	text, ok := goom.save_text(&f)
	back := farm_new()
	testing.expect(t, ok && goom.save_from(text, &back))
	testing.expect_value(t, back, f)
}
