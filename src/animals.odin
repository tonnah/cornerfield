// The pasture behind the hedge: hens, goats, sheep and cows, what they give, and the fox and the coyote who come for them. No raylib calls here either.
package cornerfield

import "core:math"
import "core:math/rand"
import goom "../../goomengine/goom"
import rl "vendor:raylib"

// ---------------------------------------------------------------- numbers to balance with

Beast :: enum {
	Hen,
	Goat,
	Sheep,
	Cow,
}

Beast_Info :: struct {
	name:  string,
	cost:  int, // the first one
	pays:  int, // for what it gives
	secs:  f32, // to make one
	most:  int,
	walks: f32, // pixels a second
	size:  rl.Vector2, // how much of it there is to click
}

BEASTS := [Beast]Beast_Info {
	.Hen   = {"Hen", 60, 6, 60, 8, 15, {14, 13}},
	.Goat  = {"Goat", 600, 55, 150, 5, 13, {18, 18}},
	.Sheep = {"Sheep", 2400, 330, 300, 5, 9, {20, 16}},
	.Cow   = {"Cow", 9000, 1500, 480, 4, 7, {28, 21}},
}
HERD :: 22 // all the .most together
DEARER :: 1.3 // each one more of a kind
HOLDS :: 3 // it goes on making things until this many wait

Pen_Up :: enum {
	Clover,
	Fence,
	Dog,
}
PEN_UPS := [Pen_Up]Upgrade_Info {
	.Clover = {"Clover", "They give more often", {150, 1200, 8000, 30000}},
	.Fence  = {"Fence", "Keeps more out", {200, 1800, 12000}},
	.Dog    = {"Dog", "Chases what gets in", {400, 3000, 15000}},
}
CLOVER := [5]f32{1, 1.2, 1.45, 1.75, 2.1} // by Clover: how fast they make things
FENCE := [4]f32{1, 1.6, 2.5, 4} // by Fence: times as long between two raids
DOG_RUNS := [4]f32{0, 36, 48, 62} // by Dog

RAID_LEAST, RAID_MOST :: 5 * 60, 9 * 60 // seconds between two, only counted while somebody is about
NIGHT_RAIDS :: 1.6 // the clock runs that much faster in the dark
ABOUT_SECS :: 180 // how long after the mouse was here somebody still counts as about
PROWL_SECS :: 9 // seconds outside the fence before it comes in

Prowler :: enum {
	Fox, // hens
	Coyote, // goats and sheep. A cow is too much for either
}
Prowler_Info :: struct {
	runs, drags: f32, // pixels a second, and with something in its mouth
	takes:       int, // at most, in one raid
	nerve:       int, // hits until it has had enough
}
PROWLERS := [Prowler]Prowler_Info {
	.Fox    = {54, 34, 3, 1},
	.Coyote = {48, 27, 2, 3},
}

// ---------------------------------------------------------------- places (art/make.py draws them there)

BARN :: rl.Rectangle{8, 38, 64, 64}
SHED :: rl.Rectangle{101, 34, 46, 40} // the same barn, over the hedge of the farm
PEN :: rl.Rectangle{16, 108, 208, 35} // where feet can be
BEHIND :: f32(89) // the feet of who is outside the fence
KENNEL_AT :: rl.Vector2{84, 104}
COOP_AT :: rl.Vector2{212, 110}
PEN_CARDS :: len(Beast) + len(Pen_Up)
pen_card :: proc(i: int) -> rl.Rectangle {return {61 + f32(i) * 24.5, 150, 23, 23}}

// ---------------------------------------------------------------- state

Beast_State :: struct {
	kind: int, // of Beast, counted from 1; 0: nobody
	made: f32, // 1: there is one to be had
}

// Where one is and what it is up to: not worth keeping.
Roam :: struct {
	at, to: rl.Vector2, // the feet
	left:   bool,
	rest:   f32, // seconds of standing about
	eats:   bool,
	hop:    f32, // 1..0
	fright: f32, // seconds
	p:      goom.Player,
}

Raid_Phase :: enum {
	None,
	Prowl, // outside the fence
	Hunt,
	Drag, // off with one
	Flee,
}
Raid :: struct {
	phase:  Raid_Phase,
	who:    Prowler,
	at:     rl.Vector2,
	left:   bool,
	hits:   int,
	took:   int,
	prey:   int, // of the herd: on the hunt
	mouth:  Beast_State, // what it drags
	t:      f32, // seconds in this phase
	stun:   f32, // knocked back
	hop:    f32,
	p:      goom.Player,
}
Tuft :: struct {
	at:   rl.Vector2,
	kind: Beast,
	t:    f32, // seconds it still lies there
}

