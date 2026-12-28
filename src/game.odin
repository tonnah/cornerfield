// The rules. Nothing here calls raylib's procedures, so it all runs under `odin test`.
package cornerfield

import "core:math"
import "core:math/rand"
import "core:strings"
import goom "../../goomengine/goom"
import rl "vendor:raylib"

W :: 240
H :: 176

// ---------------------------------------------------------------- numbers to balance with

Crop :: struct {
	name:  string,
	seed:  int, // coins to plant one
	sells: int,
	secs:  f32, // to grow, in plain soil that is kept wet
	open:  int, // coins to get the seeds at all
}

CROPS := [8]Crop {
	{"Radish", 0, 2, 20, 0},
	{"Carrot", 3, 9, 45, 25},
	{"Tomato", 8, 24, 90, 120},
	{"Corn", 20, 60, 180, 450},
	{"Strawberry", 45, 140, 300, 1500},
	{"Pumpkin", 110, 360, 600, 5000},
	{"Sunflower", 260, 880, 1080, 16000},
	{"Moonflower", 650, 2300, 1800, 50000},
}

Upgrade :: enum {
	Tilth,
	Mulch,
	Compost,
	Can,
	Pump,
	Sprinkler, // bought one at a time and put somewhere
	Farmer, // see farmer.odin
}

Upgrade_Info :: struct {
	name:   string,
	says:   string,
	prices: []int,
}

UPGRADES := [Upgrade]Upgrade_Info {
	.Tilth     = {"Deep soil", "Grows faster", {40, 300, 2500, 18000}},
	.Mulch     = {"Straw", "Stays wet longer", {30, 220, 1800, 14000}},
	.Compost   = {"Compost", "Double harvests", {60, 450, 3500, 25000}},
	.Can       = {"Watering can", "Reaches further", {50, 600, 6000}},
	.Pump      = {"Wind pump", "Sprinklers run often", {400, 2500, 12000, 50000}},
	.Sprinkler = {"Sprinkler", "Waters four beds", {80, 150, 290, 550, 1050, 2000, 3800, 7200}},
	.Farmer    = {"Farmer", "", {100, 900, 4500, 20000}}, // says FARMER_SAYS
}

GROWS := [5]f32{1, 1.25, 1.5, 1.8, 2.2} // by Tilth
KEEPS := [5]f32{1, 1.4, 1.9, 2.6, 3.5} // by Mulch: times DRY_SECS
TWICE := [5]f32{0, .1, .2, .35, .5} // by Compost: chance of a second one
EVERY := [5]f32{40, 28, 20, 13, 8} // by Pump: seconds between sprinklings
DRY_SECS :: 40
BECKON_SECS :: 1.8
SPRAY_SECS :: 3
SPRAY_WETS :: .2 // a second
RAIN_SECS :: 20
LAND := [15]int{0, 0, 0, 0, 0, 0, 15, 26, 46, 80, 140, 250, 430, 750, 1300} // the nth bed; six are there from the start
AWAY_MOST :: 8 * 3600 // seconds the farm goes on growing while the game is shut

// ---------------------------------------------------------------- places (art/world.py draws them there)

COLS, ROWS :: 5, 3
PLOTS :: COLS * ROWS
SPOTS :: (COLS - 1) * (ROWS - 1)
BED :: rl.Vector2{24, 17}
BEDS_AT :: rl.Vector2{62, 90}
LIP :: 145
STALL :: rl.Rectangle{189, 99, 48, 45}
SIGN :: rl.Rectangle{6, 151, 50, 19}
PANEL :: rl.Rectangle{22, 2, 197, 74}
HEN_Y :: 144

plot_rect :: proc(i: int) -> rl.Rectangle {
	return {BEDS_AT.x + f32(i % COLS) * BED.x, BEDS_AT.y + f32(i / COLS) * BED.y, BED.x, BED.y}
}
plot_middle :: proc(i: int) -> rl.Vector2 {
	r := plot_rect(i)
	return {r.x + r.width / 2, r.y + r.height / 2}
}
spot_at :: proc(i: int) -> rl.Vector2 {
	return BEDS_AT + {f32(i % (COLS - 1) + 1) * BED.x, f32(i / (COLS - 1) + 1) * BED.y}
}
spot_rect :: proc(i: int) -> rl.Rectangle {
	p := spot_at(i)
	return {p.x - 9, p.y - 8, 18, 14}
}
// The four beds round a sprinkler's spot.
spot_plots :: proc(i: int) -> [4]int {
	a := i / (COLS - 1) * COLS + i % (COLS - 1)
	return {a, a + 1, a + COLS, a + COLS + 1}
}
pouch_rect :: proc(i: int) -> rl.Rectangle {return {61 + f32(i) * 21.5, 150, 20, 23}}
card_rect :: proc(u: Upgrade) -> rl.Rectangle {return {27 + f32(int(u)) * 25, 7, 24, 41}}

