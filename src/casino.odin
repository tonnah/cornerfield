// The casino on the planet, under a dome half buried in the dust: roulette, blackjack and poker, for crubels.
// The limit goes by the best crop there is, so that luck is fun and no way round the farm. No raylib calls here either.
package cornerfield

import "core:math"
import "core:math/rand"
import goom "../../goomengine/goom"
import rl "vendor:raylib"

// ---------------------------------------------------------------- numbers to balance with (crubels)

DIG_COST :: 2500
Table :: enum {
	Roulette,
	Blackjack,
	Poker,
}
TABLES := [Table]struct {
	name: string,
	cost: int,
} {
	.Roulette  = {"Roulette", 0}, // comes with the place
	.Blackjack = {"Blackjack", 7000},
	.Poker     = {"Poker", 18000},
}
LIMITS := [7]int{100, 100, 200, 500, 2000, 6000, 20000} // the most on one hand, by the best crop
CHIPS := [4]f32{.01, .05, .25, 1} // of the limit
POKER_PART :: 10 // a bet at poker is this much smaller, as there are many in a hand
SPIN_SECS :: f32(5)
RAISES :: 3 // bets in one round
MOST_UNITS :: 1 + 2 * RAISES + 2 * 2 * RAISES // what one hand of poker can cost

// How the four kinds of aliens play.
Temper :: struct {
	loose: f32, // how much worse than fair a call may be
	push:  f32, // how good it must be to bet; 1 is an average hand
	bluff: f32,
	shows: f32, // how often the face gives it away
}
TEMPERS := [KINDS]Temper {
	{.35, 1.15, .15, .7}, // embers: bets at everything
	{.6, 1.9, .02, .8}, // from the sea: wants to see it, always
	{.1, 1.3, .2, 0}, // the shadow
	{-.2, 1.6, .02, .9}, // full of nothing: easily scared
}

// ---------------------------------------------------------------- places (art/casino.py draws them there)

DOME :: rl.Rectangle{138, 50, 40, 36} // on the planet
CASINO_DOOR :: rl.Rectangle{106, 44, 28, 40}
table_place :: proc(k: Table) -> rl.Rectangle {return {12 + f32(int(k)) * 74, 92, 68, 48}}
chip_rect :: proc(i: int) -> rl.Rectangle {return {68 + f32(i) * 27, 152, 25, 17}}
LEAVE_RECT :: rl.Rectangle{205, 152, 25, 17}

WHEEL_AT :: rl.Vector2{48, 58}
SPIN_RECT :: rl.Rectangle{178, 96, 48, 18}
CLEAR_RECT :: rl.Rectangle{137, 96, 38, 18}
BETS :: 49 // 0-36, then three dozens, three columns, and low, even, red, black, odd, high
bet_rect :: proc(i: int) -> rl.Rectangle {
	X, Y :: 94, 32
	switch i {
	case 0:        return {X - 10, Y, 10, 36}
	case 1 ..= 36: return {X + f32((i - 1) / 3) * 10, Y + f32(2 - (i - 1) % 3) * 12, 10, 12}
	case 37 ..= 39: return {X + f32(i - 37) * 40, Y + 36, 40, 12}
	case 40 ..= 42: return {X + 120, Y + f32(42 - i) * 12, 12, 12}
	}
	return {X + f32(i - 43) * 20, Y + 48, 20, 12}
}
HIT_RECT :: rl.Rectangle{62, 118, 38, 18}
STAND_RECT :: rl.Rectangle{103, 118, 38, 18}
DOUBLE_RECT :: rl.Rectangle{144, 118, 46, 18}
DEAL_CARDS :: rl.Rectangle{88, 118, 64, 18}
FOLD_RECT :: rl.Rectangle{50, 124, 38, 18}
CALL_RECT :: rl.Rectangle{91, 124, 58, 18}
RAISE_RECT :: rl.Rectangle{152, 124, 58, 18}
DEAL_POKER :: rl.Rectangle{88, 124, 64, 18}

// ---------------------------------------------------------------- state