beast_count :: proc(f: ^Farm, k: Beast) -> (n: int) {
	for b in f.herd do n += int(b.kind == int(k) + 1)
	return
}
beast_price :: proc(f: ^Farm, k: Beast) -> (int, bool) {
	n := beast_count(f, k)
	return tidy(f32(BEASTS[k].cost) * math.pow(f32(DEARER), f32(n))), n < BEASTS[k].most
}
pen_level :: proc(f: ^Farm, u: Pen_Up) -> int {return f.pen[int(u)]}
pen_price :: proc(f: ^Farm, u: Pen_Up) -> (int, bool) {
	l := pen_level(f, u)
	if l >= len(PEN_UPS[u].prices) do return 0, false
	return PEN_UPS[u].prices[l], true
}
// What an egg, or whatever it gives, brings: a harvest like any other.
beast_pays :: proc(f: ^Farm, k: Beast) -> int {
	return max(int(math.round(f32(BEASTS[k].pays) * FARM_SELLS[standing(f)] * (1 + gives(f, .Sells)))), 1)
}
beast_secs :: proc(f: ^Farm, k: Beast) -> f32 {return BEASTS[k].secs / CLOVER[pen_level(f, .Clover)]}

// Also while the game is shut. Nobody comes for them then.
herd_step :: proc(f: ^Farm, dt: f32) {
	for &b in f.herd do if b.kind > 0 do b.made = min(b.made + dt / beast_secs(f, Beast(b.kind - 1)), HOLDS)
}

herd_mend :: proc(f: ^Farm) {
	have: [len(Beast)]int
	for &b in f.herd {
		if b.kind < 1 || b.kind > len(Beast) do b = {}
		else {
			have[b.kind - 1] += 1
			if have[b.kind - 1] > BEASTS[Beast(b.kind - 1)].most do b = {}
		}
		b.made = clamp(b.made, 0, HOLDS)
	}
	for u in Pen_Up do f.pen[int(u)] = clamp(f.pen[int(u)], 0, len(PEN_UPS[u].prices))
	f.raid_in = clamp(f.raid_in, 0, RAID_MOST * FENCE[3])
}

somewhere :: proc() -> rl.Vector2 {return {PEN.x + rand.float32() * PEN.width, PEN.y + rand.float32() * PEN.height}}

herd_place :: proc(g: ^Game) {
	for &r in g.roam {
		p := somewhere()
		r = {at = p, to = p, rest = rand.float32() * 4, left = rand.float32() < .5}
	}
	g.dog.at = KENNEL_AT
}

// ---------------------------------------------------------------- the way through the barn

WALK :: f32(.7) // seconds; the places change half way

through :: proc(g: ^Game) {
	if on_the_way(g) do return
	g.walk, g.walk_to = .001, g.at == .Farm ? .Pasture : .Farm
	g.placing, g.hold = false, .None
	if g.board != .Choice do g.open = false
	say(g, .Rustle, .7, .8)
}

walk_step :: proc(g: ^Game, dt: f32) {
	if g.walk <= 0 do return
	was := g.walk
	g.walk += dt
	if was < WALK / 2 && g.walk >= WALK / 2 {
		g.at = g.walk_to
		g.fx, g.flyers, g.pours, g.due = {}, {}, {}, 0
	}
	if g.walk >= WALK do g.walk = 0
}

on_the_way :: proc(g: ^Game) -> bool {return g.trip > 0 || g.walk > 0 || g.fly > 0}

// ---------------------------------------------------------------- the herd's day

@(private = "file")
far :: proc(a, b: rl.Vector2) -> f32 {return math.hypot(a.x - b.x, a.y - b.y)}

// Towards it by at most `by`. True once there.
@(private = "file")
step_to :: proc(at: ^rl.Vector2, to: rl.Vector2, by: f32, left: ^bool) -> bool {
	d := far(at^, to)
	if abs(to.x - at.x) > .5 do left^ = to.x < at.x
	if d <= by {
		at^ = to
		return true
	}
	at^ += (to - at^) / d * by
	return false
}

hunted :: proc(who: Prowler, kind: int) -> bool {
	if kind == 0 do return false
	k := Beast(kind - 1)
	return who == .Fox ? k == .Hen : k == .Goat || k == .Sheep
}

