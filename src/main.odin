// Cornerfield: a tiny farm in the corner of the desktop.
//   build.bat                        makes cornerfield.exe
//   cornerfield.exe --mute           without sound
//   python ../goomengine/tools/drive.py "go" "stage night" "shot a" state     looks at it without a window, and never touches the save
package cornerfield

import win "core:sys/windows"
import "core:time"
import goom "../../goomengine/goom"
import rl "vendor:raylib"

SAVE :: "cornerfield.sav"
LOUD :: .45

foreign import kernel32 "system:Kernel32.lib"
@(default_calling_convention = "system")
foreign kernel32 {
	GetLocalTime :: proc(t: ^win.SYSTEMTIME) ---
	SetPriorityClass :: proc(process: win.HANDLE, class: win.DWORD) -> win.BOOL ---
}

Art :: struct {} // all of it is in PICS

main :: proc() {
	goom.play(goom.App(Game, Art){
		config = {title = "Cornerfield", width = W, height = H, window_scale = 2, desktop = true},
		ink    = INK,
		pics   = goom.pic_table("assets", PICS),
		sfx    = goom.sound_table("sounds", SOUNDS),
		sounds = proc() {
			goom.sfx_volume(LOUD)
			goom.bed_foley(goom.table_path("sounds", "rain.snd"))
		},
		load   = icon,
		start  = start,
		update = frame,
		before = before,
		draw   = draw,
		stop   = proc(g: ^Game) {save(&g.farm)},
		stages = STAGES,
	})
}

// The window's own picture: the corn.
icon :: proc(a: ^Art) {
	if !goom.pic_there(Pic.Produce) do return
	img := rl.LoadImageFromTexture(goom.pic_of(Pic.Produce).tex)
	rl.ImageCrop(&img, {14 * 3, 0, 14, 14})
	rl.ImageResizeNN(&img, 56, 56)
	rl.SetWindowIcon(img)
	rl.UnloadImage(img)
}

start :: proc(g: ^Game) {
	game_init(g, load())
	if goom.quiet() do return
	settle(g)
	// It takes next to nothing, but has to have it in time: with every core busy (a build, another game being tested)
	// Windows let it wait for up to half a second.
	ABOVE_NORMAL :: 0x8000
	SetPriorityClass(win.GetCurrentProcess(), ABOVE_NORMAL)
}

frame :: proc(g: ^Game, dt: f32, in_: goom.Input) {
	in_ := in_
	if !goom.quiet() {
		if g.farm.place.known do g.hour = hour_there(g.farm.place, unix_now())
		else {
			now: win.SYSTEMTIME
			GetLocalTime(&now)
			g.hour = f32(now.hour) + f32(now.minute) / 60
		}
		g.moon = moon_phase(unix_now())
		net_step(g, dt)
	}
	if goom.desktop_grabbed() do in_ = {mouse = in_.mouse, down = true}
	update(g, dt, in_)
	g.since += dt
}

// Each frame between the rules and drawing: the window, the save and how loud it is.
before :: proc(g: ^Game, a: ^Art) {
	goom.sfx_volume(g.farm.quiet ? 0 : LOUD)
	goom.bed_volume(!g.farm.quiet && g.near > 0 ? min(raining(g) * 1.2, 1) * .35 : 0, 0, 1.5)
	if g.quit do goom.quit()
	if goom.quiet() do return

	if g.menu.typing != 0 && !rl.IsWindowFocused() && g.input.click do rl.SetWindowFocused() // for the letters
	goom.desktop_catch(solid(g, g.input.mouse) || g.placing)
	if g.hold == .Window && g.input.down do goom.desktop_grab()
	if c := int(goom.desktop_corner()); c != g.farm.corner && !goom.desktop_grabbed() && !g.placed {
		g.farm.corner = c
		g.dirty = true
	}
	if g.placed do settle(g)
	if g.dirty && g.since > 2 || g.since > 20 {
		if save_behind(&g.farm) do g.since, g.dirty = 0, false
	}
}

// Puts the window where the farm says.
settle :: proc(g: ^Game) {
	g.placed = false
	goom.desktop_place(goom.Desk_Corner(g.farm.corner), i32(g.farm.scale))
	if int(goom.desktop_scale()) < g.farm.scale do g.farm.scale = 1 // it didn't fit: round to the smallest again
	goom.desktop_place(goom.Desk_Corner(g.farm.corner), i32(g.farm.scale))
	goom.desktop_pin(!g.farm.unpinned)
}

unix_now :: proc() -> i64 {return time.time_to_unix(time.now())}