// Cards count 0-51: the rank is c % 13, from a two (0) to an ace (12), the suit c / 13.
Deck :: [52]int

Black_Phase :: enum {
	None,
	Play,
	Dealer,
	Done,
}
Verdict :: enum {
	None,
	Win,
	Lose,
	Push,
	Natural,
}
Black :: struct {
	phase:        Black_Phase,
	deck:         Deck,
	next:         int,
	you, bank:    [12]int,
	you_n, bank_n: int,
	bet:          int,
	said:         Verdict,
}

Poker_Phase :: enum {
	None,
	Bet,
	Done,
}
Did :: enum {
	None,
	Check,
	Call,
	Bet,
	Raise,
	Fold,
}
// Player 0 is you. Two cards each from the front of the deck, then the five on the table. All in units.
Poker :: struct {
	phase:  Poker_Phase,
	deck:   Deck,
	unit:   int, // crubels
	street: int, // 0 before the flop, 3 the river
	pot:    int,
	put:    [3]int, // in this round
	bet:    int, // to stay in
	raises: int,
	acted:  [3]bool,
	out:    [3]bool,
	did:    [3]Did,
	turn:   int,
	button: int,
	won:    [3]bool,
	shown:  bool, // the cards were turned over
	kinds:  [2]int, // who they are, counted from 1
	hands:  int,
}

// Kept, in Space. A hand goes on where it was; what a wheel still owes is paid.
Casino :: struct {
	open:   bool,
	tables: [len(Table)]bool,
	won:    int, // all in all, or lost
	due:    int, // of a spin that is not over
	last:   [10]int, // what came up, counted from 1, the newest first
	black:  Black,
	poker:  Poker,
}

// Only for show, and the bets that can still be taken back.
Casino_Show :: struct {
	table: int, // counted from 1; 0: standing in the room
	chip:  int,
	bets:  [BETS]int,
	spin:  f32, // seconds since; 0: it lies
	number: int,
	wheel: f32, // degrees
	wait:  f32, // until the next card, or the next one's turn
	faces: [2]int, // what the aliens at the poker table look like, as alien() has it
	fly:   [16]f32, // of the cards on the table, 1..0: still on their way
	glad:  f32,
}

// ---------------------------------------------------------------- money

casino_limit :: proc(s: ^Space) -> int {
	best := 0
	for on, i in s.seeds do if on do best = i
	return LIMITS[best]
}
chip_worth :: proc(s: ^Space, k: Table, i: int) -> int {
	v := f32(casino_limit(s)) * CHIPS[i]
	if k == .Poker do v /= POKER_PART
	return max(tidy(v), 1)
}
stake :: proc(g: ^Game) -> int {return chip_worth(&g.farm.space, Table(max(g.cs.table, 1) - 1), g.cs.chip)}

wager :: proc(g: ^Game, n: int) -> bool {
	if !spend(g, n) do return false
	g.farm.space.casino.won -= n
	return true
}
payout :: proc(g: ^Game, n: int, from: rl.Vector2) {
	if n <= 0 do return
	s := &g.farm.space
	s.crubels += n
	s.casino.won += n
	g.dirty = true
	if g.at == .Casino do crubels_fly(g, from, n)
}

// ---------------------------------------------------------------- roulette

WHEEL := [37]int{0, 32, 15, 19, 4, 21, 2, 25, 17, 34, 6, 27, 13, 36, 11, 30, 8, 23, 10, 5, 24, 16, 33, 1, 20, 14, 31, 9, 22, 18, 29, 7, 28, 12, 35, 3, 26}
REDS :: bit_set[0 ..= 36]{1, 3, 5, 7, 9, 12, 14, 16, 18, 19, 21, 23, 25, 27, 30, 32, 34, 36}

