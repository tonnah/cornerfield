// The town: a car to get there, businesses to buy, and what owning them does to a person. No raylib calls here either.
package cornerfield

import "core:math"
import "core:math/rand"
import goom "../../goomengine/goom"
import rl "vendor:raylib"

// ---------------------------------------------------------------- numbers to balance with

CAR_COST :: 600
TILL_MINS := [4]f32{10, 20, 35, 60} // how long a till goes on filling, by what holds it
MORE_EACH :: .3 // the first upgrade of every business, per level
STEPS :: 3 // levels of an upgrade
ASK_FIRST :: 40 // seconds after the first business until somebody wants something decided
ASK_LEAST, ASK_MOST :: 7 * 60, 11 * 60 // and then until the next
STRIKE_SECS :: 120
TROUBLE_LEAST, TROUBLE_MOST :: 6 * 60, 10 * 60
HELP_EVERY :: 12 // seconds between two beds the neighbours water
TIERS := [3]int{20, 50, 80} // of 100, either way

// By how people think of you: from feared (0) over unknown (3) to beloved (6).
TOWN_PAYS := [7]f32{1.8, 1.45, 1.2, 1, .92, .85, .8}
TOWN_HOLDS := [7]f32{1, 1, 1, 1, 1.3, 1.7, 2.2}
FARM_SELLS := [7]f32{.7, .8, .9, 1, 1.1, 1.2, 1.35}
FARM_GROWS := [7]f32{1, 1, 1, 1, 1, 1, 1.2}
TOWN_COSTS := [7]f32{.8, .8, 1, 1, 1, 1, 1}

Standing :: struct {
	name, perk, cost: string,
}
STANDINGS := [7]Standing {
	{"Feared", "Town +80%, bribes", "Harvests -30%, break-ins, strikes"},
	{"Crooked", "Town +45%, bribes: all 20% off", "Harvests -20%, break-ins"},
	{"Sharp", "Town +20%", "Harvests -10%"},
	{"Unknown", "Nobody talks about you", ""},
	{"Decent", "Harvests +10%, bigger tills", "Town -8%"},
	{"Trusted", "Harvests +20%, neighbours water", "Town -15%"},
	{"Beloved", "Harvests +35%, crops grow faster", "Town -20%"},
}

Firm :: enum {
	Bakery,
	Cannery,
	Garage,
	Steelworks,
	Bank,
}

Does :: enum {
	More, // it earns more
	Holds, // its till fills for longer
	Kind, // good deeds count for more
	Sells, // harvests bring more
	Cheaper, // everything in town
	Grows, // crops, faster
	Others, // the other businesses earn more
}

Firm_Up :: struct {
	name: string,
	does: Does,
	says: string,
}

Firm_Info :: struct {
	name: string,
	cost: int,
	pays: f32, // coins a second
	ups:  [3]Firm_Up,
}

FIRMS := [Firm]Firm_Info {
	.Bakery     = {"Bakery", 2500, 1.5, {{"Ovens", .More, "Earns a third more"}, {"Shelves", .Holds, "The till fills for longer"}, {"Bread for the poor", .Kind, "Good deeds are noticed more"}}},
	.Cannery    = {"Cannery", 8000, 4, {{"Conveyor", .More, "Earns a third more"}, {"Warehouse", .Holds, "The till fills for longer"}, {"Farm contract", .Sells, "Your harvests sell for more"}}},
	.Garage     = {"Garage", 22000, 9, {{"Hoist", .More, "Earns a third more"}, {"Tow truck", .Holds, "The till fills for longer"}, {"Builders' vans", .Cheaper, "All in town costs less"}}},
	.Steelworks = {"Steelworks", 60000, 20, {{"Furnace", .More, "Earns a third more"}, {"Rail line", .Holds, "The till fills for longer"}, {"Tractors", .Grows, "Your crops grow faster"}}},
	.Bank       = {"Bank", 150000, 42, {{"Loans", .More, "Earns a third more"}, {"Vault", .Holds, "The till fills for longer"}, {"Shares", .Others, "Other businesses earn more"}}},
}
UP_COSTS := [STEPS]f32{.3, .6, 1.1} // times what the business cost
UP_BY := #partial [Does]f32{.Kind = .2, .Sells = .06, .Cheaper = .06, .Grows = .06, .Others = .07} // per level

