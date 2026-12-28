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
	if hide_begin() do return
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
	if g.hidden {
		hidden_frame(g)
		g.since += rl.GetFrameTime()
		return
	}
	if goom.desktop_grabbed() do in_ = {mouse = in_.mouse, down = true}
	update(g, dt, in_)
	g.since += dt
}

// Each frame between the rules and drawing: the window, the save and how loud it is.
before :: proc(g: ^Game, a: ^Art) {
	if !goom.quiet() do hide_step(g)
	goom.sfx_volume(g.farm.quiet || g.hidden ? 0 : LOUD)
	goom.bed_volume(!g.farm.quiet && !g.hidden && g.near > 0 && !in_space(g) ? min(raining(g) * 1.2, 1) * .35 : 0, 0, 1.5)
	if g.quit do goom.quit()
	if goom.quiet() do return

	if !g.hidden do window_step(g)
	if g.dirty && g.since > 2 || g.since > 20 {
		if save_behind(&g.farm) do g.since, g.dirty = 0, false
	}
}

window_step :: proc(g: ^Game) {
	if g.menu.typing != 0 && !rl.IsWindowFocused() && g.input.click do rl.SetWindowFocused() // for the letters
	goom.desktop_catch(solid(g, g.input.mouse) || g.placing || g.sp.plan > 0)
	if g.hold == .Window && g.input.down do goom.desktop_grab()
	if c := int(goom.desktop_corner()); c != g.farm.corner && !goom.desktop_grabbed() && !g.placed {
		g.farm.corner = c
		g.dirty = true
	}
	if g.placed do settle(g)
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
	{"rocket", "nothing but ribs behind the hedge, and coins for all of it", proc(g: ^Game) {grown(g); g.farm.coins = ROCKET_COST + 5000}},
	{"rocket.half", "four parts of it done", proc(g: ^Game) {grown(g); g.farm.coins, g.farm.parts = 300000, 4}},
	{"rocket.town", "it wants more of the town than there is", rocket_town},
	{"rocket.ready", "bought, about to be lit", proc(g: ^Game) {grown(g); space_begin(&g.farm.space)}},
	{"space.new", "just landed, nothing bought", proc(g: ^Game) {grown(g); space_begin(&g.farm.space); g.at = .Space}},
	{"space", "some buildings, half the crops, a start made on the world", spaced},
	{"space.build", "the rail turned over, a lamp in hand", proc(g: ^Game) {spaced(g); g.sp.page, g.sp.plan = 1, int(Building.Lamp) + 1}},
	{"space.world", "the engine's panel open", proc(g: ^Game) {spaced(g); show_board(g, .World); g.shop = 1}},
	{"space.all", "a world brought to life", space_all},
	{"lift", "coins for the lift, on the planet", proc(g: ^Game) {spaced(g); g.farm.space.crubels = 30000}},
	{"lift.half", "three parts of it done", proc(g: ^Game) {space_all(g); g.farm.space.city = {cable = 3}}},
	{"uptown", "the other street, all of it", proc(g: ^Game) {city_all(g); g.at = .Uptown}},
	{"uptown.new", "nothing bought there yet", proc(g: ^Game) {city_all(g); g.at = .Uptown; c := &g.farm.space.city; c.top = {tram = true}; for k in 5 ..< len(Spot) do c.owned[k], c.up[k] = false, 0}},
	{"theatre", "its panel open", proc(g: ^Game) {city_all(g); g.at = .Uptown; at_spot(g, .Theatre)}},
	{"clinic", "", proc(g: ^Game) {city_all(g); g.at = .Uptown; at_spot(g, .Clinic)}},
	{"vault", "", proc(g: ^Game) {city_all(g); g.at = .Uptown; at_spot(g, .Vault)}},
	{"embassy", "", proc(g: ^Game) {city_all(g); g.at = .Uptown; at_spot(g, .Embassy)}},
	{"tower", "", proc(g: ^Game) {city_all(g); g.at = .Uptown; at_spot(g, .Tower)}},
	{"city.new", "nothing bought there yet", proc(g: ^Game) {spaced(g); g.farm.space.city.lift, g.farm.space.crubels, g.at = true, 90000, .City}},
	{"city", "three buildings at work", citied},
	{"city.all", "all of it, and most of the finds", city_all},
	{"hotel", "its panel open", proc(g: ^Game) {citied(g); at_spot(g, .Hotel)}},
	{"diner", "", proc(g: ^Game) {citied(g); at_spot(g, .Diner)}},
	{"docks", "", proc(g: ^Game) {city_all(g); at_spot(g, .Docks)}},
	{"museum", "", proc(g: ^Game) {city_all(g); at_spot(g, .Museum)}},
	{"bazaar", "", proc(g: ^Game) {city_all(g); at_spot(g, .Bazaar)}},
	{"bazaar.buy", "not bought yet", proc(g: ^Game) {citied(g); at_spot(g, .Bazaar)}},
	{"dome", "not dug out yet", proc(g: ^Game) {spaced(g); g.farm.space.crubels = 3000}},
	{"casino", "the room; poker still under its sheet", proc(g: ^Game) {gambling(g, 0); g.farm.space.casino.tables[2] = false}},
	{"roulette", "", proc(g: ^Game) {
		gambling(g, 1)
		g.cs.bets[17], g.cs.bets[45], g.cs.bets[38], g.cs.bets[0] = 100, 500, 125, 25
		g.farm.space.casino.last = {18, 1, 33, 6, 27, 12, 36, 0, 0, 0}
	}},
	{"blackjack", "", proc(g: ^Game) {gambling(g, 2)}},
	{"poker", "", proc(g: ^Game) {gambling(g, 3)}},
	{"star", "one has just come down", proc(g: ^Game) {spaced(g); star_fall(g)}},
	{"farmer.hire", "the stall open, and coins for the first one", proc(g: ^Game) {grown(g); g.open, g.shop = true, 1}},
}