// What a bet comes back as, the bet itself included.
bet_times :: proc(i: int) -> int {return i <= 36 ? 36 : i <= 42 ? 3 : 2}
bet_wins :: proc(i, n: int) -> bool {
	if i <= 36 do return i == n
	if n == 0 do return false
	switch i {
	case 37 ..= 39: return (n - 1) / 12 == i - 37
	case 40 ..= 42: return (n - 1) % 3 == i - 40
	case 43: return n <= 18
	case 44: return n % 2 == 0
	case 45: return n in REDS
	case 46: return !(n in REDS)
	case 47: return n % 2 == 1
	}
	return n > 18
}
// No single bet can bring more than twice the limit.
bet_most :: proc(s: ^Space, i: int) -> int {return max(casino_limit(s) * 2 / bet_times(i), 1)}
bets_all :: proc(g: ^Game) -> (n: int) {
	for b in g.cs.bets do n += b
	return
}

spin :: proc(g: ^Game) {
	w, c := &g.cs, &g.farm.space.casino
	all := bets_all(g)
	if w.spin > 0 || all == 0 {
		say(g, .No)
		return
	}
	if !wager(g, all) do return
	w.number, w.spin = rand.int_max(37), .001
	for b, i in w.bets do if bet_wins(i, w.number) do c.due += b * bet_times(i)
	say(g, .Ball)
}
spun :: proc(g: ^Game) {
	w, c := &g.cs, &g.farm.space.casino
	w.spin = 0
	for i := len(c.last) - 1; i > 0; i -= 1 do c.last[i] = c.last[i - 1]
	c.last[0] = w.number + 1
	n := c.due
	c.due = 0
	if n > 0 {
		payout(g, n, WHEEL_AT)
		w.glad = 1.5
	}
	table_says(g, .Roulette, n > 0 ? .Good : .Tick)
	g.dirty = true
}

table_says :: proc(g: ^Game, k: Table, s: Snd) {if g.at == .Casino && g.cs.table == int(k) + 1 do say(g, s)}

// ---------------------------------------------------------------- blackjack: the bank stands on 17, and a natural pays three for two

shuffled :: proc() -> (d: Deck) {
	for &c, i in d do c = i
	rand.shuffle(d[:])
	return
}
rank :: proc(c: int) -> int {return c % 13}

points :: proc(cards: []int) -> (sum: int, soft: bool) {
	aces := 0
	for c in cards {
		r := rank(c)
		sum += r == 12 ? 11 : min(r + 2, 10)
		aces += int(r == 12)
	}
	for sum > 21 && aces > 0 {
		sum -= 10
		aces -= 1
	}
	return sum, aces > 0
}
you_have :: proc(b: ^Black) -> int {
	n, _ := points(b.you[:b.you_n])
	return n
}
bank_has :: proc(b: ^Black) -> int {
	n, _ := points(b.bank[:b.bank_n])
	return n
}
natural :: proc(n, points: int) -> bool {return n == 2 && points == 21}

black_take :: proc(b: ^Black, to_bank: bool) {
	c := b.deck[b.next]
	b.next += 1
	if to_bank {
		b.bank[b.bank_n] = c
		b.bank_n += 1
	} else {
		b.you[b.you_n] = c
		b.you_n += 1
	}
}
black_deal :: proc(b: ^Black, bet: int) {
	b^ = {phase = .Play, deck = shuffled(), bet = bet}
	for k in 0 ..< 4 do black_take(b, k % 2 == 1)
	if you_have(b) == 21 || bank_has(b) == 21 do b.phase = .Dealer // the bank looks first: nobody doubles into a lost hand
}
black_hit :: proc(b: ^Black) {
	black_take(b, false)
	n := you_have(b)
	if n > 21 do black_over(b)
	else if n == 21 do b.phase = .Dealer
}
// The bank's next card, or the end.
black_step :: proc(b: ^Black) -> (took: bool) {
	if bank_has(b) < 17 && !natural(b.you_n, you_have(b)) {
		black_take(b, true)
		return true
	}
	black_over(b)
	return false
}
black_over :: proc(b: ^Black) {
	y, k := you_have(b), bank_has(b)
	yn, kn := natural(b.you_n, y), natural(b.bank_n, k)
	b.phase = .Done
	switch {
	case y > 21:      b.said = .Lose
	case yn && !kn:   b.said = .Natural
	case kn && !yn:   b.said = .Lose
	case k > 21 || y > k: b.said = .Win
	case y == k:      b.said = .Push
	case:             b.said = .Lose
	}
}
black_pays :: proc(b: ^Black) -> int {
	#partial switch b.said {
	case .Win:     return b.bet * 2
	case .Push:    return b.bet
	case .Natural: return b.bet * 5 / 2
	}
	return 0
}

