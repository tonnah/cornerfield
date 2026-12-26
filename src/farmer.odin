// The farmer: hired at the stall, walks from bed to bed and does what needs doing. No raylib calls here either.
package cornerfield

import "core:math"
import goom "../../goomengine/goom"
import rl "vendor:raylib"

// By the Farmer's level. 1 waters, 2 picks too, 3 plants too, 4 is twice as quick.
FARMER_SAYS := [5]string{"Waters the beds", "Picks too, for a fifth", "Plants the seed in hand", "Twice as quick", "Twice as quick"} // what the next one brings
FARMER_WALKS := [5]f32{0, 26, 26, 26, 52} // pixels a second
FARMER_TAKES := [5]f32{0, 1.3, 1.3, 1.3, .65} // seconds for one chore
FARMER_CUT :: 5 // keeps one coin in so many of what they pick, rounded down
FARMER_SHIFT :: 20 * 60 // seconds they go on working while the game is shut: a whole night of it would buy everything there is
FARMER_WAITS :: 2.5 // seconds in the field with nothing to do before going to sit down
FARMER_HOME :: rl.Vector2{47, 112} // under the tree
FARMER_COMES :: rl.Vector2{184, 142} // from the stall, when hired

Chore :: enum {
	None,
	Water,
	Pick,
	Plant,
}

Hand :: struct {
	at:     rl.Vector2, // where the boots are
	left:   bool,
	chore:  Chore, // on the way to it, or at it
	bed:    int,
	busy:   f32, // seconds left of it once there
	waits:  f32,
	moving: bool,
	// what was finished in the last step, for the ones who show it
	did:    Chore,
	crop:   int,
	n:      int,
	pay:    int, // what the farm got
	cut:    int, // what the farmer kept
	helped: int, // the bed a neighbour watered, counted from 1
}

hand_new :: proc() -> Hand {return {at = FARMER_HOME}}

// What this bed wants that this farmer can do.
chore_for :: proc(f: ^Farm, i: int) -> Chore {
	p := f.plots[i]
	l := level(f, .Farmer)
	switch {
	case !p.open || l == 0: return .None
	case p.crop < 0:        return l >= 3 ? .Plant : .None
	case ripe(p):           return l >= 2 ? .Pick : .None
	case p.wet < .08:       return .Water
	}
	return .None
}

// Works from whichever side of the bed is nearer.
beside :: proc(h: ^Hand, i: int) -> rl.Vector2 {
	r := plot_rect(i)
	return {h.at.x < r.x + r.width / 2 ? r.x + 1 : r.x + r.width - 1, r.y + 15}
}

hand_step :: proc(f: ^Farm, h: ^Hand, dt: f32) {
	h.did, h.moving = .None, false
	l := level(f, .Farmer)
	if l == 0 do return
	left := dt
	for _ in 0 ..< 8 { // a long step can hold the end of one chore and the way to the next
		if left <= 0 do return
		if h.chore != .None && (f.resting || chore_for(f, h.bed) != h.chore) do h.chore, h.busy = .None, 0 // somebody else was quicker
		if h.busy > 0 {
			d := min(h.busy, left)
			h.busy -= d
			left -= d
			if h.busy <= 0 {
				hand_do(f, h)
				h.chore = .None
				h.waits = FARMER_WAITS
			}
			continue
		}
		if h.chore == .None && !f.resting {
			best := f32(1e9)
			for i in 0 ..< PLOTS do if c := chore_for(f, i); c != .None {
				if d := rl_dist(h.at, beside(h, i)); d < best do best, h.bed, h.chore = d, i, c
			}
		}
		if h.chore == .None && h.waits > 0 && !f.resting {
			h.waits = max(h.waits - left, 0)
			return
		}
		goal := h.chore == .None ? FARMER_HOME : beside(h, h.bed)
		d := rl_dist(h.at, goal)
		can := FARMER_WALKS[l] * left
		if d > .01 {
			h.moving = true
			if abs(goal.x - h.at.x) > .5 do h.left = goal.x < h.at.x
		}
		if d > can {
			h.at += (goal - h.at) / d * can
			return
		}
		h.at = goal
		left -= d / FARMER_WALKS[l]
		if h.chore == .None {
			h.left = false
			return
		}
		h.busy = FARMER_TAKES[l]
		h.left = plot_middle(h.bed).x < h.at.x
	}
}

@(private = "file")
rl_dist :: proc(a, b: rl.Vector2) -> f32 {
	d := a - b
	return math.sqrt(d.x * d.x + d.y * d.y)
}

@(private = "file")
hand_do :: proc(f: ^Farm, h: ^Hand) {
	p := &f.plots[h.bed]
	switch h.chore {
	case .None:
	case .Water: soak(f, h.bed)
	case .Pick:
		h.crop = p.crop
		h.n, h.pay, h.cut = gather(f, h.bed, FARMER_CUT)
	case .Plant:
		h.crop = f.coins >= CROPS[f.seed].seed ? f.seed : 0 // radishes cost nothing
		f.coins -= CROPS[h.crop].seed
		p.crop, p.grow = h.crop, 0
	}
	h.did = h.chore
}

farmer_rect :: proc(h: ^Hand) -> rl.Rectangle {return {h.at.x - 7, h.at.y - 19, 14, 20}}

// Under the tree with nothing to do.
farmer_sits :: proc(h: ^Hand) -> bool {return h.chore == .None && h.at == FARMER_HOME}

// What the farmer has just done, for eyes and ears.
farmer_show :: proc(g: ^Game, dt: f32) {
	f, h := &g.farm, &g.hand
	g.wage = max(g.wage - dt * 1.1, 0)
	if level(f, .Farmer) == 0 do return
	if g.at != .Farm do return // nobody sees it
	near := g.near > 0
	at := plot_middle(h.bed)
	switch h.did {
	case .None:
	case .Water: if near do say(g, .Water, 1.1, .45)
	case .Plant:
		g.pop[h.bed] = 1
		goom.burst(&g.fx, at, 5, 35, EARTH, {5, 2})
		if near do say(g, .Plant, 1.05, .5)
	case .Pick:
		picked(g, h.bed, h.crop, h.n, h.pay)
		if h.cut > 0 do g.wage = 1
		if near do say(g, .Pick, 1.05, .5)
	}
	if h.moving do for p, i in f.plots do if p.crop >= 0 && goom.point_in(h.at - {0, 4}, plot_rect(i)) do g.rustle[i] = max(g.rustle[i], .6)
	g.hand_p.time += dt
	clip := "idle"
	switch {
	case h.busy > 0:     clip = h.chore == .Water ? "water" : "bend"
	case h.moving:       clip = "walk"
	case farmer_sits(h): clip = f.resting ? "sleep" : "sit"
	}
	goom.anim_play(&g.hand_p, clip)
}