roam_step :: proc(g: ^Game, dt: f32) {
	raid := &g.raid
	inside := raid.phase == .Hunt || raid.phase == .Drag
	for b, i in g.farm.herd {
		if b.kind == 0 do continue
		r := &g.roam[i]
		info := BEASTS[Beast(b.kind - 1)]
		r.p.time += dt
		r.hop = max(r.hop - dt * 2.6, 0)
		r.fright = max(r.fright - dt, 0)
		if inside && hunted(raid.who, b.kind) && far(r.at, raid.at) < 46 { // away from it, but the fence is in the way
			if r.fright <= 0 do r.hop = 1
			r.fright = 1.2
			off := (r.at - raid.at) / max(far(r.at, raid.at), 1) * 30
			r.to = {clamp(r.at.x + off.x, PEN.x, PEN.x + PEN.width), clamp(r.at.y + off.y, PEN.y, PEN.y + PEN.height)}
			r.rest = 0
		}
		if r.rest > 0 {
			r.rest -= dt
			goom.anim_play(&r.p, r.eats ? b.kind == 1 ? "peck" : "eat" : "idle")
			if r.rest <= 0 do r.to = r.eats || rand.float32() < .5 ? {clamp(r.at.x + rand.float32() * 90 - 45, PEN.x, PEN.x + PEN.width), PEN.y + rand.float32() * PEN.height} : r.at
			continue
		}
		goom.anim_play(&r.p, "walk")
		if step_to(&r.at, r.to, info.walks * (r.fright > 0 ? 2.2 : 1) * dt, &r.left) {
			r.eats = rand.float32() < .6
			r.rest = 1.5 + rand.float32() * 5
		}
	}
}

Dog :: struct {
	at:   rl.Vector2,
	left: bool,
	wait: f32, // to get its breath back
	p:    goom.Player,
}

dog_step :: proc(g: ^Game, dt: f32) {
	l := pen_level(&g.farm, .Dog)
	if l == 0 do return
	d := &g.dog
	d.p.time += dt
	d.wait = max(d.wait - dt, 0)
	r := &g.raid
	switch r.phase {
	case .Prowl:
		d.left = r.at.x < d.at.x
		goom.anim_play(&d.p, "bark")
		if int(r.t / 1.3) != int((r.t - dt) / 1.3) && g.at == .Pasture do say(g, .Bark, .95 + rand.float32() * .1, .6)
		return
	case .Hunt, .Drag:
		if d.wait > 0 {
			goom.anim_play(&d.p, "bark")
			return
		}
		goom.anim_play(&d.p, "run")
		step_to(&d.at, r.at, DOG_RUNS[l] * dt, &d.left)
		if far(d.at, r.at) < 9 {
			d.wait = 1.2
			if g.at == .Pasture do say(g, .Bark, 1, .8)
			raid_hit(g)
		}
		return
	case .None, .Flee:
	}
	goom.anim_play(&d.p, "run")
	if step_to(&d.at, KENNEL_AT + {14, 3}, 26 * dt, &d.left) {
		d.left = false
		goom.anim_play(&d.p, "idle")
	}
}

// ---------------------------------------------------------------- somebody is at the fence

raid_wait :: proc(f: ^Farm) -> f32 {return (RAID_LEAST + rand.float32() * (RAID_MOST - RAID_LEAST)) * FENCE[pen_level(f, .Fence)]}

raid_begin :: proc(g: ^Game, who: Prowler) {
	from_left := rand.float32() < .5
	g.raid = {phase = .Prowl, who = who, at = {from_left ? -16 : W + 16, BEHIND}, left = !from_left, prey = -1}
	say(g, .Howl, who == .Fox ? 1.5 : 1)
}