// ---------------------------------------------------------------- poker: hold'em with fixed bets, against two of them

HAND_NAMES := [9]string{"High card", "A pair", "Two pair", "Three of a kind", "Straight", "Flush", "Full house", "Four of a kind", "Straight flush"}

// The best five of up to seven, as a number: the more the better. What kind it is stands above bit 20.
hand_worth :: proc(cards: []int) -> int {
	straight :: proc(mask: u32) -> int { // its highest card, or -1
		for hi := 12; hi >= 4; hi -= 1 do if mask >> uint(hi - 4) & 31 == 31 do return hi
		return mask & 0x100F == 0x100F ? 3 : -1 // the ace as a one
	}
	many: [13]int
	suits: [4]u32
	of: [4]int
	all: u32
	for c in cards {
		many[rank(c)] += 1
		suits[c / 13] |= 1 << uint(rank(c))
		of[c / 13] += 1
		all |= 1 << uint(rank(c))
	}
	// the ranks by how many there are, then by height
	pack :: proc(kind: int, tops: [5]int) -> (v: int) {
		v = kind
		for t in tops do v = v << 4 | t
		return
	}
	high :: proc(mask: u32, not1, not2, n: int) -> (tops: [5]int) {
		k := 0
		for r := 12; r >= 0 && k < n; r -= 1 do if mask >> uint(r) & 1 == 1 && r != not1 && r != not2 {
			tops[k] = r
			k += 1
		}
		return
	}
	flush := -1
	for n, i in of do if n >= 5 do flush = i
	if flush >= 0 do if h := straight(suits[flush]); h >= 0 do return pack(8, {h, 0, 0, 0, 0})
	four, three, pair, second := -1, -1, -1, -1
	for r := 12; r >= 0; r -= 1 do switch many[r] {
	case 4: four = r
	case 3:
		if three < 0 do three = r
		else if pair < 0 do pair = r
	case 2:
		if pair < 0 do pair = r
		else if second < 0 do second = r
	}
	if four >= 0 do return pack(7, {four, high(all, four, -1, 1)[0], 0, 0, 0})
	if three >= 0 && pair >= 0 {
		for r := 12; r >= 0; r -= 1 do if r != three && many[r] >= 2 { // of two threes and a pair the higher one
			pair = r
			break
		}
		return pack(6, {three, pair, 0, 0, 0})
	}
	if flush >= 0 do return pack(5, high(suits[flush], -1, -1, 5))
	if h := straight(all); h >= 0 do return pack(4, {h, 0, 0, 0, 0})
	if three >= 0 {
		k := high(all, three, -1, 2)
		return pack(3, {three, k[0], k[1], 0, 0})
	}
	if second >= 0 do return pack(2, {pair, second, high(all, pair, second, 1)[0], 0, 0})
	if pair >= 0 {
		k := high(all, pair, -1, 3)
		return pack(1, {pair, k[0], k[1], k[2], 0})
	}
	return pack(0, high(all, -1, -1, 5))
}

BOARD_AT :: 6 // in the deck
board_n :: proc(p: ^Poker) -> int {return p.street == 0 ? 0 : p.street + 2}
seven :: proc(p: ^Poker, who: int) -> (h: [7]int) {
	h[0], h[1] = p.deck[who * 2], p.deck[who * 2 + 1]
	for k in 0 ..< 5 do h[2 + k] = p.deck[BOARD_AT + k]
	return
}
still_in :: proc(p: ^Poker) -> (n: int) {
	for o in p.out do n += int(!o)
	return
}

