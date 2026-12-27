package cornerfield

import "core:log"
import "core:testing"
import goom "../../goomengine/goom"
import rl "vendor:raylib"

@(private = "file")
casino :: proc(table := 0) -> ^Game {
	g := new(Game)
	game_init(g, farm_new())
	g.dry_for = 1e9
	s := &g.farm.space
	space_begin(s)
	s.casino.open, s.casino.tables = true, true
	s.crubels = 100000
	g.at, g.cs.table = .Casino, table
	return g
}
@(private = "file")
click :: proc(g: ^Game, m: rl.Vector2) {
	update(g, .01, goom.Input{mouse = m, down = true, click = true})
	update(g, .01, goom.Input{mouse = m})
}
@(private = "file")
stay :: proc(g: ^Game, secs: f32) {
	for _ in 0 ..< int(secs * 20) do update(g, .05, goom.Input{mouse = {120, 172}})
}
@(private = "file")
middle :: proc(r: rl.Rectangle) -> rl.Vector2 {return {r.x + r.width / 2, r.y + r.height / 2}}

// "As Kd" and so on.
@(private = "file")
hand :: proc(s: string) -> (h: [7]int, n: int) {
	RANKS, SUITS :: "23456789TJQKA", "hdsc"
	for i := 0; i + 1 < len(s); i += 3 {
		for r, k in RANKS do if u8(r) == s[i] do h[n] = k
		for r, k in SUITS do if u8(r) == s[i + 1] do h[n] += k * 13
		n += 1
	}
	return
}

@(test)
test_which_hand_is_better :: proc(t: ^testing.T) {
	UP := [?]struct {cards: string, kind: int} { // each beats the one before
		{"2h 4d 6s 8c Td Qh Kc", 0},
		{"2h 4d 6s 8c Td Qh Ac", 0},
		{"2h 2d 6s 8c Td Qh Kc", 1},
		{"2h 2d 6s 8c Td Qh Ac", 1},
		{"Ah Ad 6s 8c Td Qh Kc", 1},
		{"2h 2d 3s 3c Td Qh Kc", 2},
		{"2h 2d Ks Kc Td Qh Qc", 2}, // three pairs: the best two
		{"2h 2d 2s 8c Td Qh Kc", 3},
		{"Ah 2d 3s 4c 5d Qh Kc", 4}, // the ace as a one
		{"2h 3d 4s 5c 6d Qh Kc", 4},
		{"Th Jd Qs Kc Ad 2h 3c", 4},
		{"2h 4h 6h 8h Th Qd Kc", 5},
		{"2h 4h 6h 8h Th Qh Kc", 5},
		{"2h 2d 2s 3c 3d Qh Kc", 6},
		{"9h 9d 9s Kc Kd Kh 2c", 6}, // two threes
		{"2h 2d Ks Kc Kd Qh Qc", 6},
		{"2h 2d 2s 2c 3d Qh Kc", 7},
		{"Ah 2h 3h 4h 5h Kd Kc", 8},
		{"9h Th Jh Qh Kh Ad Ac", 8},
	}
	was := -1
	for u in UP {
		h, n := hand(u.cards)
		v := hand_worth(h[:n])
		testing.expectf(t, v >> 20 == u.kind, "%s is a %s", u.cards, HAND_NAMES[v >> 20])
		testing.expectf(t, v > was, "%s should beat the one before", u.cards)
		was = v
	}
	a, _ := hand("Ah Kd 6s 8c Td Qh 2c")
	b, _ := hand("As Kc 6s 8c Td Qh 3c")
	testing.expect_value(t, hand_worth(a[:]), hand_worth(b[:])) // the sixth card says nothing
}

@(test)
test_dug_out_and_sat_down :: proc(t: ^testing.T) {
	g := casino()
	defer free(g)
	s := &g.farm.space
	s.casino, s.crubels, g.at = {}, DIG_COST + TABLES[.Blackjack].cost, .Space
	click(g, middle(DOME))
	testing.expect(t, s.casino.open && s.casino.tables == {true, false, false})
	click(g, middle(DOME))
	stay(g, 1)
	testing.expect_value(t, g.at, At.Casino)
	click(g, middle(table_place(.Blackjack)))
	testing.expect(t, s.casino.tables[1] && s.crubels == 0 && g.cs.table == 0)
	click(g, middle(table_place(.Poker))) // no money left
	testing.expect(t, !s.casino.tables[2])
	for k in Table {
		s.casino.tables[int(k)] = true
		click(g, middle(table_place(k)))
		stay(g, .2)
		testing.expect_value(t, g.cs.table, int(k) + 1)
		testing.expect_value(t, goom.ui_wrong(&g.menu, {W, H}), "")
		click(g, middle(LEAVE_RECT))
		testing.expect_value(t, g.cs.table, 0)
	}
	click(g, middle(CASINO_DOOR))
	stay(g, 1)
	testing.expect_value(t, g.at, At.Space)
}

