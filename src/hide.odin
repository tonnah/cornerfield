// Out of sight, and still going: a key that works whatever program is in front hides the farm and brings it back.
// While it is hidden nobody can see to anything, so nothing comes for the animals and nobody asks or breaks in (g.hidden).
package cornerfield

import "base:runtime"
import "core:fmt"
import "core:os"
import "core:sync"
import win "core:sys/windows"
import "core:time"
import goom "../../goomengine/goom"
import rl "vendor:raylib"

HIDE_KEYS :: "FKHJ" // with Ctrl and Alt: the first of them that no other program has
HIDDEN_WAIT :: 100 // milliseconds between two looks at the clock while hidden
STEP_MOST :: f32(.05) // seconds the rules take at once
SLEPT :: 60 // seconds: the computer was asleep, so it counts as time the game was shut
NOWHERE :: rl.Vector2{-50, -50}

@(private = "file")
keys: struct {
	pressed: u32, // times, since last asked
	called:  u32, // the game was started once more
	key:     u32, // which it is; 0: all of them were taken
	event:   win.HANDLE,
	ticked:  time.Tick, // when the hidden game last looked at the clock
}

// For the whole computer there is one farm: starting it again only shows the one that runs. True if there is one.
hide_begin :: proc() -> (other: bool) {
	when goom.LIVE do return false
	for a in os.args do if a == "--hidden" do return false
	keys.event = win.CreateEventW(nil, false, false, win.L("Local\\Cornerfield"))
	if keys.event != nil && win.GetLastError() == win.ERROR_ALREADY_EXISTS {
		win.SetEvent(keys.event)
		return true
	}
	win.CloseHandle(win.CreateThread(nil, 0, listen, nil, 0, nil))
	return false
}

// A thread of its own: the window's would throw away a message that belongs to no window.
@(private = "file")
listen :: proc "system" (_: rawptr) -> win.DWORD {
	context = runtime.default_context()
	ALT, CTRL, NOREPEAT :: 1, 2, 0x4000
	for k in HIDE_KEYS do if win.RegisterHotKey(nil, 1, CTRL | ALT | NOREPEAT, u32(k)) {
		sync.atomic_store(&keys.key, u32(k))
		break
	}
	events := [1]win.HANDLE{keys.event}
	for {
		QS_ALLINPUT :: 0x04FF
		if win.MsgWaitForMultipleObjects(1, raw_data(&events), false, win.INFINITE, QS_ALLINPUT) == win.WAIT_OBJECT_0 {
			sync.atomic_add(&keys.called, 1)
			continue
		}
		msg: win.MSG
		for win.PeekMessageW(&msg, nil, 0, 0, 1) do if msg.message == win.WM_HOTKEY do sync.atomic_add(&keys.pressed, 1)
	}
}

// What to press, or "" .
hide_key :: proc() -> string {
	k := sync.atomic_load(&keys.key)
	if goom.quiet() do k = 'F' // for looking at it
	return k == 0 ? "" : fmt.tprintf("Ctrl+Alt+%c", rune(k))
}

// Each frame, with the window there is.
hide_step :: proc(g: ^Game) {
	want := g.hidden
	if g.hide do want = true
	g.hide = false
	if sync.atomic_exchange(&keys.pressed, 0) % 2 == 1 do want = !want
	if sync.atomic_exchange(&keys.called, 0) > 0 do want = false
	if want == g.hidden do return
	hwnd := win.HWND(rl.GetWindowHandle())
	if want {
		go_hidden(g)
		keys.ticked = time.tick_now()
		win.ShowWindow(hwnd, win.SW_HIDE)
		rl.SetTargetFPS(0) // raylib spends part of its waiting awake: hidden_frame sleeps instead
	} else {
		come_back(g)
		win.ShowWindow(hwnd, win.SW_SHOWNOACTIVATE) // whoever is typing somewhere goes on typing there
		rl.SetTargetFPS(max(rl.GetMonitorRefreshRate(rl.GetCurrentMonitor()), 50) + 5) // as the engine does
	}
	g.dirty = true
}

// The engine takes a slow frame for a short one; here every second has to count.
hidden_frame :: proc(g: ^Game) {
	win.Sleep(HIDDEN_WAIT)
	now := time.tick_now()
	secs := time.duration_seconds(time.tick_diff(keys.ticked, now))
	keys.ticked = now
	hidden_time(g, secs)
}

// ---------------------------------------------------------------- the rules of it

go_hidden :: proc(g: ^Game) {
	g.hidden = true
	g.had = {g.farm.coins, g.farm.space.crubels}
	if g.board != .Choice do g.open = false
	g.placing, g.hold = false, .None
	g.sp.plan, g.sp.carry, g.sp.lifted = 0, 0, 0
}

hidden_time :: proc(g: ^Game, secs: f64) {
	if secs > SLEPT {
		farm_away(&g.farm, i64(secs))
		return
	}
	for left := f32(secs); left > 0; left -= STEP_MOST do update(g, min(left, STEP_MOST), {mouse = NOWHERE})
}

// With what came in meanwhile.
come_back :: proc(g: ^Game) {
	g.hidden = false
	g.fx, g.flyers, g.pours, g.due = {}, {}, {}, 0
	at := rl.Vector2{W / 2, 104}
	if in_space(g) {
		if n := g.farm.space.crubels - g.had[1]; n > 0 do crubels_fly(g, at, n)
	} else if n := g.farm.coins - g.had[0]; n > 0 do coins_fly(g, at, n)
}