// How often that one would win from here, by playing it out in the head, without a look at anybody's cards.
poker_chance :: proc(p: ^Poker, who: int, tries := 80) -> f32 {
	known: bit_set[0 ..= 51]
	mine := seven(p, who)
	n := board_n(p)
	for c in mine[:2 + n] do known += {c}
	rest: [52]int
	left := 0
	for c in 0 ..< 52 do if !(c in known) {
		rest[left] = c
		left += 1
	}
	others := still_in(p) - 1
	sum: f32
	for _ in 0 ..< tries {
		need := 5 - n + others * 2
		for k in 0 ..< need { // so many of the rest, at random
			j := k + rand.int_max(left - k)
			rest[k], rest[j] = rest[j], rest[k]
		}
		for k in n ..< 5 do mine[2 + k] = rest[k - n]
		best := hand_worth(mine[:])
		share := 1
		for o in 0 ..< others {
			his := mine
			his[0], his[1] = rest[5 - n + o * 2], rest[5 - n + o * 2 + 1]
			v := hand_worth(his[:])
			if v > best do share = 0
			else if v == best && share > 0 do share += 1
			if share == 0 do break
		}
		if share > 0 do sum += 1 / f32(share)
	}
	return sum / f32(tries)
}

poker_deal :: proc(p: ^Poker, unit: int) {
	was := p^
	p^ = {phase = .Bet, deck = shuffled(), unit = unit, pot = 3, button = (was.button + 1) % 3, kinds = was.kinds, hands = was.hands + 1}
	if p.kinds[0] == 0 do p.kinds = {1, 4}
	if p.hands % 7 == 0 { // somebody else sits down
		k := rand.int_max(2)
		for p.kinds[k] == was.kinds[0] || p.kinds[k] == was.kinds[1] do p.kinds[k] = 1 + rand.int_max(KINDS)
	}
	p.turn = (p.button + 1) % 3
}

poker_unit :: proc(p: ^Poker) -> int {return p.street < 2 ? 1 : 2}
poker_owes :: proc(p: ^Poker, who: int) -> int {return p.bet - p.put[who]}
poker_can_raise :: proc(p: ^Poker) -> bool {return p.raises < RAISES}

// One of them folds, stays in or raises; then it is somebody else's turn, or the next card's.
poker_act :: proc(p: ^Poker, did: Did) {
	who := p.turn
	owes := poker_owes(p, who)
	#partial switch did {
	case .Fold:
		p.out[who] = true
		p.did[who] = .Fold
	case .Raise, .Bet:
		p.did[who] = p.bet == 0 ? .Bet : .Raise
		p.bet += poker_unit(p)
		p.raises += 1
		p.acted = {}
	case: p.did[who] = owes > 0 ? .Call : .Check
	}
	if did != .Fold {
		p.pot += p.bet - p.put[who]
		p.put[who] = p.bet
	}
	p.acted[who] = true
	if still_in(p) == 1 {
		p.phase = .Done
		for o, i in p.out do p.won[i] = !o
		return
	}
	for k in 1 ..= 3 do if i := (who + k) % 3; !p.out[i] && !p.acted[i] {
		p.turn = i
		return
	}
	if p.street == 3 {
		poker_show(p)
		return
	}
	p.street += 1
	p.put, p.bet, p.raises, p.acted = {}, 0, 0, {}
	for &d, i in p.did do if !p.out[i] do d = .None
	for k in 1 ..= 3 do if i := (p.button + k) % 3; !p.out[i] {
		p.turn = i
		return
	}
}
poker_show :: proc(p: ^Poker) {
	p.phase, p.shown = .Done, true
	best := -1
	for i in 0 ..< 3 do if !p.out[i] {
		h := seven(p, i)
		best = max(best, hand_worth(h[:]))
	}
	for i in 0 ..< 3 do if !p.out[i] {
		h := seven(p, i)
		p.won[i] = hand_worth(h[:]) == best
	}
}
poker_pays :: proc(p: ^Poker) -> int { // to you
	n := 0
	for w in p.won do n += int(w)
	return p.won[0] ? p.pot * p.unit / n : 0
}