spaced :: proc(g: ^Game) {
	grown(g)
	s := &g.farm.space
	space_begin(s)
	g.at = .Space
	s.crubels, s.seed, s.world = 5200, 3, {2, 1, 2, 1}
	for &on, i in s.seeds do on = i < 5
	for &t, i in s.tiles do t.open ||= i % SP_COLS >= 1 && i % SP_COLS <= 7 && i / SP_COLS >= 1
	put :: proc(s: ^Space, i: int, k: Building) {s.tiles[i].what = int(k) + 1}
	s.misters[10], s.misters[13] = true, true
	put(s, 14, .Lamp)
	put(s, 20, .Bubble)
	put(s, 16, .Mine)
	put(s, 25, .Bubble)
	put(s, 24, .Home)
	put(s, 33, .Home)
	put(s, 31, .Hive)
	s.tiles[16].till = 1e6
	r := reaches(s)
	for &t, i in s.tiles do if t.open && t.what == 0 && r[i].air && i % 7 != 3 do t = {open = true, crop = i * 5 % 7 + 1, grow = i % 3 == 0 ? .55 : i % 4 == 1 ? .3 : 1, wet = i % 5 == 0 ? 0 : .8}
	s.picked = {90, 61, 40, 22, 5, 0, 0}
	for l, i in s.world do g.sp.world[i] = f32(l)
}
gambling :: proc(g: ^Game, table: int) {
	spaced(g)
	s := &g.farm.space
	g.at, s.crubels, g.cs = .Casino, 64000, {table = table, chip = 2}
	s.casino = {open = true, tables = true, won = -1200}
	for &on, i in s.seeds do on = i < 6
}

