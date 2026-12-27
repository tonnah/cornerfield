// The sky: the light of the real hour, and the weather there really is where the farmer's town is. Only rules and reading of
// answers here; net.odin asks for them. All of it is from Open-Meteo.com (free, without a key; CC BY 4.0).
package cornerfield

import "core:encoding/json"
import "core:fmt"
import "core:math"
import "core:math/rand"
import "core:strings"
import goom "../../goomengine/goom"

WEATHER_EVERY :: 15 * 60 // seconds between asking; they have something new as often
WEATHER_AGAIN :: 2 * 60 // when nobody answered
WEATHER_OLD :: 3 * 3600 // no longer believed: showers are made up again
RISE, SET :: f32(6.4), f32(19.3) // the sun's hours as long as no town is known

// Where the farm is. Saved with it, so that the light is right before anybody answered.
Place :: struct {
	known: bool,
	name:  [48]u8, // "Portland, Oregon"
	n:     int,
	lat:   f32, // to a tenth of a degree: it need not be told where the house is
	lon:   f32,
	rise:  f32, // hours of the day there; -100 and 200 when the sun doesn't set, 100 and 100 when it doesn't rise
	set:   f32,
	shift: i64, // seconds its clocks are ahead of UTC
}

Weather :: struct {
	known:   bool,
	cloud:   f32, // 0..1, like the next four
	rain:    f32,
	snow:    f32,
	fog:     f32,
	lies:    f32, // snow on the ground
	thunder: bool,
	wind:    f32, // km/h
	to_left: bool,
	temp:    f32, // Celsius
	age:     f32, // seconds since it was told
}

// What is shown of it: follows slowly.
Air :: struct {
	cloud, rain, snow, fog, lies: f32,
	blow:  f32, // times the usual swaying; 1 is a light breeze
	lean:  f32, // pixels to the right
}

Looking :: enum {
	No,
	Yes,
	Missing, // no such town
	Nobody, // no connection
}

air_for :: proc(w: Weather) -> Air {
	if !w.known do return {blow = 1}
	return {w.cloud, w.rain, w.snow, w.fog, w.lies, clamp(.4 + w.wind / 22, .4, 2.6), clamp(w.wind / 22, 0, 2) * (w.to_left ? -1 : 1)}
}

sky_step :: proc(g: ^Game, dt: f32) {
	w := &g.sky
	if w.known {
		w.age += dt
		if w.age > WEATHER_OLD do w^ = {}
	}
	to := air_for(w^)
	near :: proc(a: ^f32, b, dt: f32) {a^ = abs(a^ - b) < .004 ? b : goom.approach(a^, b, .5, dt)}
	a := &g.air
	near(&a.cloud, to.cloud, dt)
	near(&a.rain, to.rain, dt)
	near(&a.snow, to.snow, dt)
	near(&a.fog, to.fog, dt)
	near(&a.lies, to.lies, dt)
	near(&a.blow, to.blow, dt)
	near(&a.lean, to.lean, dt)

	g.flash = max(g.flash - dt * 2.2, 0)
	if w.thunder {
		g.bolt -= dt
		if g.bolt <= 0 {
			g.bolt = 14 + rand.float32() * 30
			g.flash = 1
			g.bolt_x = 60 + rand.float32() * 120
			if g.near > 0 && g.at != .Space do say(g, .Thunder, .9 + rand.float32() * .2, .8, wait = .5)
		}
	}
	// without a town a cloud comes by now and then
	if g.rain > 0 do g.rain = max(g.rain - dt, 0)
	else if !w.known {
		g.dry_for -= dt
		if g.dry_for <= 0 {
			g.rain = RAIN_SECS
			g.dry_for = 280 + rand.float32() * 300
		}
	}
}

// How hard it rains now, 0..1, real or made up.
raining :: proc(g: ^Game) -> f32 {
	u := 1 - g.rain / RAIN_SECS
	made_up := g.rain > 0 ? clamp(min(u * 8 - .8, (1 - u) * 8), 0, 1) : 0
	return max(g.air.rain, made_up)
}

// ---------------------------------------------------------------- the hours

sun_hours :: proc(p: Place) -> (rise, set: f32) {
	if p.known do return p.rise, p.set
	return RISE, SET
}

hour_there :: proc(p: Place, unix: i64) -> f32 {return f32((unix + p.shift) %% 86400) / 3600}

// 0 by day, 1 in the middle of the night. Dawn begins a while before the sun is there. Days may end after midnight.
night :: proc(hour, rise, set: f32) -> f32 {
	day: f32
	for h in ([3]f32{hour - 24, hour, hour + 24}) do day = max(day, goom.smooth((h - rise + .9) / 1.4) * (1 - goom.smooth((h - set + .4) / 1.4)))
	return 1 - day
}

// How far something is on its way over the sky, 0 to 1; false if it is under the earth.
way_over :: proc(hour, rise, set: f32) -> (f32, bool) {
	if set <= rise || set - rise > 24 do return .5, set > rise
	for h in ([3]f32{hour - 24, hour, hour + 24}) do if h >= rise && h <= set do return (h - rise) / (set - rise), true
	return 0, false
}

