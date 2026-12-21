package cornerfield

import "core:testing"
import goom "../../goomengine/goom"
import rl "vendor:raylib"

DT :: f32(1.0 / 60)

@(private = "file")
fresh :: proc() -> ^Game {
	g := new(Game)
	game_init(g, farm_new())
	g.dry_for = 1e9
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
test_a_radish :: proc(t: ^testing.T) {
	g := fresh()
	defer free(g)
	click(g, plot_rect(1))
	testing.expect_value(t, g.farm.plots[1].crop, 0)
	wait(g, 5)
	testing.expect_value(t, g.farm.plots[1].grow, 0) // dry: nothing happens
	click(g, plot_rect(1))
	wait(g, 21)
	testing.expect(t, ripe(g.farm.plots[1]))
	click(g, plot_rect(1))
	testing.expect_value(t, g.farm.coins, 2)
	testing.expect_value(t, g.farm.plots[1].crop, -1)
	testing.expect_value(t, g.due, 2) // still flying
	wait(g, 1)
	testing.expect_value(t, g.due, 0)
}

@(test)
test_dragging_does_one_thing :: proc(t: ^testing.T) {
	g := fresh()
	defer free(g)
	update(g, DT, goom.click_at(plot_rect(1)))
	for i in 1 ..= 3 do update(g, DT, {mouse = plot_middle(i), down = true})
	for i in 1 ..= 3 do testing.expect_value(t, g.farm.plots[i].crop, 0)
	update(g, DT, {mouse = plot_middle(1), down = true})
	testing.expect_value(t, g.farm.plots[1].wet, 0) // the hand that plants doesn't water
}

@(test)
test_buying :: proc(t: ^testing.T) {
	g := fresh()
	defer free(g)
	click(g, plot_rect(0))
	testing.expect(t, !g.farm.plots[0].open) // no coins
	click(g, pouch_rect(1))
	testing.expect(t, !g.farm.seeds[1] && g.farm.seed == 0)
	g.farm.coins = 15 + 25 + 40
	click(g, plot_rect(0))
	click(g, pouch_rect(1))
	testing.expect(t, g.farm.plots[0].open && g.farm.seeds[1] && g.farm.seed == 1)
	click(g, STALL)
	testing.expect(t, g.open)
	click(g, card_rect(.Tilth))
	testing.expect_value(t, level(&g.farm, .Tilth), 1)
	testing.expect_value(t, g.farm.coins, 0)
	click(g, card_rect(.Mulch))
	testing.expect_value(t, level(&g.farm, .Mulch), 0)
}

@(test)
test_sprinkler :: proc(t: ^testing.T) {
	g := fresh()
	defer free(g)
	g.farm.coins = 80
	click(g, STALL)
	click(g, card_rect(.Sprinkler))
	testing.expect(t, g.placing && g.farm.coins == 80) // paid for where it lands
	click(g, spot_rect(1))
	testing.expect(t, g.farm.spots[1] && g.farm.coins == 0 && !g.placing)
	wait(g, 3)
	for i in 0 ..< PLOTS {
		gets := i == 1 || i == 2 || i == 6 || i == 7
		testing.expect_value(t, g.farm.plots[i].wet > 0, gets && g.farm.plots[i].open)
	}
}

@(test)
test_away_and_mending :: proc(t: ^testing.T) {
	f := farm_new()
	f.plots[1] = {open = true, crop = 1, wet = 1}
	f.plots[2] = {open = true, crop = 0, wet = 1}
	farm_away(&f, 1e6)
	testing.expect(t, ripe(f.plots[2])) // one watering is enough for a radish
	testing.expect(t, !ripe(f.plots[1]) && f.plots[1].grow > .8) // not quite for a carrot
	for &s in f.spots do s = true
	farm_mend(&f)
	farm_away(&f, 600)
	testing.expect(t, ripe(f.plots[1]))
	f.plots[3].crop, f.seed, f.up[0], f.scale = 99, -4, 77, 0
	farm_mend(&f)
	testing.expect(t, f.plots[3].crop == -1 && f.seed == 0 && f.up[0] == 4 && f.scale == 1 && f.up[5] == SPOTS)
}

@(test)
test_every_spot_and_card_can_be_reached :: proc(t: ^testing.T) {
	g := fresh()
	defer free(g)
	testing.expect(t, !solid(g, {120, 30})) // the sky lets clicks through
	g.open = true
	for u in Upgrade {
		r := card_rect(u)
		testing.expect(t, goom.point_in({r.x, r.y}, PANEL) && goom.point_in({r.x + r.width, r.y + r.height}, PANEL))
		testing.expect(t, solid(g, {r.x + 5, r.y + 5}))
	}
	for i in 0 ..< 8 do testing.expect(t, pouch_rect(i).x + 20 < W)
}