Setting :: enum {
	Size,
	Sound,
	Pin,
	Weather,
	Hide, // hide.odin
	Off,
}
SETTINGS := [Setting]string{.Size = "Size", .Sound = "Sound", .Pin = "On top", .Weather = "Weather", .Hide = "Hide", .Off = "Close"}
setting_rect :: proc(s: Setting) -> rl.Rectangle {return {203, 6 + f32(int(s)) * 11, 13, 11}}
TOWN :: rl.Rectangle{PANEL.x + 8, PANEL.y + 48, 166, 13} // where the town is typed

// ---------------------------------------------------------------- state

Plot :: struct {
	open: bool,
	crop: int, // -1: nothing
	grow: f32, // 0..1, 1 is ripe
	wet:  f32, // 0..1
}

// What is kept between sessions, as JSON.
Farm :: struct {
	version:   int,
	coins:     int,
	seeds:     [8]bool, // which can be planted
	seed:      int, // in hand
	up:        [len(Upgrade)]int, // by Upgrade; for sprinklers how many
	plots:     [PLOTS]Plot,
	spots:     [SPOTS]bool, // sprinklers
	resting:   bool, // the farmer has been told to
	spray:     f32, // seconds until the next sprinkling is over
	picked:    [8]int,
	seen:      i64, // when it was last saved, seconds since 1970
	corner:    int,
	scale:     int,
	quiet:     bool,
	unpinned:  bool,
	place:     Place, // whose weather it has
	// the town (town.odin)
	car:       bool,
	firms:     [len(Firm)]Firm_State,
	moral:     int, // -100..100
	choice:    int, // the one waiting for an answer, counted from 1. Kept, so that closing the game is not a way out
	stake:     f32, // what the businesses earned in a minute when it was asked
	heard:     u32, // a bit for each choice there has been
	ask_in:    f32, // seconds until the next
	help:      f32, // and until a neighbour waters a bed
	// the pasture (animals.odin)
	herd:      [HERD]Beast_State,
	pen:       [len(Pen_Up)]int,
	raid_in:   f32, // seconds until somebody comes for them; 0: not known yet
	parts:     int, // of the rocket that are done
	space:     Space, // space.odin
}

Snd :: enum {
	Plant,
	Water,
	Pick,
	Coin,
	Buy,
	No,
	Dig,
	Rustle,
	Spray,
	Cluck,
	Tick,
	Thunder,
	Car,
	Ask,
	Good,
	Bad,
	Moo,
	Baa,
	Bark,
	Howl,
	Rocket,
	Build,
	Star,
	World,
	Bell,
	Saucer,
	Card,
	Chip,
	Ball,
}

SOUNDS := [Snd]goom.Sound_Row{} // sounds/plant.snd and so on, all as they are

// assets/island.png and so on. The crops are in the order of CROPS.
Pic :: enum {
	Island,
	Tree,
	Mill,
	Stall,
	Bed,
	Mulch,
	Compost,
	Wild,
	Sprinkler,
	Cloud,
	Hen,
	Farmer,
	Butterfly,
	Can,
	Icons,
	Produce,
	Car,
	Town,
	Bakery, // in the order of Firm
	Cannery,
	Garage,
	Steelworks,
	Bank,
	Folk,
	Pasture,
	Shed,
	Barn,
	Fence,
	Coop,
	Kennel,
	Goat,
	Sheep,
	Shorn,
	Cow,
	Fox,
	Coyote,
	Dog,
	Goods, // in the order of Beast
	Cards,
	Snow_Pasture,
	Snow_Fence,
	Snow_Town,
	Snow_Island, // laid over the picture of that name
	Snow_Tree,
	Snow_Mill,
	Snow_Stall,
	Radish,
	Carrot,
	Tomato,
	Corn,
	Strawberry,
	Pumpkin,
	Sunflower,
	Moonflower,
	City, // the deck and what is far behind it
	Hotel, // in the order of Spot; to be had, then as it stands
	Diner,
	Docks,
	Museum,
	Bazaar,
	Theatre,
	Clinic,
	Vault,
	Embassy,
	Tower,
	Lift,
	Tram,
	Acts,
	Cures,
	Floors, // in the order of Floor, then the roof
	Aliens, // three pictures of each kind
	Rooms, // in the order of Climate
	Ships,
	Trips,
	Finds,
	Wares,
	Dome, // buried, then lit
	Casino, // the room, then a table from above
	Tables, // in the order of Table; under a sheet, then not
	Wheel,
	Playing, // the cards in their order, then the back
	Rocket,
	Planet, // by how good the soil is
	Pools, // by how much water there is
	Flora, // by how much lives there
	Engine,
	Homeworld,
	Tiles,
	Buildings, // in the order of Building
	Settler,
	Critter,
	Space_Cards, // the buildings, then what turns the rail over
	World_Icons,
	Space_Produce,
	Moonmoss, // in the order of SPACE_CROPS
	Glowcap,
	Starbean,
	Prism_Wheat,
	Void_Melon,
	Comet_Pepper,
	Nebula_Rose,
}
PICS := [Pic]goom.Pic_Row{}
crop_pic :: proc(crop: int) -> Pic {return Pic(int(Pic.Radish) + crop)}