// What an alien does with that chance of winning.
alien_acts :: proc(p: ^Poker, chance: f32) -> Did {
	q := TEMPERS[p.kinds[p.turn - 1] - 1]
	good := chance * f32(still_in(p))
	owes := poker_owes(p, p.turn)
	bluffs := rand.float32() < q.bluff
	if poker_can_raise(p) && (good > q.push && rand.float32() < .75 || bluffs) do return p.bet == 0 ? .Bet : .Raise
	if owes == 0 do return .Check
	fair := f32(owes) / f32(p.pot + owes)
	return chance > fair * (1 - q.loose) ? .Call : .Fold
}

// ---------------------------------------------------------------- a frame

casino_live :: proc(g: ^Game, dt: f32) {
	c, w := &g.farm.space.casino, &g.cs
	if !c.open do return
	w.wheel = math.mod(w.wheel + dt * (w.spin > 0 ? 40 : 14), 360)
	w.glad = max(w.glad - dt, 0)
	for &f in w.fly do f = max(f - dt * 4, 0)
	if g.at != .Casino do w.table = 0
	if w.spin > 0 {
		w.spin += dt
		if w.spin >= SPIN_SECS do spun(g)
	}
	w.wait = max(w.wait - dt, 0)
	if w.wait > 0 || g.hidden do return
	b, p := &c.black, &c.poker
	switch {
	case b.phase == .Dealer && w.table == int(Table.Blackjack) + 1:
		if black_step(b) {
			w.fly[8 + min(b.bank_n - 1, 7)], w.wait = 1, .7
			table_says(g, .Blackjack, .Card)
		} else do black_ends(g)
	case p.phase == .Bet && p.turn > 0 && w.table == int(Table.Poker) + 1:
		street := p.street
		poker_act(p, alien_acts(p, poker_chance(p, p.turn)))
		say(g, p.did[1] == .Fold || p.did[2] == .Fold ? .Card : .Chip, .9 + rand.float32() * .2)
		poker_after(g, street)
	}
}

black_ends :: proc(g: ^Game) {
	b := &g.farm.space.casino.black
	n := black_pays(b)
	payout(g, n, {120, 74})
	if n > b.bet do g.cs.glad = 1.5
	table_says(g, .Blackjack, n > b.bet ? .Good : n == b.bet ? .Tick : .Bad)
	g.dirty = true
}

// New cards on the table, new faces round it, or the end of the hand.
poker_after :: proc(g: ^Game, street: int) {
	p, w := &g.farm.space.casino.poker, &g.cs
	w.wait = .8
	g.dirty = true
	if p.phase == .Done {
		n := poker_pays(p)
		payout(g, n, {120, 74})
		if n > 0 do w.glad = 1.5
		table_says(g, .Poker, n > 0 ? .Good : .Bad)
		return
	}
	if p.street == street do return
	from := street == 0 ? 0 : street + 2
	for k in from ..< board_n(p) do w.fly[6 + k] = 1 + f32(k - from) * .4
	say(g, .Card)
	poker_faces(g)
}
poker_faces :: proc(g: ^Game) {
	p := &g.farm.space.casino.poker
	for &f, i in g.cs.faces {
		f = 0
		if p.out[i + 1] || rand.float32() > TEMPERS[p.kinds[i] - 1].shows do continue
		good := poker_chance(p, i + 1) * f32(still_in(p))
		f = good > 1.5 ? 2 : good < .7 ? 1 : 0
	}
}