@(test)
test_the_wheel_is_fair :: proc(t: ^testing.T) {
	seen: [37]bool
	for n in WHEEL do seen[n] = true
	for on in seen do testing.expect(t, on)
	for i in 0 ..< BETS { // each bet brings back 36 for every 37 put on it
		back := 0
		for n in 0 ..= 36 do if bet_wins(i, n) do back += bet_times(i)
		testing.expectf(t, back == 36, "bet %d brings back %d", i, back)
	}
	for i in 1 ..= 36 do for k in 40 ..= 42 do testing.expect(t, bet_wins(k, i) == (bet_rect(k).y == bet_rect(i).y)) // a row's bet stands at its end
}

@(test)
test_a_spin :: proc(t: ^testing.T) {
	g := casino(1)
	defer free(g)
	s := &g.farm.space
	c := &s.casino
	click(g, middle(SPIN_RECT)) // nothing on it
	testing.expect(t, g.cs.spin == 0)
	g.cs.chip = 3
	for _ in 0 ..< 3 do click(g, middle(bet_rect(45)))
	testing.expect_value(t, g.cs.bets[45], casino_limit(s)) // and no more than that
	click(g, middle(bet_rect(46)))
	testing.expect_value(t, s.crubels, 100000)
	click(g, middle(SPIN_RECT))
	testing.expect_value(t, s.crubels, 100000 - 2 * casino_limit(s))
	click(g, middle(LEAVE_RECT)) // not before it lies
	testing.expect_value(t, g.cs.table, 1)
	owed := c.due
	text, ok := goom.save_text(&g.farm) // the game is shut while it rolls
	back := farm_new()
	testing.expect(t, ok && goom.save_from(text, &back))
	farm_mend(&back)
	testing.expect_value(t, back.space.crubels, s.crubels + owed)
	stay(g, SPIN_SECS + .2)
	testing.expect(t, g.cs.spin == 0 && c.last[0] > 0)
	testing.expect_value(t, s.crubels, c.last[0] == 1 ? 100000 - 2 * casino_limit(s) : 100000)
	testing.expect_value(t, c.won, s.crubels - 100000)
}

@(test)
test_points_and_naturals :: proc(t: ^testing.T) {
	val :: proc(s: string) -> int {
		h, n := hand(s)
		v, _ := points(h[:n])
		return v
	}
	testing.expect_value(t, val("Ah Kd"), 21)
	testing.expect_value(t, val("Ah Ad 9c"), 21)
	testing.expect_value(t, val("Ah 5d Kc"), 16)
	testing.expect_value(t, val("Th 5d Kc"), 25)
	b := Black{bet = 100, you = {12, 11, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0}, you_n = 2, bank = {12, 3, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0}, bank_n = 2, phase = .Dealer}
	black_step(&b)
	testing.expect(t, b.said == .Natural && black_pays(&b) == 250)
}