Hold :: enum {
	None,
	Plant,
	Water,
	Pick,
	Collect, // in the pasture
	Carry, // a building, in space
	Window, // the island itself is being moved
}

Flyer :: struct {
	crop: int, // -1: a coin; from -2 down: what a Beast gives; CRUBEL_FLYER and up: of space
	from: rl.Vector2,
	t:    f32, // 0..1; negative waits
	pay:  int,
}

Pour :: struct {
	at: rl.Vector2,
	t:  f32,
}

Hen :: struct {
	x, to: f32,
	left:  bool,
	peck:  f32, // seconds left of it
	rest:  f32,
	hop:   f32, // 1..0
	p:     goom.Player,
}

Game :: struct {
	farm:    Farm,
	input:   goom.Input,
	at:      At,
	trip:    f32, // seconds since the car set off; 0: it is parked
	walk:    f32, // seconds since the step into the barn, or into the lift; 0: in neither
	walk_to: At,
	ct:      City_Show,
	cs:      Casino_Show,
	spot:    Spot, // whose panel it is, in the city
	fly:     f32, // seconds since the rocket was lit; 0: it stands
	sp:      Space_Show,
	roam:    [HERD]Roam,
	dog:     Dog,
	raid:    Raid,
	tufts:   [6]Tuft,
	missing: int, // taken while nobody was in the pasture to see it
	about:   f32, // seconds somebody still counts as being here
	board:   Board, // what the panel shows, if it is open
	visit:   Firm,
	swap:    bool, // the good answer is on the right
	told:    struct {
		good, changed: bool,
		coins:         int,
		left:          f32, // seconds
	},
	needle:  f32, // the morality as shown
	robbed:  [len(Firm)]f32, // seconds it still shows
	trouble: f32, // seconds until the next
	fx:      goom.Fx,
	sounds:  goom.Sfx_Queue,
	time:    f32,
	hour:    f32, // of the real day; main sets it
	moon:    f32, // its phase; main too
	sky:     Weather, // the last that was heard
	air:     Air, // as shown
	flash:   f32, // lightning, 1..0
	bolt:    f32, // seconds until the next
	bolt_x:  f32,
	asking:  bool, // the stall has a line to type a town in
	looking: Looking,
	town:    [48]u8,
	town_n:  int,
	shop:    f32, // how far the panel is open
	open:    bool,
	menu:    goom.Menu, // the stall's cards and settings
	placing: bool, // a sprinkler is in hand
	hold:    Hold,
	due:     int, // coins still flying to the sign: paid already, not counted there yet
	clink:   f32, // the sign's bounce, 1..0
	shy:     f32, // the sign's shake when there isn't enough, 1..0
	beckon:  f32, // the car's hopping when the rocket wants more of the town, 1..0
	near:    f32, // seconds since the mouse was here, counting down: nothing makes a noise by itself when it's 0
	pop:     [PLOTS]f32, // squash, 1..0
	rustle:  [PLOTS]f32,
	damp:    [PLOTS]f32, // wetness as shown: soaks in
	flyers:  [32]Flyer,
	pours:   [6]Pour,
	rain:    f32, // seconds left of it
	dry_for: f32, // seconds until the next
	hen:     Hen,
	hand:    Hand, // the farmer
	hand_p:  goom.Player,
	wage:    f32, // the coin over the farmer's head, 1..0
	mill:    f32, // turns of the sails
	quit:    bool,
	hide:    bool, // asked for
	hidden:  bool,
	had:     [2]int, // coins and crubels when it was hidden
	placed:  bool, // corner or size have changed: main sees to the window
	dirty:   bool, // worth saving now
	since:   f32, // seconds since it was saved
}

farm_new :: proc() -> (f: Farm) {
	f.version = 1
	f.coins = 0
	f.seeds[0] = true
	f.scale = 2
	for &p, i in f.plots do p = {crop = -1, open = i / COLS < 2 && i % COLS >= 1 && i % COLS <= 3}
	f.spray = EVERY[0]
	return
}