raid_step :: proc(g: ^Game, dt: f32) {
	f := &g.farm
	r := &g.raid
	if in_space(g) || g.hidden do return // they wait until somebody is back
	for &t in g.tufts do t.t = max(t.t - dt, 0)
	if g.at == .Pasture do g.missing = 0
	if r.phase == .None {
		some: [Prowler]bool
		for b in f.herd do for w in Prowler do some[w] ||= hunted(w, b.kind)
		if !some[.Fox] && !some[.Coyote] do return
		if f.raid_in <= 0 do f.raid_in = raid_wait(f)
		if g.about <= 0 do return
		rise, set := sun_hours(f.place)
		f.raid_in -= dt * (1 + (NIGHT_RAIDS - 1) * night(g.hour, rise, set))
		if f.raid_in > 0 do return
		if on_the_way(g) || g.open && g.board == .Choice { // one thing at a time
			f.raid_in = 1
			return
		}
		f.raid_in = raid_wait(f)
		raid_begin(g, !some[.Coyote] || some[.Fox] && rand.float32() < .5 ? .Fox : .Coyote)
		return
	}

	info := PROWLERS[r.who]
	r.t += dt
	r.p.time += dt
	r.hop = max(r.hop - dt * 2, 0)
	if r.stun > 0 {
		r.stun -= dt
		goom.anim_play(&r.p, "low")
		return
	}
	goom.anim_play(&r.p, r.phase == .Prowl ? "walk" : "run")
	switch r.phase {
	case .None:
	case .Prowl:
		// up and down along the fence, looking for a gap
		r.at.x += (r.left ? -1 : 1) * 24 * dt
		if r.at.x < 84 && r.left && r.t > 1 do r.left = false
		if r.at.x > 186 && !r.left && r.t > 1 do r.left = true
		if r.t < PROWL_SECS do return
		r.phase, r.t, r.hop = .Hunt, 0, 1
		r.at.y = PEN.y
	case .Hunt:
		if r.prey < 0 || !hunted(r.who, f.herd[r.prey].kind) { // the nearest
			r.prey = -1
			best := f32(1e9)
			for b, i in f.herd do if hunted(r.who, b.kind) && far(r.at, g.roam[i].at) < best do best, r.prey = far(r.at, g.roam[i].at), i
			if r.prey < 0 {
				r.phase, r.t = .Flee, 0
				return
			}
		}
		prey := g.roam[r.prey].at
		step_to(&r.at, prey, info.runs * dt, &r.left)
		if far(r.at, prey) > 5 do return
		r.mouth = f.herd[r.prey]
		f.herd[r.prey] = {}
		r.prey = -1
		r.phase, r.t = .Drag, 0
		tuft(g, prey, Beast(r.mouth.kind - 1))
		if g.at == .Pasture do cry(g, Beast(r.mouth.kind - 1), 1.25)
		g.dirty = true
	case .Drag:
		if !step_to(&r.at, {r.at.x < W / 2 ? -18 : W + 18, r.at.y}, info.drags * dt, &r.left) do return
		g.missing += g.at == .Pasture ? 0 : 1
		r.mouth = {}
		r.took += 1
		if g.at == .Pasture do say(g, .No, .7)
		r.phase, r.t = r.took < info.takes ? .Hunt : .None, 0 // it knows the way now
	case .Flee:
		if step_to(&r.at, {r.at.x < W / 2 ? -18 : W + 18, r.at.y}, info.runs * 1.6 * dt, &r.left) do r^ = {}
	}
}

// By the hand or the dog. What it has in its mouth it lets go of.
raid_hit :: proc(g: ^Game) {
	r := &g.raid
	if r.phase == .None || r.phase == .Flee do return
	r.hits += 1
	goom.burst(&g.fx, r.at - {0, 8}, 8, 70, r.who == .Fox ? rl.Color{218, 134, 62, 255} : rl.Color{129, 151, 150, 255}, {8, 5})
	if r.mouth.kind > 0 {
		for &b, i in g.farm.herd do if b.kind == 0 {
			b = r.mouth
			at := rl.Vector2{clamp(r.at.x, PEN.x, PEN.x + PEN.width), r.at.y}
			g.roam[i] = {at = at, to = {clamp(at.x + (at.x < W / 2 ? 50 : -50), PEN.x, PEN.x + PEN.width), PEN.y + PEN.height / 2}, fright = 2, hop = 1}
			break
		}
		r.mouth = {}
		g.dirty = true
	}
	if r.hits >= PROWLERS[r.who].nerve do r.phase, r.t = .Flee, 0
	else {
		if r.phase == .Drag do r.phase = .Hunt
		r.stun = .8
	}
}

tuft :: proc(g: ^Game, at: rl.Vector2, k: Beast) {
	slot := 0
	for t, i in g.tufts do if t.t < g.tufts[slot].t do slot = i
	g.tufts[slot] = {at, k, 60}
	goom.burst(&g.fx, at - {0, 6}, 10, 55, rl.Color{235, 237, 233, 255}, {6, 4})
}

raid_rect :: proc(g: ^Game) -> rl.Rectangle {return {g.raid.at.x - 15, g.raid.at.y - 18, 30, 22}}

cry :: proc(g: ^Game, k: Beast, pitch: f32 = 1) {
	by := .95 + rand.float32() * .12
	switch k {
	case .Hen:   say(g, .Cluck, pitch * by)
	case .Goat:  say(g, .Baa, pitch * by * 1.3)
	case .Sheep: say(g, .Baa, pitch * by)
	case .Cow:   say(g, .Moo, pitch * by)
	}
}

// ---------------------------------------------------------------- the hand in the pasture

beast_rect :: proc(g: ^Game, i: int) -> rl.Rectangle {
	s := BEASTS[Beast(g.farm.herd[i].kind - 1)].size
	p := g.roam[i].at
	return {p.x - s.x / 2, p.y - s.y, s.x, s.y + 2}
}