casino_mend :: proc(g: ^Space) {
	c := &g.casino
	if !c.open {
		c^ = {}
		return
	}
	c.tables[int(Table.Roulette)] = true
	c.due = clamp(c.due, 0, 1e7)
	g.crubels += c.due
	c.won += c.due
	c.due = 0
	for &n in c.last do if n < 0 || n > 37 do n = 0
	whole :: proc(d: Deck) -> bool {
		seen: bit_set[0 ..= 51]
		for v in d do if v >= 0 && v < 52 do seen += {v}
		return card(seen) == 52
	}
	b := &c.black
	good := whole(b.deck) && b.you_n >= 2 && b.bank_n >= 2 && b.you_n + b.bank_n == b.next && b.next <= 20 && b.you_n <= 11 && b.bank_n <= 11 && b.bet > 0 && b.bet <= 1e6
	for v in b.you do good &&= v >= 0 && v < 52
	for v in b.bank do good &&= v >= 0 && v < 52
	if int(b.phase) < 1 || int(b.phase) > 3 || int(b.said) < 0 || int(b.said) > 4 || !good do b^ = {}
	p := &c.poker
	good = whole(p.deck) && p.turn >= 0 && p.turn < 3 && !p.out[p.turn] && p.street >= 0 && p.street < 4 && p.unit > 0 && p.unit <= 1e5 && p.pot >= 3 && p.pot <= 3 * MOST_UNITS
	good &&= p.bet >= 0 && p.bet <= 6 && p.raises >= 0 && p.raises <= RAISES && p.button >= 0 && p.button < 3
	for k in p.kinds do good &&= k >= 1 && k <= KINDS
	for n in p.put do good &&= n >= 0 && n <= p.bet
	for d in p.did do good &&= int(d) >= 0 && int(d) < len(Did)
	if int(p.phase) != 1 || !good do p^ = {}
}

// ---------------------------------------------------------------- the hand

casino_press :: proc(g: ^Game, m: rl.Vector2) {
	c, w := &g.farm.space.casino, &g.cs
	if w.table > 0 { // the rest is casino_table's
		if m.y > 147 && !goom.point_in(m, LEDGER) do g.hold = .Window
		return
	}
	if goom.point_in(m, CASINO_DOOR) {
		ride(g, .Space)
		return
	}
	for k in Table do if goom.point_in(m, table_place(k)) {
		if !c.tables[int(k)] {
			if !spend(g, TABLES[k].cost) do return
			c.tables[int(k)] = true
			say(g, .Buy)
			r := table_place(k)
			goom.burst(&g.fx, {r.x + r.width / 2, r.y + 14}, 26, 90, rl.Color{223, 132, 165, 255}, {24, 8})
			return
		}
		w.table, w.fly = int(k) + 1, {}
		w.wait = .6
		if k == .Poker && c.poker.phase == .Bet do poker_faces(g)
		say(g, .Tick)
		return
	}
	g.hold = .Window
}

at_table :: proc(g: ^Game) -> bool {return g.at == .Casino && g.cs.table > 0 && !on_the_way(g) && !g.hidden}
leave_table :: proc(g: ^Game) {
	if g.cs.spin > 0 do return // everybody waits for the ball
	g.cs.table = 0
	say(g, .Tick, .85)
}

TAG_CHIP, TAG_LEAVE :: 200, 210
// Everything to click at a table: run by the rules and by the drawing. Tags: a bet's number, or the button's place below.
casino_table :: proc(u: ^goom.Ui, g: ^Game) {
	NAMES := [4]string{"chip1", "chip2", "chip3", "chip4"}
	w := &g.cs
	for i in 0 ..< len(CHIPS) do if goom.ui_button(u, chip_rect(i), "", id = NAMES[i], tag = TAG_CHIP + i) {
		w.chip = i
		say(g, .Chip, 1.2 - f32(i) * .1)
	}
	switch Table(w.table - 1) {
	case .Roulette:  roulette_table(u, g)
	case .Blackjack: black_table(u, g)
	case .Poker:     poker_table(u, g)
	}
	if goom.ui_button(u, LEAVE_RECT, "Leave", tag = TAG_LEAVE) do leave_table(g)
}