Side :: struct {
	says:  string, // on the button
	mins:  f32, // of everything the businesses earn
	moral: int,
}
Choice :: struct {
	firm: int, // whose it is; -1: anybody's
	says: [2]string,
	good: Side, // costs
	bad:  Side, // pays
}

ANY :: -1
CHOICES := [?]Choice {
	{0, {"A hungry boy took a loaf. The", "baker has him by the ear."}, {"Feed him", 1.5, 8}, {"Bill his mother", 1.5, 8}},
	{0, {"Cheap flour is on offer. A third", "of it is chalk. Nobody can tell."}, {"Buy real flour", 2, 9}, {"Buy the chalk", 2.5, 10}},
	{0, {"Yesterday's bread. The poorhouse", "asks for it, the pig farm pays."}, {"Poorhouse", 1.5, 8}, {"Pig farm", 1.5, 7}},
	{1, {"Forty tins have swollen lids.", "The labels are on already."}, {"Bury them", 2, 10}, {"Ship them", 2.5, 12}},
	{1, {"A girl of eleven wants work. Her", "hands would fit the machine."}, {"Pay her school", 2, 11}, {"Hire her", 2.5, 13}},
	{1, {"The river runs pink below the", "cannery. Filters are not cheap."}, {"Buy filters", 2.5, 11}, {"Let it run", 2.5, 10}},
	{2, {"A widow's car needs one screw.", "She doesn't know that."}, {"One screw, free", 1.5, 8}, {"Sell an engine", 2, 9}},
	{2, {"A batch of brakes is bad. Thirty", "people are driving on them."}, {"Call them back", 2.5, 12}, {"Say nothing", 2.5, 13}},
	{2, {"The inspector found something.", "His hand is open behind him."}, {"Pay the fine", 2, 9}, {"Fill the hand", 2, 10}},
	{3, {"The rolls took two of a man's", "fingers. He has four children."}, {"Pay him for life", 2.5, 12}, {"Replace him", 2, 12}},
	{3, {"They ask for a ten hour day.", "It is twelve now."}, {"Ten hours", 2.5, 11}, {"Fourteen", 3, 13}},
	{3, {"A general wants shells, and no", "questions about where they go."}, {"Turn him away", 2, 10}, {"Cast shells", 3, 14}},
	{4, {"A farmer missed one payment.", "His land lies next to yours."}, {"Give him time", 2, 10}, {"Take the land", 3, 13}},
	{4, {"An old man died and left a full", "account. No one else knows."}, {"Find his family", 2, 10}, {"Close the book", 3, 13}},
	{4, {"One rumour would empty the bank", "across the street."}, {"Lend to them", 2.5, 11}, {"Start it", 3, 13}},
	{ANY, {"The town's well is dry.", "Yours is full."}, {"Open the gate", 1.5, 9}, {"Sell by the cup", 2, 10}},
	{ANY, {"One of your workers is collecting", "names for a union."}, {"Sign it too", 2, 10}, {"Sack the lot", 2, 11}},
	{ANY, {"The orphanage lost its roof. The", "ground under it is worth a lot."}, {"Mend the roof", 2, 11}, {"Buy the ground", 2.5, 12}},
	{ANY, {"The mayor is short of money for", "his campaign. He has a good memory."}, {"Tell the paper", 1.5, 9}, {"Buy the mayor", 2.5, 12}},
	{ANY, {"Smoke hangs over the school. A", "taller chimney would clear it."}, {"Build it", 2.5, 10}, {"Move the school", 2, 11}},
}

// ---------------------------------------------------------------- places (art/town.py draws them there)

At :: enum {
	Farm,
	Town,
	Pasture, // animals.odin
	Space, // space.odin
	City, // city.odin, over that
	Uptown, // uptown.odin, its other street
	Casino, // casino.odin, under it
}
Board :: enum { // what the panel has on it
	Stall,
	Firm,
	Choice,
	Told, // what came of it
	World, // in space
	City,
}

