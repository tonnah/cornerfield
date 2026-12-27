package cornerfield

import "core:testing"
import goom "../../goomengine/goom"

@(test)
test_hidden_it_goes_on :: proc(t: ^testing.T) {
	g := new(Game)
	defer free(g)
	game_init(g, farm_new())
	f := &g.farm
	f.firms[0].owned = true
	f.ask_in = 1e6
	f.moral = -100 // somebody would like to break in
	f.herd[0].kind = 1
	f.raid_in = 1
	f.plots[1].crop, f.plots[1].wet = 0, 1
	g.about = ABOUT_SECS
	coins := f.coins
	go_hidden(g)
	for _ in 0 ..< 10 * 60 * 9 do hidden_time(g, 1. / 9) // nine minutes, in slow frames
	testing.expect(t, ripe(f.plots[1]))
	testing.expect(t, abs(f.firms[0].till - firm_pays(f, .Bakery) * 600) < 20) // every second of them
	testing.expect_value(t, g.raid.phase, Raid_Phase.None)
	testing.expect_value(t, beast_count(f, .Hen), 1)
	testing.expect_value(t, f.firms[0].shut, 0)
	f.coins += 40 // the farmer sold something
	come_back(g)
	testing.expect_value(t, g.due, f.coins - coins)
	testing.expect(t, !g.hidden)

	go_hidden(g) // and the computer sleeps for an hour
	f.firms[0].till = 0
	hidden_time(g, 3600)
	testing.expect(t, f.firms[0].till > 100)
}

@(test)
test_the_button_that_hides :: proc(t: ^testing.T) {
	g := new(Game)
	defer free(g)
	game_init(g, farm_new())
	update(g, .01, goom.click_at(STALL))
	update(g, .01, {})
	testing.expect_value(t, goom.ui_wrong(&g.menu, {W, H}), "")
	update(g, .01, goom.click_at(setting_rect(.Hide)))
	testing.expect(t, g.hide && !g.quit)
}

@(test)
test_old_saves_and_the_rockets_parts :: proc(t: ^testing.T) {
	f := farm_new()
	testing.expect(t, goom.save_from(string(`{"version":1,"space":{"rocket":true}}`), &f)) // bought when it was one thing
	farm_mend(&f)
	testing.expect_value(t, f.parts, len(ROCKET_PARTS))
	f = farm_new()
	testing.expect(t, goom.save_from(string(`{"version":1,"parts":99}`), &f))
	farm_mend(&f)
	testing.expect(t, f.parts < len(ROCKET_PARTS) && !f.space.rocket)
	sum := 0
	for p in ROCKET_PARTS do sum += p
	testing.expect_value(t, sum, ROCKET_COST)
}
