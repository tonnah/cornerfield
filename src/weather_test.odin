package cornerfield

import "core:strings"
import "core:testing"
import goom "../../goomengine/goom"

TOWNS :: `{"results":[{"name":"Portland","latitude":45.52345,"longitude":-122.67621,"country_code":"US","country":"United States","admin1":"Oregon"},
{"name":"Portland","latitude":43.65737,"longitude":-70.2589,"country_code":"US","country":"United States","admin1":"Maine","elevation":19.0},
{"name":"Portland","latitude":-38.33,"longitude":141.6,"country_code":"AU","country":"Australia","admin1":"Victoria"}],"generationtime_ms":0.2}`

@(test)
test_finds_the_town :: proc(t: ^testing.T) {
	name :: proc(p: ^Place) -> string {return string(p.name[:p.n])}
	p, ok := place_from(TOWNS, "portland")
	testing.expect(t, ok && name(&p) == "Portland, Oregon" && p.lat == 45.5 && p.lon == -122.7)
	for want in ([]string{"Portland, maine", "Portland,ME", "Portland , Maine"}) {
		p, ok = place_from(TOWNS, want)
		testing.expect(t, ok && name(&p) == "Portland, Maine")
	}
	p, ok = place_from(TOWNS, "Portland, AU")
	testing.expect(t, ok && name(&p) == "Portland, Victoria")
	_, ok = place_from(TOWNS, "Portland, France")
	testing.expect(t, !ok)
	_, ok = place_from(`{"generationtime_ms":0.3}`, "Xyzzy")
	testing.expect(t, !ok)
	_, ok = place_from("<html>", "Portland")
	testing.expect(t, !ok)
	testing.expect(t, means("tx", "Texas") && means("ny", "New York") && !means("tx", "Oregon"))
	testing.expect(t, strings.has_prefix(town_url(" São Paulo, Brazil"), "/v1/search?name=S%C3%A3o%20Paulo&"))
}

told :: `{"utc_offset_seconds":3600,"current":{"time":1798124400,"interval":900,"temperature_2m":-3.4,"weather_code":CODE,"cloud_cover":40,"wind_speed_10m":22.0,"wind_direction_10m":245,"snow_depth":null,"is_day":DAY},"daily":{"time":[1798070400],"sunrise":[1798099494],"sunset":[1798127711]}}`

@(test)
test_reads_the_weather :: proc(t: ^testing.T) {
	as :: proc(code: string) -> string {
		s, _ := strings.replace_all(told, "CODE", code, context.temp_allocator)
		s, _ = strings.replace_all(s, "DAY", "0", context.temp_allocator)
		return s
	}
	p: Place
	w, ok := weather_from(as("0"), &p)
	testing.expect(t, ok && w.known && w.rain == 0 && w.cloud == .4 && !w.to_left && w.lies == 0)
	testing.expect(t, abs(p.rise - 9.08) < .02 && abs(p.set - 16.92) < .02) // on that town's clocks
	testing.expect(t, abs(hour_there(p, 1798124400) - 16) < .01)
	w, _ = weather_from(as("65"), &p)
	testing.expect(t, w.rain == 1 && w.cloud >= .6)
	w, _ = weather_from(as("75"), &p)
	testing.expect(t, w.snow == 1 && w.lies > 0 && w.rain == 0)
	w, _ = weather_from(as("95"), &p)
	testing.expect(t, w.thunder && w.rain > 0)
	w, _ = weather_from(as("45"), &p)
	testing.expect(t, w.fog == 1)
	_, ok = weather_from(`{"error":true,"reason":"busy"}`, &p)
	testing.expect(t, !ok)
	// where the sun does not rise both are midnight
	dark, _ := strings.replace_all(as("0"), "1798099494", "1798066800", context.temp_allocator)
	dark, _ = strings.replace_all(dark, "1798127711", "1798066800", context.temp_allocator)
	weather_from(dark, &p)
	for h in 0 ..< 24 do testing.expect_value(t, night(f32(h), p.rise, p.set), 1)
	light, _ := strings.replace_all(dark, `"is_day":0`, `"is_day":1`, context.temp_allocator)
	weather_from(light, &p)
	for h in 0 ..< 24 do testing.expect_value(t, night(f32(h), p.rise, p.set), 0)
}

@(test)
test_sun_and_moon :: proc(t: ^testing.T) {
	testing.expect_value(t, night(12, 8, 16), 0)
	testing.expect_value(t, night(20, 8, 16), 1)
	testing.expect_value(t, night(20, 5, 21.5), 0)
	testing.expect_value(t, night(.3, 3, 24.6), night(24.3, 3, 24.6)) // sets after midnight
	testing.expect(t, night(.3, 3, 24.6) < .6)
	u, up := way_over(12, 8, 16)
	testing.expect(t, up && u == .5)
	_, up = way_over(20, 8, 16)
	testing.expect(t, !up)
	u, up = way_over(0, moon_hours(.5))
	testing.expect(t, up && u == .5) // a full moon is highest at midnight
	_, up = way_over(0, moon_hours(0))
	testing.expect(t, !up)
	testing.expect(t, abs(moon_phase(1735599960) - 0) < .03 || moon_phase(1735599960) > .97) // new on 30 December 2024
	testing.expect(t, abs(moon_phase(1736807220) - .5) < .03) // full on 13 January 2025
}

@(test)
test_weather_on_the_farm :: proc(t: ^testing.T) {
	g := new(Game)
	defer free(g)
	game_init(g, farm_new())
	g.dry_for = 1
	g.farm.plots[1] = {open = true, crop = 1}
	g.sky = {known = true, cloud = 1, snow = 1, lies = 1}
	for _ in 0 ..< 60 * 20 do update(g, DT, {mouse = {-50, -50}})
	testing.expect(t, g.rain == 0 && raining(g) == 0 && g.air.snow > .9) // no made-up showers when the weather is known
	testing.expect_value(t, g.farm.plots[1].wet, 0)
	g.sky = {known = true, cloud = 1, rain = .45}
	for _ in 0 ..< 60 * 20 do update(g, DT, {mouse = {-50, -50}})
	testing.expect(t, g.farm.plots[1].wet > .9)
	g.sky.age = WEATHER_OLD
	for _ in 0 ..< 60 * 30 do update(g, DT, {mouse = {-50, -50}})
	testing.expect(t, !g.sky.known && g.air.rain == 0 && g.air.blow == 1)
}

@(test)
test_typing_the_town :: proc(t: ^testing.T) {
	g := new(Game)
	defer free(g)
	game_init(g, farm_new())
	tap :: proc(g: ^Game, in_: goom.Input) {
		in_ := in_
		update(g, DT, in_)
		update(g, DT, {mouse = in_.mouse, released = true})
	}
	tap(g, goom.click_at(STALL))
	tap(g, goom.click_at(setting_rect(.Weather)))
	testing.expect(t, g.asking && g.menu.typing != 0)
	testing.expect_value(t, goom.ui_wrong(&g.menu, {W, H}), "")
	g.town_n = copy(g.town[:], "Oslo")
	update(g, DT, {enter = true})
	testing.expect(t, g.looking == .Yes && g.open)
	// nothing typed: nowhere
	g.looking, g.farm.place.known, g.sky.known = .No, true, true
	g.menu.typing, g.town_n = town_id(), 0
	update(g, DT, {enter = true})
	testing.expect(t, !g.farm.place.known && !g.sky.known && !g.asking)
}