STREET :: 122 // the feet of the buildings
FIRM_W :: 46
FIRM_TALL := [Firm]f32{.Bakery = 44, .Cannery = 54, .Garage = 42, .Steelworks = 68, .Bank = 58}
CAR_W, CAR_H :: 38, 22
CAR_FARM :: rl.Vector2{4, 126}
CAR_TOWN :: rl.Vector2{100, 124}
LEDGER :: rl.Rectangle{62, 151, 171, 19} // how people think of you

firm_rect :: proc(k: Firm) -> rl.Rectangle {return {5 + f32(int(k)) * FIRM_W, STREET - FIRM_TALL[k], FIRM_W, FIRM_TALL[k]}}
car_rect :: proc(at: At) -> rl.Rectangle {
	p := at == .Farm ? CAR_FARM : CAR_TOWN
	return {p.x + 1, p.y + 3, CAR_W - 2, CAR_H - 3}
}
firm_row :: proc(k: int) -> rl.Rectangle {return {PANEL.x + 6, PANEL.y + 18 + f32(k) * 13, PANEL.width - 12, 13}}
FIRM_BUY :: rl.Rectangle{PANEL.x + 122, PANEL.y + 29, 66, 18}
side_rect :: proc(k: int) -> rl.Rectangle {return {PANEL.x + 6 + f32(k) * 93, PANEL.y + 39, 91, 29}}
// Where a tier begins, on the scale of the ledger.
moral_x :: proc(m: f32) -> f32 {return LEDGER.x + 85 + m * .66}

// ---------------------------------------------------------------- the way there

LEFT :: f32(.9) // seconds until the car is out of the picture
SUNK :: f32(1.25) // the one place has gone down
RISEN :: f32(1.6) // the other has come up
TRIP :: f32(2.5) // parked

drive :: proc(g: ^Game) {
	if on_the_way(g) || !g.farm.car do return
	g.trip = .001
	g.placing, g.hold = false, .None
	if g.board != .Choice do g.open = false
	say(g, .Car, g.at == .Farm ? 1 : 1.06)
}

trip_step :: proc(g: ^Game, dt: f32) {
	if g.trip <= 0 do return
	was := g.trip
	g.trip += dt
	if was < SUNK && g.trip >= SUNK {
		g.at = g.at == .Farm ? .Town : .Farm
		g.fx, g.flyers, g.pours, g.due = {}, {}, {}, 0 // what flew there stays there
	}
	if g.trip >= TRIP do g.trip = 0
}

car_x :: proc(g: ^Game) -> f32 {
	at := g.at == .Farm ? CAR_FARM.x : CAR_TOWN.x
	off: f32 = g.at == .Farm ? -CAR_W - 4 : W + 4 // the town's road comes in from the right
	switch {
	case g.trip <= 0:    return at
	case g.trip < LEFT:  return at + (off - at) * goom.ease_in(g.trip / LEFT)
	case g.trip < RISEN: return off
	}
	return off + (at - off) * goom.ease_out((g.trip - RISEN) / (TRIP - RISEN))
}
car_left :: proc(g: ^Game) -> bool {
	leaving := g.trip > 0 && g.trip < SUNK
	return (g.at == .Farm) == leaving
}

// How far down the ground is, 0..1.
sunk :: proc(g: ^Game) -> f32 {
	if g.fly > 0 {
		if g.fly <= GONE || g.fly >= FLY_RISEN do return 0
		if g.fly < FLY_SUNK do return goom.smooth((g.fly - GONE) / (FLY_SUNK - GONE))
		return 1 - goom.smooth((g.fly - FLY_SUNK) / (FLY_RISEN - FLY_SUNK))
	}
	if g.walk > 0 do return goom.smooth(1 - abs(g.walk / WALK * 2 - 1))
	if g.trip <= LEFT || g.trip >= RISEN do return 0
	if g.trip < SUNK do return goom.smooth((g.trip - LEFT) / (SUNK - LEFT))
	return 1 - goom.smooth((g.trip - SUNK) / (RISEN - SUNK))
}

// ---------------------------------------------------------------- business

Firm_State :: struct {
	owned: bool,
	up:    [3]int,
	till:  f32,
	shut:  f32, // seconds the strike goes on
}