// Makes a farm out of a file that may be old, or tampered with, safe to play.
farm_mend :: proc(f: ^Farm) {
	f.parts = f.space.rocket ? len(ROCKET_PARTS) : clamp(f.parts, 0, len(ROCKET_PARTS) - 1)
	f.coins = max(f.coins, 0)
	f.seeds[0] = true
	f.seed = clamp(f.seed, 0, len(CROPS) - 1)
	if !f.seeds[f.seed] do f.seed = 0
	for u in Upgrade do f.up[int(u)] = clamp(f.up[int(u)], 0, len(UPGRADES[u].prices))
	n := 0
	for s in f.spots do n += int(s)
	f.up[int(Upgrade.Sprinkler)] = n
	for &p in f.plots {
		if p.crop < -1 || p.crop >= len(CROPS) || !p.open do p.crop = -1
		p.grow, p.wet = clamp(p.grow, 0, 1), clamp(p.wet, 0, 1)
	}
	f.spray = clamp(f.spray, 0, EVERY[0] + SPRAY_SECS)
	f.scale = clamp(f.scale, 1, 4)
	f.corner = clamp(f.corner, 0, 3)
	f.place.n = clamp(f.place.n, 0, len(f.place.name))
	town_mend(f)
	herd_mend(f)
	space_mend(&f.space)
}

game_init :: proc(g: ^Game, f: Farm) {
	g.farm = f
	g.dry_for = 150 + rand.float32() * 200
	g.hand = hand_new()
	g.hen = {x = 70, to = 120, rest = 2}
	g.hour, g.moon = 12, .5
	g.air = air_for({})
	g.needle = f32(f.moral)
	for p, i in f.plots do g.damp[i] = p.wet
	herd_place(g)
	if f.space.here do g.at = .Space
	for l, i in f.space.world do g.sp.world[i] = f32(l)
}

level :: proc(f: ^Farm, u: Upgrade) -> int {return f.up[int(u)]}

// What the next step of it costs; false if there is none.
price :: proc(f: ^Farm, u: Upgrade) -> (int, bool) {
	l := level(f, u)
	if l >= len(UPGRADES[u].prices) do return 0, false
	return UPGRADES[u].prices[l], true
}

land_price :: proc(f: ^Farm) -> int {
	n := 0
	for p in f.plots do n += int(p.open)
	return LAND[min(n, len(LAND) - 1)]
}

ripe :: proc(p: Plot) -> bool {return p.crop >= 0 && p.grow >= 1}
thirsty :: proc(p: Plot) -> bool {return p.crop >= 0 && p.grow < 1 && p.wet <= 0}
spraying :: proc(f: ^Farm) -> bool {return f.up[int(Upgrade.Sprinkler)] > 0 && f.spray < SPRAY_SECS}

// Can this spot take a sprinkler? Not where there is one, nor where it would only water meadow.
spot_free :: proc(f: ^Farm, i: int) -> bool {
	if f.spots[i] do return false
	for p in spot_plots(i) do if f.plots[p].open do return true
	return false
}

// Everything that happens by itself. Also run, a second at a time, for the time the game was shut.
farm_step :: proc(f: ^Farm, h: ^Hand, dt: f32, raining := false) {
	hand_step(f, h, dt)
	town_step(f, dt)
	herd_step(f, dt)
	h.helped = help_step(f, dt) + 1
	grows := GROWS[level(f, .Tilth)] * FARM_GROWS[standing(f)] * (1 + gives(f, .Grows))
	f.spray -= dt
	if f.spray <= 0 do f.spray += EVERY[level(f, .Pump)] + SPRAY_SECS
	gets: [PLOTS]bool
	if spraying(f) do for on, i in f.spots do if on do for p in spot_plots(i) do gets[p] = true
	for &p, i in f.plots {
		if !p.open do continue
		if p.crop >= 0 && p.wet > 0 do p.grow = min(p.grow + dt * grows / CROPS[p.crop].secs, 1)
		p.wet = max(p.wet - dt / (DRY_SECS * KEEPS[level(f, .Mulch)]), 0)
		if gets[i] do p.wet = min(p.wet + dt * SPRAY_WETS, 1)
		if raining do p.wet = min(p.wet + dt * .3, 1)
	}
}

farm_away :: proc(f: ^Farm, secs: i64) {
	h := hand_new()
	resting := f.resting
	defer f.resting = resting
	for s in 0 ..< clamp(secs, 0, AWAY_MOST) {
		if s == FARMER_SHIFT do f.resting = true
		farm_step(f, &h, 1)
		space_step(&f.space, 1, s < DRONE_SHIFT)
	}
}

// ---------------------------------------------------------------- a frame

say :: proc(g: ^Game, s: Snd, pitch: f32 = 1, gain: f32 = 1, wait: f32 = 0) {
	goom.hear(&g.sounds, s, pitch, gain, wait = wait)
}

pay :: proc(g: ^Game, n: int) -> bool {
	if g.farm.coins < n {
		g.shy = 1
		say(g, .No)
		return false
	}
	g.farm.coins -= n
	g.dirty = true
	return true
}