at_spot :: proc(g: ^Game, k: Spot) {
	g.spot = k
	show_board(g, .City)
	g.shop = 1
}
citied :: proc(g: ^Game) {
	spaced(g)
	s := &g.farm.space
	c := &s.city
	g.at, s.crubels, g.ct = .City, 64000, {}
	c.lift, c.owned, c.up = true, {0 = true, 1 = true, 2 = true}, {0 = 1, 2 = 1}
	for &r, i in c.rooms do r.open = i < 5
	c.rooms[0] = {true, {1, 2, false}, 0, 690}
	c.rooms[1] = {true, {2, 3, false}, 70, 1000}
	c.rooms[3] = {true, {1, 1, false}, 20, 140}
	c.queue = {{3, 2, false}, {4, 4, true}, {2, 1, false}, {}}
	c.guest_in, c.order_in, g.ct.queued = 2, 30, 3
	c.orders = {{1, 3, 8, 8}, {4, 4, 6, 2}, {}}
	c.ships = {{to = 2, left = 700}, {to = 1, loot = 3400, find = 3}, {}}
	g.ct.was = {1, 2, 0}
}
city_all :: proc(g: ^Game) {
	citied(g)
	space_world := [len(World_Up)]int{4, 4, 3, 4}
	s := &g.farm.space
	c := &s.city
	s.world, s.crubels = space_world, 840000
	for l, i in s.world do g.sp.world[i] = f32(l)
	c.owned, c.up = true, {3, 2, 2, 3, 1, 1, 2, 1, 1, 2}
	c.top = {tram = true, crowd = {1, 1, 4, 1, 2, 4, 1, 3}, bill = {3, 1, 4}, sick = {{2, 1, 0}, {4, 4, 0}, {}}, sick_in = 30, friends = {2, 1, 4, 5}, floors = {1, 1, 2, 3, 1, 2, 0, 0, 0, 0}, rent = 9000}
	c.top.safes = {{2, 1500, 200000, 28000}, {1, 0, 200000, 8000}, {}}
	for &r, i in c.rooms do if i > 3 do r = {true, {i % 4 + 1, 2, i == 6}, i == 5 ? 0 : 60 + f32(i) * 8, 2300}
	for &on, i in c.finds do on = i % 5 != 3
	c.ships[2] = {}
	c.box = 1e6
	c.trader = {kind = 3, ware = .Grow, price = 9600, haggled = 1}
	c.boosts[int(Ware.Tips)] = 400
	c.trader_in = 100
}

space_all :: proc(g: ^Game) {
	spaced(g)
	s := &g.farm.space
	s.crubels, s.world, s.seed = 1240000, {4, 4, 4, 4}, 6
	for &on in s.seeds do on = true
	LAYOUT := [SP_ROWS]string{"m.H.b...H", ".lhHl.hmH", "H..b..Hl.", "m..l..hbm"}
	for &t, i in s.tiles {
		t = {open = true, crop = i % 7 + 1, grow = 1, wet = 1}
		what := 0
		switch LAYOUT[i / SP_COLS][i % SP_COLS] {
		case 'm': what = int(Building.Mine) + 1
		case 'H': what = int(Building.Home) + 1
		case 'b': what = int(Building.Beacon) + 1
		case 'l': what = int(Building.Lamp) + 1
		case 'h': what = int(Building.Hive) + 1
		}
		if what > 0 do t.what, t.crop = what, 0
	}
	for c in ([4]int{1, 6, 16, 20}) do s.misters[c] = true
	for l, i in s.world do g.sp.world[i] = f32(l)
}

rocket_town :: proc(g: ^Game) {
	grown(g)
	f := &g.farm
	f.coins, f.parts, f.seeds, f.ask_in, f.raid_in = 1_800_000, 5, true, 1e6, 1e6
	for u in Upgrade do f.up[int(u)] = len(UPGRADES[u].prices)
	for u in Pen_Up do f.pen[int(u)] = len(PEN_UPS[u].prices)
	for &s in f.spots do s = true
	for &p in f.plots do p.open = true
	for &q, i in f.firms do q = {owned = true, up = i == 1 || i == 2 ? 0 : STEPS}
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
	f.space, g.sp, g.fly, f.parts = {}, {}, 0, 0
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