BET_IDS := [BETS]string {
	"n0", "n1", "n2", "n3", "n4", "n5", "n6", "n7", "n8", "n9", "n10", "n11", "n12", "n13", "n14", "n15", "n16", "n17", "n18", //
	"n19", "n20", "n21", "n22", "n23", "n24", "n25", "n26", "n27", "n28", "n29", "n30", "n31", "n32", "n33", "n34", "n35", "n36", //
	"first", "second", "third", "low row", "middle row", "high row", "low", "even", "red", "black", "odd", "high",
}
roulette_table :: proc(u: ^goom.Ui, g: ^Game) {
	w := &g.cs
	for i in 0 ..< BETS do if goom.ui_button(u, bet_rect(i), "", id = BET_IDS[i], tag = i) {
		most := bet_most(&g.farm.space, i)
		if w.spin > 0 || w.bets[i] >= most {
			say(g, .No)
			continue
		}
		w.bets[i] = min(w.bets[i] + stake(g), most)
		say(g, .Chip, .95 + rand.float32() * .1)
	}
	if goom.ui_button(u, CLEAR_RECT, "Clear", tag = 100) && w.spin <= 0 {
		w.bets = {}
		say(g, .Tick, .85)
	}
	if goom.ui_button(u, SPIN_RECT, "Spin", tag = 101) do spin(g)
}

black_table :: proc(u: ^goom.Ui, g: ^Game) {
	w, b := &g.cs, &g.farm.space.casino.black
	if b.phase == .None || b.phase == .Done {
		if goom.ui_button(u, DEAL_CARDS, "Deal", tag = 0) && wager(g, stake(g)) {
			black_deal(b, stake(g))
			w.fly, w.wait = {}, 1.4
			for k in 0 ..< 2 do w.fly[k], w.fly[8 + k] = 1 + f32(k) * .8, 1.4 + f32(k) * .8
			say(g, .Card)
		}
		return
	}
	if b.phase != .Play do return
	hit := goom.ui_button(u, HIT_RECT, "Hit", tag = 1)
	stand := goom.ui_button(u, STAND_RECT, "Stand", tag = 2)
	double := b.you_n == 2 && goom.ui_button(u, DOUBLE_RECT, "Double", tag = 3)
	switch {
	case double:
		if !wager(g, b.bet) do return
		b.bet *= 2
		black_hit(b)
		if b.phase == .Play do b.phase = .Dealer
	case hit: black_hit(b)
	case stand: b.phase = .Dealer
	case: return
	}
	g.dirty = true
	if !stand do w.fly[min(b.you_n - 1, 7)] = 1
	w.wait = .7
	say(g, stand ? .Tick : .Card)
	if b.phase == .Done do black_ends(g)
}

poker_table :: proc(u: ^goom.Ui, g: ^Game) {
	w, p := &g.cs, &g.farm.space.casino.poker
	if p.phase != .Bet {
		if goom.ui_button(u, DEAL_POKER, "Deal", tag = 0) {
			unit := stake(g)
			if g.farm.space.crubels < unit * MOST_UNITS { // nobody is priced out of a hand half way
				spend(g, max(unit * MOST_UNITS, 1))
				return
			}
			wager(g, unit)
			poker_deal(p, unit)
			w.fly, w.wait = {}, 1.4
			for k in 0 ..< 6 do w.fly[k] = 1 + f32(k % 3 * 2 + k / 3) * .3
			poker_faces(g)
			say(g, .Card)
		}
		return
	}
	if p.turn != 0 do return
	did := Did.None
	owes := poker_owes(p, 0)
	if goom.ui_button(u, FOLD_RECT, "Fold", tag = 1) do did = .Fold
	if goom.ui_button(u, CALL_RECT, owes > 0 ? "Call" : "Check", id = "call", tag = 2) do did = .Call
	if poker_can_raise(p) && goom.ui_button(u, RAISE_RECT, p.bet > 0 ? "Raise" : "Bet", id = "raise", tag = 3) do did = .Raise
	if did == .None do return
	cost := did == .Fold ? 0 : owes + (did == .Raise ? poker_unit(p) : 0)
	if cost > 0 && !wager(g, cost * p.unit) do return
	street := p.street
	poker_act(p, did)
	say(g, did == .Fold ? .Card : cost > 0 ? .Chip : .Tick)
	poker_after(g, street)
}