// The one in front under this point, or -1. `gives` asks only for those with something to give, whose rectangle includes that.
beast_under :: proc(g: ^Game, m: rl.Vector2, giving: bool) -> int {
	best := -1
	for b, i in g.farm.herd {
		if b.kind == 0 || giving && b.made < 1 do continue
		r := beast_rect(g, i)
		if giving do r.y, r.height = r.y - 12, r.height + 12
		if goom.point_in(m, r) && (best < 0 || g.roam[i].at.y > g.roam[best].at.y) do best = i
	}
	return best
}

pasture_press :: proc(g: ^Game, in_: goom.Input) {
	f := &g.farm
	m := in_.mouse
	if g.raid.phase != .None && g.raid.phase != .Flee && goom.point_in(m, raid_rect(g)) {
		say(g, .Dig, 1.2)
		raid_hit(g)
		return
	}
	for i in 0 ..< PEN_CARDS do if goom.point_in(m, pen_card(i)) {
		if i < len(Beast) do buy_beast(g, Beast(i))
		else do buy_pen(g, Pen_Up(i - len(Beast)))
		return
	}
	if beast_under(g, m, true) >= 0 {
		g.hold = .Collect
		pasture_carry(g, in_)
		return
	}
	if i := beast_under(g, m, false); i >= 0 {
		g.roam[i].hop = 1
		cry(g, Beast(f.herd[i].kind - 1))
		return
	}
	if pen_level(f, .Dog) > 0 && goom.point_in(m, {g.dog.at.x - 9, g.dog.at.y - 15, 18, 17}) {
		say(g, .Bark)
		return
	}
	if goom.point_in(m, BARN) {
		through(g)
		return
	}
	if solid(g, m) do g.hold = .Window
}

pasture_carry :: proc(g: ^Game, in_: goom.Input) {
	if g.hold != .Collect do return
	i := beast_under(g, in_.mouse, true)
	if i < 0 do return
	f := &g.farm
	b := &f.herd[i]
	k := Beast(b.kind - 1)
	n := int(b.made)
	b.made -= f32(n)
	pay := beast_pays(f, k) * n
	f.coins += pay
	at := g.roam[i].at - {0, BEASTS[k].size.y + 4}
	for j in 0 ..< n do for &y in g.flyers do if y.pay == 0 {
		y = {-2 - int(k), at + {f32(j) * 6 - 3, 0}, -f32(j) * .15, pay / n}
		g.due += pay / n
		break
	}
	goom.floater(&g.fx, at - {0, 6}, rl.Color{232, 193, 112, 255}, 10, "+%d", pay)
	say(g, .Pick, .95 + rand.float32() * .15)
	g.roam[i].hop = max(g.roam[i].hop, .6)
	g.dirty = true
}

buy_beast :: proc(g: ^Game, k: Beast) {
	f := &g.farm
	cost, more := beast_price(f, k)
	if !more || !pay(g, cost) do return
	for &b, i in f.herd do if b.kind == 0 {
		b = {kind = int(k) + 1}
		at := k == .Hen ? COOP_AT : rl.Vector2{42, PEN.y}
		to := somewhere()
		g.roam[i] = {at = at, to = to, hop = 1}
		goom.burst(&g.fx, at - {0, 8}, 12, 60, LEAFY, {9, 5})
		break
	}
	say(g, .Buy)
	cry(g, k)
}

buy_pen :: proc(g: ^Game, u: Pen_Up) {
	f := &g.farm
	cost, more := pen_price(f, u)
	if !more || !pay(g, cost) do return
	f.pen[int(u)] += 1
	say(g, .Buy)
	switch u {
	case .Clover: for _ in 0 ..< 8 do goom.burst(&g.fx, somewhere(), 4, 45, LEAFY, {9, 4})
	case .Fence:
		f.raid_in = max(f.raid_in, raid_wait(f)) // it is worth something at once
		for x in 0 ..< 8 do goom.burst(&g.fx, {20 + f32(x) * 28, 94}, 4, 45, rl.Color{215, 181, 148, 255}, {12, 4})
	case .Dog:
		if f.pen[int(u)] == 1 do g.dog = {at = KENNEL_AT}
		goom.burst(&g.fx, g.dog.at - {0, 8}, 10, 60, rl.Color{235, 237, 233, 255}, {8, 5})
		say(g, .Bark)
	}
}

herd_waits :: proc(f: ^Farm) -> bool { // somebody has stopped making things
	for b in f.herd do if b.kind > 0 && b.made >= HOLDS do return true
	return false
}