update :: proc(g: ^Game, dt: f32, in_: goom.Input) {
	f := &g.farm
	was := g.input.mouse
	g.input = in_
	g.time += dt
	goom.fx_update(&g.fx, dt)
	over := solid(g, in_.mouse)
	g.near = over ? 8 : max(g.near - dt, 0)
	g.about = over ? ABOUT_SECS : max(g.about - dt, 0)
	g.shop = clamp(g.shop + (g.open ? dt : -dt) * 6, 0, 1)
	g.clink = max(g.clink - dt * 5, 0)
	g.shy = max(g.shy - dt * 3, 0)
	g.beckon = max(g.beckon - dt / BECKON_SECS, 0)

	sprayed := spraying(f)
	sky_step(g, dt)
	farm_step(f, &g.hand, dt, raining(g) > .1)
	trip_step(g, dt)
	walk_step(g, dt)
	fly_step(g, dt)
	space_live(g, dt)
	city_live(g, dt)
	casino_live(g, dt)
	roam_step(g, dt)
	dog_step(g, dt)
	raid_step(g, dt)
	town_live(g, dt)
	home := g.at == .Farm
	if g.hand.helped > 0 && home do pour(g, g.hand.helped - 1, g.near > 0 ? .45 : 0)
	if spraying(f) && !sprayed && g.near > 0 && home do say(g, .Spray, gain = .5)
	farmer_show(g, dt)
	g.mill += dt * (.12 + .12 * f32(level(f, .Pump))) * (spraying(f) ? 1.6 : 1) * g.air.blow

	speed := (math.abs(in_.mouse.x - was.x) + math.abs(in_.mouse.y - was.y)) / max(dt, .001) // pixels a second
	for i in 0 ..< PLOTS {
		g.pop[i] = max(g.pop[i] - dt * 3.5, 0)
		g.rustle[i] = max(g.rustle[i] - dt * 1.4, 0)
		g.damp[i] = goom.approach(g.damp[i], f.plots[i].wet, 5, dt)
		r := plot_rect(i)
		r.y -= 8
		if home && speed > 45 && speed < 2500 && f.plots[i].crop >= 0 && goom.point_in(in_.mouse, r) {
			if g.rustle[i] < .2 && f.plots[i].grow > .4 do say(g, .Rustle, .9 + rand.float32() * .3, .35)
			g.rustle[i] = 1
		}
	}
	for &p in g.pours do p.t = max(p.t - dt * 1.7, 0)
	for &y in g.flyers {
		if y.pay == 0 do continue
		y.t += dt * 1.7
		if y.t < 1 do continue
		g.due -= y.pay
		y.pay = 0
		g.clink = 1
		if g.near > 0 do say(g, .Coin, .95 + rand.float32() * .15, .7)
	}
	hen_step(g, dt)

	if !in_.down && g.hold == .Carry do space_drop(g)
	if !in_.down && !in_.click do g.hold = .None
	in_shop := g.open && goom.point_in(in_.mouse, PANEL)
	if g.open {
		u := goom.ui_act(&g.menu, in_, dt)
		telling := g.board == .Told // the click that decided is not the one that closes
		panel(&u, g)
		goom.ui_end(&u)
		if telling && in_shop && in_.click do g.open = false
	} else if at_table(g) {
		u := goom.ui_act(&g.menu, in_, dt)
		casino_table(&u, g)
		goom.ui_end(&u)
		if in_.escape || in_.right do leave_table(g)
	} else do g.menu, g.asking = {}, false
	if in_.click && !in_shop do press(g, in_)
	else if in_.down && g.hold != .None do carry_on(g, in_)
	if (in_.escape && !g.menu.busy || in_.right) && !(g.open && g.board == .Choice) {
		g.placing = false
		g.open = false
		g.sp.plan = 0
	}
}

// Is there something of the farm under this point? Elsewhere clicks belong to the desktop.
solid :: proc(g: ^Game, p: rl.Vector2) -> bool {
	in_oval :: proc(p, c: rl.Vector2, rx, ry: f32) -> bool {
		d := (p - c) / {rx, ry}
		return d.x * d.x + d.y * d.y < 1
	}
	if p.x < 1 || p.x >= W - 1 || p.y < 0 || p.y >= H do return false
	if p.y >= 80 do return true
	if g.open && goom.point_in(p, PANEL) do return true
	if g.at == .Town {
		for k in Firm do if goom.point_in(p, firm_rect(k)) do return true
		return false
	}
	if g.at == .Pasture do return goom.point_in(p, BARN) || p.y >= 72
	if g.at == .Space do return goom.point_in(p, LANDER) || goom.point_in(p, ENGINE) || goom.point_in(p, LIFT_SPACE) || goom.point_in(p, DOME)
	if g.at == .Casino do return p.x > 5 && p.x < W - 5 && p.y > 4
	if in_city(g) {
		for k in Spot do if street(k) == g.at && goom.point_in(p, spot_place(k)) do return true
		return false
	}
	if goom.point_in(p, SHED) || goom.point_in(p, ROCKET) do return true
	if p.y >= 68 && p.x > 46 && p.x < 192 do return true
	if in_oval(p, {31, 47}, 31, 31) do return true
	return level(&g.farm, .Pump) > 0 && p.x > 195 && p.x < 224 && p.y > 28
}

