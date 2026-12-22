// Cornerfield: a tiny farm in the corner of the desktop.
//   build.bat                        makes cornerfield.exe
//   cornerfield.exe --mute           without sound
//   cornerfield.exe --hidden         runs as always, without showing its window
//   cornerfield.exe --shots          hidden: plays a script, writes shots/*.png, never touches the save
package cornerfield

import "core:encoding/json"
import "core:fmt"
import "core:os"
import "core:time"
import win "core:sys/windows"
import goom "../../goomengine/goom"
import rl "vendor:raylib"

SAVE :: "cornerfield.sav"

foreign import kernel32 "system:Kernel32.lib"
@(default_calling_convention = "system")
foreign kernel32 {
	GetLocalTime :: proc(t: ^win.SYSTEMTIME) ---
}

main :: proc() {
	shots := goom.arg_flag("--shots")
	goom.open({
		title = "Cornerfield", width = W, height = H, window_scale = 2, desktop = true, fps = 144,
		hidden = shots || goom.arg_flag("--hidden"), scripted = shots, mute = shots || goom.arg_flag("--mute"),
	})
	defer goom.close()
	goom.theme.ink = INK
	dir := goom.exe_dir()
	if !art_load(fmt.tprintf("%s/assets", dir)) {
		fmt.eprintln("The assets folder has to be next to cornerfield.exe.")
		os.exit(1)
	}
	icon := rl.LoadImageFromTexture(art.produce.tex)
	rl.ImageCrop(&icon, {14 * 3, 0, 14, 14}) // the corn
	rl.ImageResizeNN(&icon, 56, 56)
	rl.SetWindowIcon(icon)
	rl.UnloadImage(icon)
	goom.audio_init(.45)
	names: [len(Snd)]string
	for s in Snd do names[int(s)] = goom.lower_name(s)
	sounds := fmt.tprintf("%s/sounds", dir)
	goom.sounds_foley_later(sounds, names[:])
	goom.bed_foley(fmt.tprintf("%s/rain.snd", sounds))

	g := new(Game)
	game_init(g, shots ? farm_new() : load())
	if !shots do settle(g)
	since: f32
	loud := true

	for frame := 0; goom.begin_frame(); frame += 1 {
		in_ := goom.input()
		if shots {
			if script(g, frame) do break
			in_ = goom.input()
		} else {
			now: win.SYSTEMTIME
			GetLocalTime(&now)
			g.hour = f32(now.hour) + f32(now.minute) / 60
		}
		if goom.desktop_grabbed() do in_ = {mouse = in_.mouse, down = true}
		update(g, goom.dt(), in_)
		if g.quit do goom.quit()

		if !shots {
			goom.desktop_catch(solid(g, in_.mouse) || g.placing)
			if g.hold == .Window && in_.down do goom.desktop_grab()
			if c := int(goom.desktop_corner()); c != g.farm.corner && !goom.desktop_grabbed() && !g.placed {
				g.farm.corner = c
				g.dirty = true
			}
			if g.placed do settle(g)
			since += goom.dt()
			if g.dirty && since > 2 || since > 20 || g.quit {
				since = 0
				g.dirty = false
				save(&g.farm)
			}
		}
		if loud == g.farm.quiet {
			loud = !g.farm.quiet
			goom.sfx_volume(loud ? .45 : 0)
		}
		goom.bed_volume(loud && g.near > 0 && g.rain > 3 && g.rain < RAIN_SECS - 3 ? .35 : 0, 0, 1.5)
		goom.audio_frame(&g.sounds, goom.dt())

		goom.begin_draw()
		draw(g)
		goom.end_draw()
	}
	if !shots do save(&g.farm)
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
	data, ok := goom.save_read(SAVE, context.temp_allocator)
	if !ok do return farm_new()
	f := farm_new()
	if json.unmarshal(data, &f, allocator = context.temp_allocator) != nil {
		goom.save_write(SAVE + ".broken", data) // kept, in case it can be mended by hand
		return farm_new()
	}
	farm_mend(&f)
	if f.seen > 0 do farm_away(&f, unix_now() - f.seen)
	return f
}

save :: proc(f: ^Farm) {
	f.seen = unix_now()
	if data, err := json.marshal(f^, {pretty = true}, context.temp_allocator); err == nil do goom.save_write(SAVE, data)
}