load :: proc() -> Farm {
	f := farm_new()
	if !goom.save_get(SAVE, &f) do return f
	farm_mend(&f)
	if f.seen > 0 do farm_away(&f, unix_now() - f.seen)
	return f
}

// Now, and it is on the disk when this comes back: for closing.
save :: proc(f: ^Farm) {
	if saving.going do goom.work_wait(saving.worker)
	saving.going = false
	f.seen = unix_now()
	goom.save_put(SAVE, f)
}

// While playing: the disk can take 30 ms, which would be four pictures. False if the one before is still at it.
save_behind :: proc(f: ^Farm) -> bool {
	if saving.going {
		if !goom.work_done(saving.worker) do return false
		goom.work_wait(saving.worker)
		saving.going = false
	}
	f.seen = unix_now()
	text, ok := goom.save_text(f)
	if !ok do return false
	clear(&saving.text)
	append(&saving.text, text)
	saving.going = true
	saving.worker = goom.work_start(nil, proc(_: rawptr) {
		goom.save_write(SAVE, saving.text[:])
		free_all(context.temp_allocator)
	})
	return true
}

@(private = "file")
saving: struct {
	worker: goom.Worker,
	going:  bool,
	text:   [dynamic]u8, // the worker's while it is going
}

// ---------------------------------------------------------------- moments worth looking at

STAGES := []goom.Stage(Game) {
	{"grown", "years later, at one o'clock", grown},
	{"shop", "with the stall open", proc(g: ^Game) {grown(g); g.open, g.shop = true, 1}},
	{"placing", "a sprinkler in hand", proc(g: ^Game) {grown(g); g.placing = true}},
	{"dusk", "", proc(g: ^Game) {grown(g); g.hour = 19}},
	{"night", "", proc(g: ^Game) {grown(g); g.hour = 23}},
	{"rain", "everything bought, and a cloud over it", proc(g: ^Game) {
		grown(g)
		g.hour, g.rain = 10, RAIN_SECS * .55
		g.farm.up = {4, 4, 4, 3, 4, 3, 0}
	}},
	{"noon", "the sun at its highest", proc(g: ^Game) {grown(g)}},
	{"morning", "just after sunrise", proc(g: ^Game) {grown(g); g.hour = 7.4}},
	{"crescent", "a young moon at nightfall", proc(g: ^Game) {grown(g); g.hour, g.moon = 20.2, .2}},
	{"cloudy", "", proc(g: ^Game) {grown(g); weather(g, {cloud = 1, wind = 25, temp = 12})}},
	{"wet", "real rain, not a passing cloud", proc(g: ^Game) {grown(g); weather(g, {cloud = 1, rain = .7, wind = 20, temp = 12, to_left = true})}},
	{"storm", "with lightning at once", proc(g: ^Game) {grown(g); weather(g, {cloud = 1, rain = 1, thunder = true, wind = 50, temp = 20})}},
	{"snow", "falling and lying", proc(g: ^Game) {grown(g); weather(g, {cloud = .9, snow = .7, lies = 1, wind = 10, temp = -2})}},
	{"snow.night", "it has stopped", proc(g: ^Game) {grown(g); g.hour = 23; weather(g, {cloud = .2, lies = 1, wind = 5, temp = -8})}},
	{"fog", "", proc(g: ^Game) {grown(g); g.hour = 9; weather(g, {cloud = .7, fog = 1, wind = 2, temp = 6})}},
	{"plain", "the same beds with nothing bought", proc(g: ^Game) {grown(g); g.farm.up, g.farm.spots = {}, {}}},
	{"farmer", "just hired, with every kind of chore to do", worked},
	{"farmer.asleep", "told to rest, under the tree", proc(g: ^Game) {worked(g); g.farm.resting = true; g.hand = hand_new()}},
	{"car", "a wreck in the grass, and coins for it", proc(g: ^Game) {grown(g); g.farm.car = false}},
	{"town", "three businesses, one with its till full", town_grown},
	{"town.new", "nothing bought yet", proc(g: ^Game) {grown(g); g.farm.car, g.at, g.farm.coins = true, .Town, 9000}},
	{"town.night", "", proc(g: ^Game) {town_grown(g); g.hour = 23}},
	{"town.snow", "", proc(g: ^Game) {town_grown(g); weather(g, {cloud = .9, snow = .7, lies = 1, wind = 10, temp = -2})}},
	{"town.firm", "the cannery's panel open", proc(g: ^Game) {town_grown(g); g.visit = .Cannery; show_board(g, .Firm); g.shop = 1}},
	{"town.good", "everything bought, and beloved", proc(g: ^Game) {town_all(g); g.farm.moral, g.needle = 92, 92}},
	{"town.bad", "everything bought, and feared; one on strike, one robbed", proc(g: ^Game) {
		town_all(g)
		g.farm.moral, g.needle = -92, -92
		g.farm.firms[2].shut, g.robbed[0], g.trouble = STRIKE_SECS, 90, 1e6
	}},
	{"choice", "somebody at the farm wants an answer", proc(g: ^Game) {town_grown(g); g.at = .Farm; g.farm.choice, g.farm.stake, g.shop = 5, 400, 1; show_board(g, .Choice)}},
	{"pasture", "some of each, with things to collect", herded},
	{"pasture.new", "nobody there yet", proc(g: ^Game) {grown(g); g.at = .Pasture}},
	{"pasture.all", "everything bought, at dusk", proc(g: ^Game) {
		herded(g)
		n := 0
		for k in Beast do for _ in 0 ..< BEASTS[k].most {
			g.farm.herd[n] = {int(k) + 1, f32(n % 5) * .4}
			n += 1
		}
		g.farm.pen, g.hour = {4, 3, 3}, 19
		herd_place(g)
	}},
	{"pasture.snow", "", proc(g: ^Game) {herded(g); weather(g, {cloud = .9, snow = .7, lies = 1, wind = 10, temp = -2})}},
	{"fox", "at the fence", proc(g: ^Game) {herded(g); raid_begin(g, .Fox)}},
	{"coyote", "at the fence, at night, and a dog", proc(g: ^Game) {herded(g); g.farm.pen[2], g.hour = 1, 23; raid_begin(g, .Coyote)}},
	{"fox.farm", "at the fence, seen from the farm", proc(g: ^Game) {herded(g); g.at = .Farm; raid_begin(g, .Fox)}},
	{"farmer.hire", "the stall open, and coins for the first one", proc(g: ^Game) {grown(g); g.open, g.shop = true, 1}},
}

