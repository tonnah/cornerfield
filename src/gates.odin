// How far a place must have come before the next one can be reached: the farm for the rocket, the planet for the lift.
// Both are built in parts, and every part wants more of the place below it finished than the one before.
package cornerfield

import "core:math"

ROCKET_PARTS := [10]int{60_000, 100_000, 140_000, 190_000, 240_000, 290_000, 330_000, 370_000, 385_000, 395_000} // coins; from the fins up; the last one is what it burns
ROCKET_COST :: 2_500_000
ROCKET_NEEDS := [10]f32{.6, .66, .72, .77, .81, .85, .88, .91, .93, .95} // of the farm

CABLE_PARTS := [5]int{10_000, 18_000, 30_000, 42_000, 55_000} // crubels; from the ground up
CABLE_COST :: 155_000
CABLE_NEEDS := [5]f32{.7, .78, .84, .88, .92} // of the planet
PLANET_FULL :: 20 // buildings: there is no need for one of everything everywhere

// 0..1: what has been bought of all that the farm, the town and the pasture have. Animals come and go, so they do not count.
farm_done :: proc(f: ^Farm) -> f32 {
	have, all := 0, 0
	for on in f.seeds[1:] do have, all = have + int(on), all + 1
	for u in Upgrade do have, all = have + level(f, u), all + len(UPGRADES[u].prices)
	first := farm_new()
	for p, i in f.plots do if !first.plots[i].open do have, all = have + int(p.open), all + 1
	have, all = have + int(f.car), all + 1
	for q in f.firms {
		have, all = have + int(q.owned), all + 1
		for l in q.up do have, all = have + l, all + STEPS
	}
	for u in Pen_Up do have, all = have + pen_level(f, u), all + len(PEN_UPS[u].prices)
	return f32(have) / f32(all)
}

// Whether some of what is missing is to be had in town, or is the car that goes there.
town_wants :: proc(f: ^Farm) -> bool {
	if !f.car do return true
	for q in f.firms {
		if !q.owned do return true
		for l in q.up do if l < STEPS do return true
	}
	return false
}

planet_done :: proc(s: ^Space) -> f32 {
	first: Space
	space_begin(&first)
	have, all, stand := world_done(s), len(World_Up) * STEPS_WORLD, building_count(s, .Mister)
	for on in s.seeds[1:] do have, all = have + int(on), all + 1
	for t, i in s.tiles {
		if !first.tiles[i].open do have, all = have + int(t.open), all + 1
		stand += int(t.what > 0)
	}
	return f32(have + min(stand, PLANET_FULL)) / f32(all + PLANET_FULL)
}

// A hair less than it says, for what does not divide evenly.
enough :: proc(done, needs: f32) -> bool {return math.round(done * 100) >= math.round(needs * 100)}
rocket_ready :: proc(f: ^Farm) -> bool {return f.parts < len(ROCKET_PARTS) && enough(farm_done(f), ROCKET_NEEDS[f.parts])}
cable_ready :: proc(s: ^Space) -> bool {return s.city.cable < len(CABLE_PARTS) && enough(planet_done(s), CABLE_NEEDS[s.city.cable])}