// Is there a bed here with something to do? Then it comes before the hen in front of it.
wants_hand :: proc(f: ^Farm, m: rl.Vector2) -> bool {
	for p, i in f.plots do if p.open && goom.point_in(m, plot_rect(i)) do return p.crop < 0 || ripe(p) || p.wet < .5
	return false
}

// How menu.odin numbers the part with this label: so that it can be typed in at once. If that changes, it takes a click.
town_id :: proc() -> u32 {
	id := u32(2166136261)
	for c in transmute([]u8)string("Town") do id = (id ~ u32(c)) * 16777619
	return id
}

// Whatever the panel shows now.
panel :: proc(u: ^goom.Ui, g: ^Game) {
	switch g.board {
	case .Stall:  shop(u, g)
	case .Firm:   firm_panel(u, g)
	case .Choice: choice_panel(u, g)
	case .World:  world_panel(u, g)
	case .City:   city_panel(u, g)
	case .Told:
	}
}

// What is in the stall: run by the rules, and by the drawing (view.odin), which shows a card or a setting by its tag.
shop :: proc(u: ^goom.Ui, g: ^Game) {
	f := &g.farm
	for up in Upgrade do if goom.ui_button(u, card_rect(up), UPGRADES[up].name, tag = int(up)) do buy(g, up)
	opened := settings(u, g, true)
	if !g.asking do return
	enter := u.acts && u.menu.typing == town_id() && u.in_.enter
	if goom.ui_text(u, TOWN, "Town", g.town[:], &g.town_n, {take = proc(c: rune) -> rune {return c < ' ' ? 0 : c}}) && g.looking != .Yes do g.looking = .No
	if opened do u.menu.typing, u.menu.edit = town_id(), goom.text_begin(g.town_n) // after the box saw the click, which was not on it
	if !enter || g.looking == .Yes do return
	if strings.trim_space(string(g.town[:g.town_n])) == "" { // the farm is nowhere again
		f.place, g.sky, g.asking = {}, {}, false
		g.dirty = true
	} else do g.looking = .Yes // net.odin sees to it
}

// The column at the panel's right. True if the line for the town has just been opened.
settings :: proc(u: ^goom.Ui, g: ^Game, weather: bool) -> (opened: bool) {
	f := &g.farm
	for s in Setting {
		if s == .Weather && !weather do continue
		if !goom.ui_button(u, setting_rect(s), SETTINGS[s], tag = len(Upgrade) + int(s)) do continue
		say(g, .Tick)
		g.dirty = true
		switch s {
		case .Size:
			f.scale = f.scale % 4 + 1
			g.placed = true
		case .Sound: f.quiet = !f.quiet
		case .Pin:
			f.unpinned = !f.unpinned
			g.placed = true
		case .Weather:
			g.asking = !g.asking
			if g.looking != .Yes do g.looking = .No
			g.town, g.town_n = f.place.name, f.place.n
			opened = g.asking
		case .Hide: g.hide = true
		case .Off: g.quit = true
		}
	}
	return
}