// The capture script: a farm at several times of its life.
script :: proc(g: ^Game, frame: int) -> bool {
	in_: goom.Input
	in_.mouse = {-100, -100}
	middle :: proc(r: rl.Rectangle) -> rl.Vector2 {return {r.x + r.width / 2, r.y + r.height / 2}}
	switch frame {
	case 5: goom.shot("0_start")
	case 10 ..= 12: in_ = {mouse = plot_middle(frame - 9), click = frame == 10, down = true}
	case 20: in_ = goom.click_at(plot_rect(2))
	case 21 ..< 36: in_.mouse = plot_middle(2); if frame == 34 do goom.shot("1_water")
	case 40:
		// years later
		f := &g.farm
		f.coins, f.up, f.seed = 3480, {2, 1, 2, 1, 1, 3, 0}, 4
		f.spots[1], f.spots[2], f.spots[5] = true, true, true
		for &s, i in f.seeds do s = i < 6
		for &p, i in f.plots do if i < 13 do p = {true, i == 12 ? -1 : (i * 5 + 1) % 8, i % 3 == 0 ? .6 : i % 4 == 1 ? .3 : 1, i % 5 == 0 ? 0 : .8}
		f.picked = {212, 80, 41, 33, 9, 2, 0, 0}
		f.spray = 1.5
		g.hour = 13
	case 60: goom.shot("2_grown")
	case 61 ..= 64: in_ = {mouse = plot_middle(frame - 60 + 1), click = frame == 61, down = true}
	case 70: goom.shot("3_pick")
	case 100: in_ = goom.click_at(STALL)
	case 101 ..< 130: in_.mouse = middle(card_rect(.Mulch)); if frame == 125 do goom.shot("4_shop")
	case 130 ..< 135: if frame == 133 do goom.shot("5_shop_plain")
	case 135: in_ = goom.click_at(card_rect(.Sprinkler))
	case 136 ..< 150: in_.mouse = middle(spot_rect(6)); if frame == 148 do goom.shot("6_placing")
	case 150: in_ = goom.click_at(spot_rect(6))
	case 151 ..< 190: in_.mouse = middle(pouch_rect(4)); if frame == 175 do goom.shot("7_seed")
	case 190 ..< 200: in_.mouse = plot_middle(13); if frame == 195 do goom.shot("8_land")
	case 200: g.hour = 19
	case 205: goom.shot("9_dusk")
	case 206: g.hour = 23
	case 260: goom.shot("a_night")
	case 261:
		g.hour = 10
		g.rain = RAIN_SECS * .55
		g.farm.up = {4, 4, 4, 3, 4, 3, 0}
	case 290: goom.shot("b_rain")
	case 291:
		g.rain = 0
		g.farm.up = {2, 1, 0, 0, 1, 0, 3}
		g.farm.spots = {}
		g.farm.coins = 3000
		for &p, i in g.farm.plots do p = {true, i % 5 < 4 ? 2 + i % 3 : -1, i % 2 == 0 ? .5 : 1, i % 4 == 0 ? 0 : .9}
		g.hand.at = FARMER_COMES
	case 292 ..< 1100: // the farmer, whenever something new is going on
		@(static) seen: [Chore]bool
		h := g.hand
		if h.busy > 0 && h.busy < .7 && !seen[h.chore] {
			seen[h.chore] = true
			goom.shot(fmt.tprintf("c_%v", h.chore))
		}
		@(static) walked, paid: bool
		if !walked && h.moving && h.busy <= 0 && frame > 400 {
			walked = true
			goom.shot("c_walk")
		}
		if !paid && g.wage > 0 && g.wage < .6 {
			paid = true
			goom.shot("c_wage")
		}
	case 1100: g.farm.up[int(Upgrade.Farmer)] = 1; g.farm.resting = true; g.hand = hand_new()
	case 1101 ..< 1160: if frame > 1140 do in_.mouse = FARMER_HOME - {0, 8}; if frame == 1135 do goom.shot("d_sleep"); if frame == 1155 do goom.shot("d_wake")
	case 1160: in_ = goom.click_at(farmer_rect(&g.hand))
	case 1161 ..< 1200: if frame == 1163 do goom.shot("d_up")
	case 1200: in_ = goom.click_at(STALL)
	case 1201 ..< 1230: in_.mouse = middle(card_rect(.Farmer)); if frame == 1225 do goom.shot("e_hire")
	case 1230 ..< 1240: if frame == 1237 do goom.shot("e_panel")
	case 1240: return true
	}
	goom.set_script_input(in_)
	return false
}