// -3 to 3.
tier :: proc(moral: int) -> (t: int) {
	for edge in TIERS do t += int(abs(moral) >= edge)
	return moral < 0 ? -t : t
}
standing :: proc(f: ^Farm) -> int {return tier(f.moral) + 3} // for the tables above

// What all of the businesses' upgrades of this kind come to: .18 is 18% .
gives :: proc(f: ^Farm, what: Does) -> (sum: f32) {
	for s, k in f.firms do if s.owned do for up, j in FIRMS[Firm(k)].ups do if up.does == what do sum += f32(s.up[j]) * UP_BY[what]
	return
}

// Coins a second, if nobody is on strike.
firm_pays :: proc(f: ^Farm, k: Firm) -> f32 {
	s := f.firms[int(k)]
	pays := FIRMS[k].pays * (1 + f32(s.up[0]) * MORE_EACH) * TOWN_PAYS[standing(f)]
	if k != .Bank do pays *= 1 + gives(f, .Others)
	return pays
}
firm_holds :: proc(f: ^Farm, k: Firm) -> f32 {
	return firm_pays(f, k) * TILL_MINS[f.firms[int(k)].up[1]] * 60 * TOWN_HOLDS[standing(f)]
}
town_pays :: proc(f: ^Farm) -> (sum: f32) {
	for s, k in f.firms do if s.owned do sum += firm_pays(f, Firm(k))
	return
}

town_price :: proc(f: ^Farm, coins: f32) -> int {return tidy(coins * TOWN_COSTS[standing(f)] * (1 - gives(f, .Cheaper)))}
firm_price :: proc(f: ^Farm, k: Firm) -> int {return town_price(f, f32(FIRMS[k].cost))}
up_price :: proc(f: ^Farm, k: Firm, j: int) -> (int, bool) {
	l := f.firms[int(k)].up[j]
	if l >= STEPS do return 0, false
	return town_price(f, f32(FIRMS[k].cost) * UP_COSTS[l]), true
}

// Two digits and noughts: what the small numbers can show.
tidy :: proc(v: f32) -> int {
	n := max(int(math.round(v)), 0)
	step := 1
	for n / step >= 100 do step *= 10
	return (n + step / 2) / step * step
}

// What one of these brings now.
sells :: proc(f: ^Farm, crop: int) -> int {
	return max(int(math.round(f32(CROPS[crop].sells) * FARM_SELLS[standing(f)] * (1 + gives(f, .Sells)))), 1)
}

// What goes on there by itself, also while the game is shut: tills fill up, and then they are full. Nothing bad happens to anybody who is away.
town_step :: proc(f: ^Farm, dt: f32) {
	for &s, k in f.firms {
		if !s.owned do continue
		if s.shut > 0 {
			s.shut = max(s.shut - dt, 0)
			continue
		}
		most := firm_holds(f, Firm(k))
		if s.till < most do s.till = min(s.till + firm_pays(f, Firm(k)) * dt, most) // more than fits stays, if it was earned in better times
	}
}

till_full :: proc(f: ^Farm, k: Firm) -> bool {return f.firms[int(k)].owned && f.firms[int(k)].till >= firm_holds(f, k) * .99}

// Neighbours water one bed now and then, if they like you. Which one, or -1.
help_step :: proc(f: ^Farm, dt: f32) -> int {
	if standing(f) < 5 do return -1
	f.help -= dt
	if f.help > 0 do return -1
	f.help = HELP_EVERY
	for &p, i in f.plots do if p.open && thirsty(p) {
		p.wet = 1
		return i
	}
	return -1
}

town_mend :: proc(f: ^Farm) {
	f.moral = clamp(f.moral, -100, 100)
	f.choice = clamp(f.choice, 0, len(CHOICES))
	f.stake = max(f.stake, 0)
	f.ask_in = clamp(f.ask_in, 0, ASK_MOST)
	for &s, k in f.firms {
		for &l in s.up do l = clamp(l, 0, STEPS)
		if !s.owned do s = {}
		s.till = clamp(s.till, 0, 1e7)
		s.shut = clamp(s.shut, 0, STRIKE_SECS)
		if s.owned do f.car = true
	}
	if f.choice > 0 && !choice_fits(f, f.choice - 1) do f.choice = 0
}