// A hand of each game, played with the mouse until it is over, many times: money only moves as it should.
@(test)
test_hands_by_hand :: proc(t: ^testing.T) {
	g := casino(2)
	defer free(g)
	s := &g.farm.space
	c := &s.casino
	for round in 0 ..< 60 {
		had := s.crubels
		g.cs.chip = round % 4
		click(g, middle(DEAL_CARDS))
		for _ in 0 ..< 40 {
			if c.black.phase == .Done do break
			if c.black.phase == .Play do click(g, middle(you_have(&c.black) == 10 && c.black.you_n == 2 ? DOUBLE_RECT : you_have(&c.black) < 16 ? HIT_RECT : STAND_RECT))
			stay(g, .5)
		}
		testing.expect_value(t, c.black.phase, Black_Phase.Done)
		testing.expect_value(t, s.crubels, had - c.black.bet + black_pays(&c.black))
	}
	g.cs.table = 3
	for round in 0 ..< 60 {
		had := s.crubels
		click(g, middle(DEAL_POKER))
		for _ in 0 ..< 200 {
			if c.poker.phase == .Done do break
			if c.poker.turn == 0 do click(g, middle(round % 9 == 8 ? FOLD_RECT : round % 3 == 2 ? RAISE_RECT : CALL_RECT))
			stay(g, .3)
			if c.poker.turn == 0 && c.poker.phase == .Bet && !poker_can_raise(&c.poker) do click(g, middle(CALL_RECT))
		}
		testing.expect_value(t, c.poker.phase, Poker_Phase.Done)
		testing.expect(t, had - s.crubels <= MOST_UNITS * c.poker.unit)
		if !c.poker.won[0] do testing.expect(t, s.crubels < had)
	}
	testing.expect_value(t, c.won, s.crubels - 100000)
	click(g, middle(DEAL_POKER)) // a hand in the middle is still there after a save
	text, ok := goom.save_text(&g.farm)
	back := farm_new()
	testing.expect(t, ok && goom.save_from(text, &back))
	farm_mend(&back)
	testing.expect_value(t, back.space.casino.poker, c.poker)
	testing.expect_value(t, back.space.casino.black, c.black)
	back.space.casino.poker.deck[3] = back.space.casino.poker.deck[4] // tampered with
	back.space.casino.black.next = 900
	farm_mend(&back)
	testing.expect(t, back.space.casino.poker.phase == .None && back.space.casino.black.phase == .None)
}

// What the house keeps, from somebody who plays by the usual rule.
@(test)
test_blackjack_odds :: proc(t: ^testing.T) {
	HANDS :: 60000
	put, back := 0, 0
	for _ in 0 ..< HANDS {
		b: Black
		black_deal(&b, 100)
		put += 100
		for b.phase == .Play {
			n, soft := points(b.you[:b.you_n])
			up, _ := points(b.bank[:1])
			if b.you_n == 2 && !soft && (n == 11 || n == 10 && up < 10) {
				put += 100
				b.bet = 200
				black_hit(&b)
				if b.phase == .Play do b.phase = .Dealer
				break
			}
			if soft ? n < 18 : up >= 7 ? n < 17 : up >= 4 ? n < 12 : n < 13 do black_hit(&b)
			else do b.phase = .Dealer
		}
		for b.phase == .Dealer do black_step(&b)
		back += black_pays(&b)
	}
	keeps := 1 - f32(back) / f32(put)
	log.infof("blackjack: the house keeps %.2f%%", keeps * 100)
	testing.expect(t, keeps > -.015 && keeps < .04)
}

// What a hand of poker comes to, in units: for somebody who calls everything, and for somebody who thinks.
@(test)
test_poker_odds_who_calls :: proc(t: ^testing.T) {poker_odds(t, false)}
@(test)
test_poker_odds_who_thinks :: proc(t: ^testing.T) {poker_odds(t, true)}
@(private = "file")
poker_odds :: proc(t: ^testing.T, thinks: bool) {
	HANDS :: 2000
	sum, shown := 0, 0
	p: Poker
	for _ in 0 ..< HANDS {
		poker_deal(&p, 1)
		put := 1
		for turns := 0; p.phase == .Bet; turns += 1 {
			testing.expect(t, turns < 60)
			if p.turn > 0 {
				poker_act(&p, alien_acts(&p, poker_chance(&p, p.turn, 40)))
				continue
			}
			owes := poker_owes(&p, 0)
			did := Did.Call
			if thinks {
				chance := poker_chance(&p, 0, 60)
				good := chance * f32(still_in(&p))
				if good > 1.25 && poker_can_raise(&p) do did = .Raise
				else if owes > 0 && chance < f32(owes) / f32(p.pot + owes) do did = .Fold
			}
			if did != .Fold do put += owes + (did == .Raise ? poker_unit(&p) : 0)
			poker_act(&p, did)
		}
		testing.expect(t, put <= MOST_UNITS)
		sum += poker_pays(&p) - put
		shown += int(p.shown)
	}
	each := f32(sum) / HANDS
	log.infof("poker, thinks: %v: %.2f units a hand; %d%% are shown", thinks, each, shown * 100 / HANDS)
	testing.expect(t, thinks ? each > 0 && each < 1.5 : each < .3)
}