// 0 new, .5 full, 1 new again.
moon_phase :: proc(unix: i64) -> f32 {
	MONTH :: 29.530588853 * 86400
	d := math.mod(f64(unix - 947182440), MONTH) / MONTH // a new moon in January 2000
	return f32(d < 0 ? d + 1 : d)
}

// It rises with the sun when it's new, at dusk when it's full.
moon_hours :: proc(phase: f32) -> (rise, set: f32) {
	r := math.mod(6 + phase * 24, 24)
	return r, r + 12
}

// ---------------------------------------------------------------- asking and reading

// "Portland, Oregon": the town is asked for, the rest chooses between those there are.
town_url :: proc(town: string) -> string {
	name := strings.trim_space(strings.split_n(town, ",", 2, context.temp_allocator)[0])
	b := strings.builder_make(context.temp_allocator)
	for c in transmute([]u8)name {
		switch c {
		case 'a' ..= 'z', 'A' ..= 'Z', '0' ..= '9': strings.write_byte(&b, c)
		case: fmt.sbprintf(&b, "%%%02X", c)
		}
	}
	return fmt.tprintf("/v1/search?name=%s&count=20&language=en&format=json", strings.to_string(b))
}

weather_url :: proc(lat, lon: f32) -> string {
	return fmt.tprintf("/v1/forecast?latitude=%.1f&longitude=%.1f&current=temperature_2m,weather_code,cloud_cover,wind_speed_10m,wind_direction_10m,snow_depth,is_day&daily=sunrise,sunset&timeformat=unixtime&timezone=auto&forecast_days=1", lat, lon)
}

place_from :: proc(text, town: string) -> (p: Place, ok: bool) {
	Found :: struct {
		results: []struct {
			name, admin1, country, country_code: string,
			latitude, longitude: f64,
		},
	}
	f: Found
	if json.unmarshal(transmute([]u8)text, &f, allocator = context.temp_allocator) != nil do return
	parts := strings.split_n(town, ",", 2, context.temp_allocator)
	want := len(parts) > 1 ? strings.to_lower(strings.trim_space(parts[1]), context.temp_allocator) : ""
	for r in f.results {
		if want != "" && !means(want, r.admin1) && !means(want, r.country) && !strings.equal_fold(want, r.country_code) do continue
		p = {known = true, lat = f32(math.round(r.latitude * 10) / 10), lon = f32(math.round(r.longitude * 10) / 10), rise = RISE, set = SET}
		more := r.admin1 != "" && r.admin1 != r.name ? r.admin1 : r.country
		p.n = copy(p.name[:], fmt.tprintf("%s, %s", r.name, more))
		for p.n > 0 && p.n == len(p.name) && p.name[p.n - 1] >= 0x80 do p.n -= 1 // not half a letter at the end
		return p, true
	}
	return {}, false
}

// "oregon", "ore" and "or" are Oregon, "tx" is Texas.
means :: proc(want, name: string) -> bool {
	low := strings.to_lower(name, context.temp_allocator)
	if strings.has_prefix(low, want) do return true
	return len(want) == 2 && low != "" && low[0] == want[0] && strings.index_byte(low[1:], want[1]) >= 0
}

// Also puts the sun's hours into the place.
weather_from :: proc(text: string, p: ^Place) -> (w: Weather, ok: bool) {
	Told :: struct {
		utc_offset_seconds: i64,
		current: struct {
			time: i64,
			temperature_2m, cloud_cover, wind_speed_10m, wind_direction_10m, snow_depth: f64,
			weather_code, is_day: int,
		},
		daily: struct {
			sunrise, sunset: []i64,
		},
	}
	t: Told
	if json.unmarshal(transmute([]u8)text, &t, allocator = context.temp_allocator) != nil || t.current.time == 0 do return
	c := t.current
	w = {known = true, cloud = clamp(f32(c.cloud_cover) / 100, 0, 1), wind = f32(c.wind_speed_10m), temp = f32(c.temperature_2m)}
	w.to_left = c.wind_direction_10m < 180 // it is told where it comes from
	w.lies = clamp(f32(c.snow_depth) / .05, 0, 1) // five centimetres hide the grass
	switch c.weather_code { // WMO's
	case 45, 48:             w.fog = 1
	case 51, 53, 56:         w.rain = .2
	case 55, 57:             w.rain = .35
	case 61, 66, 80:         w.rain = .45
	case 63, 81:             w.rain = .7
	case 65, 67, 82:         w.rain = 1
	case 71, 77, 85:         w.snow = .35
	case 73:                 w.snow = .65
	case 75, 86:             w.snow = 1
	case 95, 96, 99:         w.rain, w.thunder = .85, true
	}
	if w.rain > 0 || w.snow > 0 do w.cloud = max(w.cloud, .6)
	if w.snow > 0 do w.lies = max(w.lies, .3)

	p.shift = t.utc_offset_seconds
	p.rise, p.set = 100, 100
	if c.is_day == 1 do p.rise, p.set = -100, 200
	if len(t.daily.sunrise) > 0 && len(t.daily.sunset) > 0 {
		a, b := t.daily.sunrise[0], t.daily.sunset[0]
		if long := b - a; a > 0 && long > 0 && long < 86400 {
			p.rise = hour_there(p^, a)
			p.set = p.rise + f32(long) / 3600
		}
	}
	return w, true
}