// ---------------------------------------------------------------- being asked

choice_fits :: proc(f: ^Farm, i: int) -> bool {
	who := CHOICES[i].firm
	if who != ANY do return f.firms[who].owned
	for s in f.firms do if s.owned do return true
	return false
}

// The next one, of those not heard yet; when all have been heard they come again.
choice_next :: proc(f: ^Farm) -> bool {
	for _ in 0 ..< 2 {
		can: [len(CHOICES)]int
		n := 0
		for _, i in CHOICES do if choice_fits(f, i) && f.heard & (1 << uint(i)) == 0 {
			can[n] = i
			n += 1
		}
		if n > 0 {
			i := can[rand.int_max(n)]
			f.heard |= 1 << uint(i)
			f.choice = i + 1
			f.stake = town_pays(f) * 60 * (.85 + rand.float32() * .3)
			return true
		}
		f.heard = 0
	}
	return false
}

// What a side costs or brings: fixed when they ask, so that waiting or shopping first changes nothing.
side_coins :: proc(f: ^Farm, s: Side) -> int {return max(tidy(f.stake * s.mins), 10)}

// All there is, in the sign and in the tills.
wealth :: proc(f: ^Farm) -> int {
	sum := f.coins
	for s in f.firms do sum += int(s.till)
	return sum
}

// From the sign first, then from the tills. Who has less gives what there is.
give :: proc(f: ^Farm, n: int) -> (gave: int) {
	gave = min(n, wealth(f))
	left := gave
	from := min(left, f.coins)
	f.coins -= from
	left -= from
	for &s in f.firms {
		if left <= 0 do break
		take := min(left, int(s.till))
		s.till -= f32(take)
		left -= take
	}
	return
}

decide :: proc(g: ^Game, good: bool) {
	f := &g.farm
	if f.choice == 0 do return
	c := CHOICES[f.choice - 1]
	was := standing(f)
	g.told = {good = good}
	if good {
		g.told.coins = give(f, side_coins(f, c.good))
		f.moral = min(f.moral + int(math.round(f32(c.good.moral) * (1 + gives(f, .Kind)))), 100)
		say(g, .Good)
	} else {
		g.told.coins = side_coins(f, c.bad)
		f.coins += g.told.coins
		coins_fly(g, {PANEL.x + PANEL.width / 2, PANEL.y + 50}, g.told.coins)
		f.moral = max(f.moral - c.bad.moral, -100)
		say(g, .Bad)
	}
	g.told.changed = standing(f) != was
	g.told.left = g.told.changed ? 6 : 3
	f.choice = 0
	f.ask_in = ASK_LEAST + rand.float32() * (ASK_MOST - ASK_LEAST)
	show_board(g, .Told)
	g.dirty = true
}

// Everything of the town that needs somebody to be there.
town_live :: proc(g: ^Game, dt: f32) {
	f := &g.farm
	g.needle = goom.approach(g.needle, f32(f.moral), 3, dt)
	for &r in g.robbed do r = max(r - dt, 0)
	if in_space(g) do return // nobody can ask anything there, nor do any harm here
	any := false
	for s in f.firms do any ||= s.owned
	if !any do return

	if f.choice == 0 && !(g.open && g.board == .Told) {
		f.ask_in -= dt
		if f.ask_in <= 0 && choice_next(f) do g.dirty = true
	}
	if f.choice > 0 && !g.open && !g.placing && !on_the_way(g) && g.raid.phase == .None {
		g.swap = rand.float32() < .5
		show_board(g, .Choice)
		if g.near > 0 do say(g, .Ask)
	}
	if g.open && g.board == .Told {
		g.told.left -= dt
		if g.told.left <= 0 do g.open = false
	}

	if g.hidden do return
	if standing(f) > 1 {
		g.trouble = 0
		return
	}
	if g.trouble <= 0 do g.trouble = TROUBLE_LEAST + rand.float32() * (TROUBLE_MOST - TROUBLE_LEAST)
	g.trouble -= dt
	if g.trouble <= 0 do trouble(g)
}