town_grown :: proc(g: ^Game) {
	grown(g)
	f := &g.farm
	f.car, g.at = true, .Town
	f.ask_in = 1e6
	f.firms[0] = {owned = true, up = {2, 1, 1}}
	f.firms[1] = {owned = true, up = {1, 0, 0}, till = 700}
	f.firms[2] = {owned = true}
	f.firms[0].till = firm_holds(f, .Bakery)
	f.coins = 6400
}
town_all :: proc(g: ^Game) {
	town_grown(g)
	for &s in g.farm.firms do s = {owned = true, up = {3, 3, 2}, till = 50}
}

worked :: proc(g: ^Game) {
	grown(g)
	f := &g.farm
	f.coins, f.up, f.spots = 3000, {2, 1, 0, 0, 1, 0, 3}, {}
	for &p, i in f.plots do p = {true, i % 5 < 4 ? 2 + i % 3 : -1, i % 2 == 0 ? .5 : 1, i % 4 == 0 ? 0 : .9}
	g.hour = 10
	g.hand.at = FARMER_COMES
}

herded :: proc(g: ^Game) {
	grown(g)
	for k, i in ([10]Beast{.Hen, .Hen, .Hen, .Hen, .Goat, .Goat, .Sheep, .Sheep, .Cow, .Hen}) do g.farm.herd[i] = {int(k) + 1, f32(i % 4) * .45}
	g.farm.pen = {1, 1, 0}
	g.at = .Pasture
	herd_place(g)
}

weather :: proc(g: ^Game, w: Weather) {
	g.sky = w
	g.sky.known = true
	g.air = air_for(g.sky)
}

grown :: proc(g: ^Game) {
	f := &g.farm
	f.car, f.firms, f.moral, f.choice, f.heard = true, {}, 0, 0, 0
	g.at, g.trip, g.board, g.open, g.needle, g.robbed, g.trouble = .Farm, 0, .Stall, false, 0, {}, 0
	g.fx, g.flyers, g.due = {}, {}, 0
	f.herd, f.pen, f.raid_in, g.raid, g.tufts, g.missing, g.walk = {}, {}, 0, {}, {}, 0, 0
	g.sky, g.air, g.rain, g.flash, g.bolt, g.moon = {}, air_for({}), 0, 0, 0, .5
	f.coins, f.up, f.seed = 3480, {2, 1, 2, 1, 1, 3, 0}, 4
	f.spots[1], f.spots[2], f.spots[5] = true, true, true
	for &s, i in f.seeds do s = i < 6
	for &p, i in f.plots do if i < 13 do p = {true, i == 12 ? -1 : (i * 5 + 1) % 8, i % 3 == 0 ? .6 : i % 4 == 1 ? .3 : 1, i % 5 == 0 ? 0 : .8}
	f.picked = {212, 80, 41, 33, 9, 2, 0, 0}
	f.spray = 1.5
	g.hour = 13
}