press :: proc(g: ^Game, in_: goom.Input) {
	f := &g.farm
	m := in_.mouse
	if on_the_way(g) do return
	#partial switch g.at {
	case .Town:
		town_press(g, m)
		return
	case .Pasture:
		if g.open && g.board != .Choice do g.open = false
		pasture_press(g, in_)
		return
	case .Space:
		space_press(g, in_)
		return
	case .City, .Uptown:
		city_press(g, m)
		return
	case .Casino:
		casino_press(g, m)
		return
	}
	if g.placing {
		for i in 0 ..< SPOTS do if spot_free(f, i) && goom.point_in(m, spot_rect(i)) {
			cost, _ := price(f, .Sprinkler)
			g.placing = false
			if !pay(g, cost) do return
			f.spots[i] = true
			f.up[int(Upgrade.Sprinkler)] += 1
			f.spray = SPRAY_SECS // shows at once what it does
			say(g, .Buy)
			say(g, .Spray, gain = .6)
			goom.burst(&g.fx, spot_at(i), 10, 50, EARTH, {3, 2})
			return
		}
		g.placing = false
		return
	}
	if goom.point_in(m, car_rect(.Farm)) {
		if f.car {
			drive(g)
			return
		}
		if !pay(g, CAR_COST) do return
		f.car = true
		say(g, .Buy)
		goom.burst(&g.fx, CAR_FARM + {CAR_W / 2, CAR_H / 2}, 18, 70, LEAFY, {14, 7})
		return
	}
	if goom.point_in(m, SHED) {
		through(g)
		return
	}
	if goom.point_in(m, ROCKET) {
		if f.space.rocket {
			launch(g)
			return
		}
		if !rocket_ready(f) {
			say(g, .No)
			if town_wants(f) do g.beckon = 1
			return
		}
		if !pay(g, ROCKET_PARTS[f.parts]) do return
		f.parts += 1
		say(g, .Buy)
		if f.parts < len(ROCKET_PARTS) {
			goom.burst(&g.fx, {ROCKET.x + 14, ROCKET.y + ROCKET_TOPS[f.parts]}, 18, 70, rl.Color{232, 193, 112, 255}, {9, 5})
			return
		}
		space_begin(&f.space)
		say(g, .Good, wait = .4)
		goom.burst(&g.fx, {ROCKET.x + 14, ROCKET.y + 28}, 30, 90, rl.Color{232, 193, 112, 255}, {10, 24})
		return
	}
	if goom.point_in(m, STALL) {
		if g.open && g.board == .Choice do return
		if g.open do g.open = false
		else do show_board(g, .Stall)
		say(g, .Tick, g.open ? 1 : .85)
		return
	}
	for c, i in CROPS do if goom.point_in(m, pouch_rect(i)) {
		if !f.seeds[i] {
			if !pay(g, c.open) do return
			f.seeds[i] = true
			say(g, .Buy)
			r := pouch_rect(i)
			goom.burst(&g.fx, {r.x + 10, r.y + 10}, 14, 70, spread = {6, 5})
		} else do say(g, .Tick)
		f.seed = i
		g.dirty = true
		return
	}
	if goom.point_in(m, hen_rect(g)) && !wants_hand(f, m) {
		g.hen.hop = 1
		g.hen.peck = 0
		say(g, .Cluck, .95 + rand.float32() * .15)
		goom.burst(&g.fx, {g.hen.x, HEN_Y - 8}, 4, 40, rl.Color{235, 237, 233, 255}, {3, 2})
		return
	}
	if level(f, .Farmer) > 0 && goom.point_in(m, farmer_rect(&g.hand)) && !wants_hand(f, m) {
		f.resting = !f.resting
		g.dirty = true
		say(g, .Tick, f.resting ? .85 : 1)
		return
	}
	for &p, i in f.plots {
		if !goom.point_in(m, plot_rect(i)) do continue
		switch {
		case !p.open:
			if !pay(g, land_price(f)) do return
			p.open = true
			g.pop[i] = 1
			say(g, .Dig)
			goom.burst(&g.fx, plot_middle(i), 16, 70, EARTH, {9, 5})
			goom.burst(&g.fx, plot_middle(i), 10, 60, LEAFY, {9, 5})
		case p.crop < 0: g.hold = .Plant
		case ripe(p):    g.hold = .Pick
		case:            g.hold = .Water
		}
		carry_on(g, in_)
		return
	}
	if solid(g, m) do g.hold = .Window
}

// What the hand began on one bed it goes on doing on the next ones, for as long as the button is down.
carry_on :: proc(g: ^Game, in_: goom.Input) {
	if g.at == .Pasture {
		pasture_carry(g, in_)
		return
	}
	if g.at == .Space {
		space_carry(g, in_)
		return
	}
	f := &g.farm
	for &p, i in f.plots {
		if !p.open || !goom.point_in(in_.mouse, plot_rect(i)) do continue
		#partial switch g.hold {
		case .Plant:
			if p.crop >= 0 do return
			if !pay(g, CROPS[f.seed].seed) {
				g.hold = .None
				return
			}
			p.crop, p.grow = f.seed, 0
			g.pop[i] = 1
			say(g, .Plant, .9 + rand.float32() * .2)
			goom.burst(&g.fx, plot_middle(i), 5, 35, EARTH, {5, 2})
			g.dirty = true
		case .Water:
			if p.crop < 0 || ripe(p) || p.wet > .9 do return
			water(g, i)
		case .Pick:
			if ripe(p) do pick(g, i)
		}
		return
	}
}

// By the can's level: this bed, its neighbours too, all round it, everything.
can_reaches :: proc(lvl, from, to: int) -> bool {
	dx, dy := abs(from % COLS - to % COLS), abs(from / COLS - to / COLS)
	switch lvl {
	case 0: return from == to
	case 1: return dy == 0 && dx <= 1
	case 2: return dx <= 1 && dy <= 1
	}
	return true
}