// Somebody gets their own back.
trouble :: proc(g: ^Game) {
	f := &g.farm
	have: [len(Firm)]int
	n := 0
	for s, k in f.firms do if s.owned && s.shut <= 0 {
		have[n] = k
		n += 1
	}
	if n == 0 do return
	k := have[rand.int_max(n)]
	if standing(f) == 0 && rand.float32() < .5 do f.firms[k].shut = STRIKE_SECS
	else {
		f.firms[k].till *= .5
		g.robbed[k] = 90
	}
	if g.near > 0 && g.at == .Town do say(g, .No)
	g.dirty = true
}

show_board :: proc(g: ^Game, b: Board) {
	g.menu, g.asking = {}, false
	g.open, g.board = true, b
}

// ---------------------------------------------------------------- the hand in town

town_press :: proc(g: ^Game, m: rl.Vector2) {
	busy := g.open && g.board == .Choice // that comes first
	if goom.point_in(m, car_rect(.Town)) {
		drive(g)
		return
	}
	for k in Firm do if goom.point_in(m, firm_rect(k)) {
		took := collect(g, k)
		if busy do return
		if g.open && g.board == .Firm && g.visit == k && !took {
			g.open = false
			say(g, .Tick, .85)
			return
		}
		g.visit = k
		show_board(g, .Firm)
		if !took do say(g, .Tick)
		return
	}
	if !busy do g.open = false
	if solid(g, m) do g.hold = .Window
}

collect :: proc(g: ^Game, k: Firm) -> bool {
	s := &g.farm.firms[int(k)]
	n := int(s.till)
	if n < 1 do return false
	s.till -= f32(n)
	g.farm.coins += n
	r := firm_rect(k)
	coins_fly(g, {r.x + r.width / 2, r.y + r.height - 14}, n)
	say(g, .Pick, 1.1)
	g.dirty = true
	return true
}

// Coins on their way to the sign, which counts them when they land.
coins_fly :: proc(g: ^Game, from: rl.Vector2, n: int) {
	many := min(n, 6)
	for k in 0 ..< many {
		part := n / many + (k == 0 ? n % many : 0)
		for &y in g.flyers do if y.pay == 0 {
			y = {-1, from + {f32(k * 7 % 11) - 5, f32(k * 5 % 7) - 3}, -f32(k) * .09, part}
			g.due += part
			break
		}
	}
	goom.floater(&g.fx, from - {0, 10}, rl.Color{232, 193, 112, 255}, 10, "+%d", n)
}

// What is on the panel in town: run by the rules and by the drawing, as the stall is.
firm_panel :: proc(u: ^goom.Ui, g: ^Game) {
	f := &g.farm
	k := g.visit
	s := &f.firms[int(k)]
	if !s.owned {
		if !goom.ui_button(u, FIRM_BUY, "Buy") || !pay(g, firm_price(f, k)) do return
		first := true
		for q in f.firms do if q.owned do first = false
		s^ = {owned = true}
		if first do f.ask_in = ASK_FIRST
		say(g, .Buy)
		r := firm_rect(k)
		goom.burst(&g.fx, {r.x + r.width / 2, r.y + 14}, 24, 80, rl.Color{232, 193, 112, 255}, {16, 8})
		return
	}
	for up, j in FIRMS[k].ups {
		if !goom.ui_button(u, firm_row(j), up.name, tag = j) do continue
		cost, more := up_price(f, k, j)
		if !more || !pay(g, cost) do continue
		s.up[j] += 1
		say(g, .Buy)
		r := firm_rect(k)
		goom.burst(&g.fx, {r.x + r.width / 2, r.y + 14}, 12, 60, rl.Color{215, 181, 148, 255}, {16, 8})
	}
}

choice_panel :: proc(u: ^goom.Ui, g: ^Game) {
	if g.farm.choice == 0 do return
	c := CHOICES[g.farm.choice - 1]
	good := goom.ui_button(u, side_rect(g.swap ? 1 : 0), c.good.says, tag = 0)
	bad := goom.ui_button(u, side_rect(g.swap ? 0 : 1), c.bad.says, tag = 1)
	if good || bad do decide(g, good)
}
