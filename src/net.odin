// Asks Open-Meteo.com for the town and its weather, in the background. Never in a hidden game, and never before a town was typed.
package cornerfield

import win "core:sys/windows"
import goom "../../goomengine/goom"

Ask :: struct {
	town:    [48]u8, // to look for; none: just the weather at that place
	n:       int,
	place:   Place,
	weather: Weather,
	result:  Looking, // No: all is well
}

@(private = "file")
ask: Ask // the thread's while it is busy
@(private = "file")
worker: goom.Worker
@(private = "file")
busy: bool
@(private = "file")
wait: f32

net_step :: proc(g: ^Game, dt: f32) {
	f := &g.farm
	wait -= dt
	if busy {
		if !goom.work_done(worker) do return
		goom.work_wait(worker)
		busy = false
		wait = ask.result == .No ? WEATHER_EVERY : WEATHER_AGAIN
		if ask.n > 0 {
			g.looking = ask.result
			if ask.result == .No {
				f.place = ask.place
				g.sky = ask.weather
				g.asking = false
				g.dirty = true
			}
		} else if ask.result == .No && f.place.known && f.place.lat == ask.place.lat && f.place.lon == ask.place.lon {
			f.place = ask.place
			g.sky = ask.weather
		}
	}
	search := g.looking == .Yes
	if !search && !(f.place.known && wait <= 0) do return
	ask = {place = f.place}
	if search do ask.town, ask.n = g.town, g.town_n
	busy = true
	worker = goom.work_start(&ask, answer)
}

@(private = "file")
answer :: proc(data: rawptr) {
	a := (^Ask)(data)
	defer free_all(context.temp_allocator)
	a.result = .Nobody
	if a.n > 0 {
		town := string(a.town[:a.n])
		text, ok := web_get("geocoding-api.open-meteo.com", town_url(town))
		if !ok do return
		if a.place, ok = place_from(text, town); !ok {
			a.result = .Missing
			return
		}
	}
	text, ok := web_get("api.open-meteo.com", weather_url(a.place.lat, a.place.lon))
	if !ok do return
	if a.weather, ok = weather_from(text, &a.place); ok do a.result = .No
}

@(private = "file")
web_get :: proc(host, path: string) -> (text: string, ok: bool) {
	MOST :: 256 * 1024
	s := win.WinHttpOpen(win.L("game/1.0"), win.WINHTTP_ACCESS_TYPE_AUTOMATIC_PROXY, nil, nil, 0)
	if s == nil do return
	defer win.WinHttpCloseHandle(s)
	c := win.WinHttpConnect(s, win.utf8_to_wstring(host), 443, 0)
	if c == nil do return
	defer win.WinHttpCloseHandle(c)
	r := win.WinHttpOpenRequest(c, win.L("GET"), win.utf8_to_wstring(path), nil, nil, nil, win.WINHTTP_FLAG_SECURE)
	if r == nil do return
	defer win.WinHttpCloseHandle(r)
	if !win.WinHttpSendRequest(r, nil, 0, nil, 0, 0, 0) || !win.WinHttpReceiveResponse(r, nil) do return
	code, size: win.DWORD = 0, size_of(win.DWORD)
	if !win.WinHttpQueryHeaders(r, win.WINHTTP_QUERY_STATUS_CODE | win.WINHTTP_QUERY_FLAG_NUMBER, nil, &code, &size, nil) || code != 200 do return
	all := make([dynamic]u8, context.temp_allocator)
	part: [4096]u8
	for len(all) < MOST {
		got: win.DWORD
		if !win.WinHttpReadData(r, &part, len(part), &got) do return
		if got == 0 do return string(all[:]), true
		append(&all, ..part[:got])
	}
	return
}