soak :: proc(f: ^Farm, i: int) {
	for &p, j in f.plots do if p.open && can_reaches(level(f, .Can), i, j) do p.wet = 1
}

water :: proc(g: ^Game, i: int) {
	soak(&g.farm, i)
	pour(g, i, 1)
}

// The can over a bed, as loud as `gain`.
pour :: proc(g: ^Game, i: int, gain: f32) {pour_at(g, plot_middle(i), gain)}
pour_at :: proc(g: ^Game, at: rl.Vector2, gain: f32) {
	slot := 0
	for p, k in g.pours do if p.t < g.pours[slot].t do slot = k
	g.pours[slot] = {at, 1}
	if gain > 0 do say(g, .Water, .95 + rand.float32() * .1, gain)
}

// Takes what is ripe off a bed and sells it. Whoever picks for a wage keeps one coin in `cut`.
gather :: proc(f: ^Farm, i: int, cut := 0) -> (n, pay, kept: int) {
	p := &f.plots[i]
	n = rand.float32() < TWICE[level(f, .Compost)] ? 2 : 1
	pay = sells(f, p.crop) * n
	if cut > 0 do kept = pay / cut
	pay -= kept
	f.coins += pay
	f.picked[p.crop] += n
	p.crop, p.grow = -1, 0
	return
}

pick :: proc(g: ^Game, i: int) {
	crop := g.farm.plots[i].crop
	n, coins, _ := gather(&g.farm, i)
	picked(g, i, crop, n, coins)
	say(g, .Pick, .95 + rand.float32() * .15)
	g.dirty = true
}

// Shows it: leaves fly, the harvest is on its way to the sign.
picked :: proc(g: ^Game, i, crop, n, coins: int) {
	at := plot_middle(i)
	for k in 0 ..< n {
		part := k == 0 ? coins - coins / n * (n - 1) : coins / n
		for &y in g.flyers do if y.pay == 0 {
			y = {crop, at + {f32(k) * 6 - 3, -6}, -f32(k) * .15, part}
			g.due += part
			break
		}
	}
	goom.burst(&g.fx, at + {0, -4}, 8, 60, LEAFY, {7, 5})
	goom.floater(&g.fx, at + {0, -16}, n > 1 ? rl.Color{223, 132, 165, 255} : rl.Color{232, 193, 112, 255}, 10, "+%d", coins)
	g.pop[i] = .6
}

buy :: proc(g: ^Game, u: Upgrade) {
	f := &g.farm
	cost, more := price(f, u)
	if !more do return
	if u == .Sprinkler {
		if f.coins < cost {
			pay(g, cost) // says no
			return
		}
		for i in 0 ..< SPOTS do if spot_free(f, i) {
			g.placing = true
			g.open = false
			say(g, .Tick)
			return
		}
		g.shy = 1
		say(g, .No)
		return
	}
	if !pay(g, cost) do return
	f.up[int(u)] += 1
	say(g, .Buy)
	#partial switch u {
	case .Tilth, .Mulch, .Compost:
		for p, i in f.plots do if p.open {
			g.pop[i] = 1
			goom.burst(&g.fx, plot_middle(i), 4, 45, u == .Mulch ? rl.Color{232, 193, 112, 255} : u == .Tilth ? EARTH : LEAFY, {9, 4})
		}
	case .Farmer:
		f.resting = false
		if f.up[int(u)] == 1 {
			g.hand = {at = FARMER_COMES, left = true}
			g.open = false // to see who comes
		}
	case .Pump:
		if f.up[int(u)] == 1 do goom.burst(&g.fx, {210, 90}, 30, 90, rl.Color{215, 181, 148, 255}, {14, 6})
	}
}

EARTH :: rl.Color{122, 72, 65, 255}
LEAFY :: rl.Color{117, 167, 67, 255}

hen_rect :: proc(g: ^Game) -> rl.Rectangle {return {g.hen.x - 7, HEN_Y - 13, 14, 13}}

hen_step :: proc(g: ^Game, dt: f32) {
	h := &g.hen
	h.p.time += dt
	h.hop = max(h.hop - dt * 2.6, 0)
	if h.hop > 0 do return
	if h.peck > 0 {
		h.peck -= dt
		goom.anim_play(&h.p, "peck")
		return
	}
	if h.rest > 0 {
		h.rest -= dt
		goom.anim_play(&h.p, "idle")
		if h.rest <= 0 {
			if rand.float32() < .5 do h.peck = .8 + rand.float32()
			else do h.to = 58 + rand.float32() * 124
		}
		return
	}
	d := h.to - h.x
	if abs(d) < 1 {
		h.rest = .8 + rand.float32() * 3
		return
	}
	h.left = d < 0
	h.x += (d < 0 ? -1 : 1) * min(14 * dt, abs(d))
	goom.anim_play(&h.p, "walk")
}
