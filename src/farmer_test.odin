package cornerfield

import "core:encoding/json"
import "core:testing"
import goom "../../goomengine/goom"

@(private = "file")
hired :: proc(lvl: int) -> ^Game {
	g := new(Game)
	game_init(g, farm_new())
	g.dry_for = 1e9
	g.farm.up[int(Upgrade.Farmer)] = lvl
	return g
}
@(private = "file")
wait :: proc(g: ^Game, secs: f32) {
	for _ in 0 ..< int(secs * 60) do update(g, DT, {mouse = {-50, -50}})
}

@(test)
test_farmer_learns_in_steps :: proc(t: ^testing.T) {
	for lvl in 0 ..= 3 {
		g := hired(lvl)
		defer free(g)
		g.farm.plots[1] = {open = true, crop = 0}
		g.farm.plots[2] = {open = true, crop = 1, grow = 1}
		wait(g, 12)
		testing.expect_value(t, g.farm.plots[1].grow > 0, lvl >= 1)
		testing.expect_value(t, g.farm.plots[2].crop != 1, lvl >= 2)
		testing.expect_value(t, g.farm.coins, lvl >= 2 ? 8 : 0) // nine, less the farmer's one
		planted := 0
		for p in g.farm.plots do planted += int(p.crop >= 0)
		testing.expect_value(t, planted > 2, lvl >= 3)
	}
}

@(test)
test_farmer_plants_the_seed_in_hand :: proc(t: ^testing.T) {
	g := hired(3)
	defer free(g)
	g.farm.seeds[2], g.farm.seed, g.farm.coins = true, 2, 17 // two tomatoes and no more
	wait(g, 25)
	n: [len(CROPS)]int
	for p in g.farm.plots do if p.crop >= 0 do n[p.crop] += 1
	testing.expect_value(t, n[2], 2)
	testing.expect_value(t, n[0], 4) // radishes for the rest: they are free
	testing.expect(t, g.farm.coins >= 1)
}

@(test)
test_farmer_rests_when_told :: proc(t: ^testing.T) {
	g := hired(3)
	defer free(g)
	update(g, DT, goom.click_at(farmer_rect(&g.hand)))
	testing.expect(t, g.farm.resting)
	wait(g, 10)
	testing.expect(t, farmer_sits(&g.hand))
	for p in g.farm.plots do testing.expect(t, p.crop < 0)
	update(g, DT, goom.click_at(farmer_rect(&g.hand)))
	wait(g, 10)
	testing.expect(t, !g.farm.resting && g.farm.plots[1].crop == 0)
}

@(test)
test_hiring :: proc(t: ^testing.T) {
	g := hired(0)
	defer free(g)
	g.farm.coins = 100
	update(g, DT, goom.click_at(STALL))
	update(g, DT, goom.click_at(card_rect(.Farmer)))
	testing.expect(t, level(&g.farm, .Farmer) == 1 && g.farm.coins == 0 && !g.open)
	testing.expect(t, g.hand.at.x > 170) // comes from the stall
	wait(g, 10)
	testing.expect(t, farmer_sits(&g.hand)) // nothing to do yet
}

@(test)
test_farmer_works_while_away :: proc(t: ^testing.T) {
	f := farm_new()
	f.up[int(Upgrade.Farmer)] = 3
	farm_away(&f, 3600)
	testing.expect(t, f.picked[0] > 60 && f.coins == f.picked[0] * 2 && !f.resting)
	g := f
	farm_away(&g, 3 * 3600)
	testing.expect(t, g.coins - f.coins < f.coins * 3 / 2) // one shift, however long it was
	f.resting = true
	was := f.coins
	farm_away(&f, 3600)
	testing.expect_value(t, f.coins, was)
}

// A save from before there was a farmer.
@(test)
test_old_save :: proc(t: ^testing.T) {
	f := farm_new()
	err := json.unmarshal(transmute([]byte)string(`{"version":1,"coins":78,"up":[2,2,1,1,1,4],"spots":[true,false,false,true,true,true,false,false]}`), &f, allocator = context.temp_allocator)
	farm_mend(&f)
	testing.expect(t, err == nil && f.coins == 78 && f.up == {2, 2, 1, 1, 1, 4, 0})
}
