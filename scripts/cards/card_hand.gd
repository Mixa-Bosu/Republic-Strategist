class_name CardHand
extends RefCounted
## One hand of All Clear, the card game in the mess (v0.235): the rules, and
## how each man plays. No pictures in here.
##
## Everyone holds two troopers and a droid.
## 1. Everyone lays one card face down.
## 2. In turn: lay one more, or say how many of the OTHER men's cards you'd turn
##    over without meeting a droid. The first to say a number says one.
## 3. After that no more cards go down: one higher, or pass for good.
## 4. Whoever said the most turns over all his own, then that many of the others'.
##
## `next()` gives what happened next, one thing at a time ({kind, ...}), or {}
## when it waits for you: `wants` says for what, `answer` goes on.

const YOU := "you"
const PAY := {"win": 2, "trap": 3, "own": 1}
const GUESS := 0.38            # a stranger's guess that a man has his droid down

## droid: how often he lays it. add: lays one more when he could speak.
## nerve: the odds he wants. bluff: goes higher over his own droid.
## eyes: how well he reads the others. near: takes the closest card.
## habit: how often it shows, with his droid down and without.
const MEN := {
	"torque": {"droid": 0.60, "add": 0.60, "nerve": 0.55, "bluff": 0.15, "eyes": 0.30, "near": false, "habit": [0.70, 0.10]},
	"rook": {"droid": 0.35, "add": 0.30, "nerve": 0.40, "bluff": 0.45, "eyes": 0.45, "near": false, "habit": [0.65, 0.20]},
	"dumpling": {"droid": 0.25, "add": 0.80, "nerve": 0.45, "bluff": 0.10, "eyes": 0.10, "near": true, "habit": [0.80, 0.15]},
	"tessek": {"droid": 0.40, "add": 0.45, "nerve": 0.50, "bluff": 0.20, "eyes": 0.50, "near": false, "habit": [0.65, 0.12]},
	"halves": {"droid": 0.50, "add": 0.50, "nerve": 0.50, "bluff": 0.30, "eyes": 0.20, "near": false, "habit": [0.70, 0.15]},
	"pike": {"droid": 0.30, "add": 0.40, "nerve": 0.60, "bluff": 0.25, "eyes": 0.40, "near": false, "habit": [0.65, 0.15]},
}

enum {FIRST, LAY, ROUND, OUTS, RAISE, TURNING, OWN, PICK, OVER}


class Card:
	var droid := false
	var up := false
	var by := 0


var seats: Array = []          # ["you", "torque", ...]
var n := 0
var hand := []                 # how many troopers, and is his droid still in it: [2, 1]
var down := []                 # the cards each has on the table
var shown := []                # his habit, right now
var spoke := []
var out := []
var bid := 0
var top := -1
var wants := ""                # what you're to do: "first", "turn", "raise", "pick" or ""
var left: Array = []           # the cards you may turn over
var need := 0
var result := {}               # {out: "clear"/"trap"/"own", top, owner, chips} once it's over
var memory := {}               # what the men remember about you: {id: [lays his droid, goes higher]}
var rnd := Callable()          # 0 to 1 (a test brings its own)
var _phase := FIRST
var _i := 0
var _k := 0
var _first := []
var _events := []
var _asked := []
var _went := []
var _reached := {}             # Card -> did his habit show as you reached for it
var _chips := []
var _safe := []


func _init(who: Array, leader: int, mem: Dictionary, random := Callable()) -> void:
	seats = who
	n = who.size()
	memory = mem
	rnd = random if random.is_valid() else randf
	_i = leader
	for id in who:
		hand.append([2, 1])
		down.append([])
		shown.append(false)
		spoke.append(false)
		out.append(false)
		_asked.append(0)
		_went.append(0)
		_chips.append(0)
		_safe.append(0)
		if id != YOU and not memory.has(id):
			memory[id] = [GUESS, 0.4]
	for id in who:
		_first.append(id != YOU and rnd.call() < MEN[id].droid)
	_say({"kind": "deal"})


# ---------------------------------------------------------------- what you ask it

func you() -> int:
	return seats.find(YOU)


func count(i: int) -> int:
	return (down[i] as Array).size()


## How many cards the others have down.
func others(i: int) -> int:
	var s := 0
	for j in n:
		s += 0 if j == i else count(j)
	return s


func has_droid(i: int) -> bool:
	return (down[i] as Array).any(func(c: Card): return c.droid)


func empty(i: int) -> bool:
	return hand[i][0] + hand[i][1] == 0


## You reach for one of his cards: does his habit show?
func reach(c: Card) -> bool:
	if not _reached.has(c):
		var h: Array = MEN[seats[c.by]].habit
		_reached[c] = rnd.call() < (h[0] if c.droid else h[1])
	return _reached[c]


## Did he give anything away in this hand?
func gave_away(i: int) -> bool:
	return shown[i] or _reached.keys().any(func(c: Card): return _reached[c] and c.by == i)


## The next thing that happens, {} if it's your move or it's over.
func next() -> Dictionary:
	while _events.is_empty() and wants == "" and _phase != OVER:
		_step()
	return {} if _events.is_empty() else _events.pop_front()


## Your move. `what`: "droid", "trooper", "bid" or "pass", or the Card you turn over.
func answer(what: Variant) -> void:
	var was := wants
	wants = ""
	match was:
		"first":
			_first[you()] = what == "droid"
			_phase = LAY
		"turn":
			_play(_i, what)
		"raise":
			_raise(_i, what == "bid")
		"pick":
			_turn_over(what)


func _say(e: Dictionary) -> void:
	_events.append(e)


# ---------------------------------------------------------------- a hand, step by step

func _step() -> void:
	match _phase:
		FIRST:
			if you() >= 0:
				wants = "first"
			else:
				_phase = LAY
		LAY:
			for i in n:
				_lay(i, _first[i], true)
			_phase = ROUND
		ROUND:
			# One card more each, till somebody says a number.
			if bid > 0:
				_phase = OUTS
				return
			_say({"kind": "turn", "by": _i})
			if empty(_i):
				_play(_i, "bid")
			elif seats[_i] == YOU:
				wants = "turn"
			else:
				_play(_i, _man_turn(_i))
		OUTS:
			# Nobody can say more than there is to turn over.
			for j in n:
				if j != top and bid >= others(j) and not out[j]:
					out[j] = true
					_say({"kind": "pass", "by": j, "forced": true})
			_phase = TURNING if out.count(false) <= 1 else RAISE
		RAISE:
			if out[_i] or _i == top:
				_i = (_i + 1) % n
				_phase = OUTS
				return
			_say({"kind": "turn", "by": _i})
			if seats[_i] == YOU:
				wants = "raise"
			else:
				_raise(_i, _wants(_i, bid + 1))
		TURNING:
			_say({"kind": "turning", "by": top})
			_phase = OWN
		OWN:
			# All his own first, the droid last.
			for d in [false, true]:
				for c: Card in down[top]:
					if c.droid == d:
						c.up = true
						_say({"kind": "flip", "by": top, "card": c, "left": -1})
			if has_droid(top):
				for j in n:
					if j != top:
						_chips[j] += PAY.own
						_chips[top] -= PAY.own
				_done("own", top)
				return
			for j in n:
				if j != top:
					left.append_array(down[j])
			need = bid
			_phase = PICK
		PICK:
			if seats[top] == YOU:
				wants = "pick"
			else:
				_turn_over(_man_pick(top))


## Laid, or said: what he did with his turn before anybody's said a number.
func _play(i: int, act: String) -> void:
	if act == "bid":
		_bids(i)
	else:
		_lay(i, act == "droid")
	_i = (i + 1) % n


func _raise(i: int, up: bool) -> void:
	_asked[i] += 1
	if up:
		_went[i] += 1
		_bids(i)
	else:
		out[i] = true
		_say({"kind": "pass", "by": i, "forced": false})
	_i = (i + 1) % n
	_phase = OUTS


func _bids(i: int) -> void:
	bid += 1
	top = i
	spoke[i] = true
	_say({"kind": "call", "by": i, "n": bid})


func _lay(i: int, droid: bool, first := false) -> void:
	var c := Card.new()
	c.droid = hand[i][1] > 0 and (droid or hand[i][0] == 0)
	hand[i][1 if c.droid else 0] -= 1
	c.by = i
	down[i].append(c)
	if seats[i] != YOU:
		var h: Array = MEN[seats[i]].habit
		shown[i] = rnd.call() < (h[0] if has_droid(i) else h[1])
	_say({"kind": "lay", "by": i, "card": c, "first": first})


func _turn_over(c: Card) -> void:
	left.erase(c)
	c.up = true
	need -= 1
	_say({"kind": "flip", "by": top, "card": c, "left": need})
	if c.droid:
		_chips[top] -= PAY.trap
		_chips[c.by] += PAY.trap
		_done("trap", c.by)
		return
	_safe[c.by] += 1
	if need == 0:
		for j in n:
			if j != top:
				_chips[j] -= PAY.win
				_chips[top] += PAY.win
		_done("clear", top)


func _done(how: String, owner: int) -> void:
	# (the men keep in mind how you play)
	var y := you()
	if y >= 0:
		for id in seats:
			if id != YOU:
				var m: Array = memory[id]
				m[0] += 0.12 * ((1.0 if has_droid(y) else 0.0) - m[0])
				if _asked[y] > 0:
					m[1] += 0.12 * (float(_went[y]) / _asked[y] - m[1])
	result = {"out": how, "top": top, "owner": owner, "chips": _chips}
	_say({"kind": "over"})
	_phase = OVER


# ---------------------------------------------------------------- what a clone thinks

func _guess(i: int, j: int) -> float:
	var eyes: float = MEN[seats[i]].eyes
	var d := GUESS
	if seats[j] == YOU:
		d += maxf(0.5, eyes) * (float(memory[seats[i]][0]) - GUESS)
	elif eyes > 0.4 and shown[j]:
		var a := d * (1.0 + eyes)
		d = a / (a + 1.0 - d)
	if spoke[j]:
		d *= 0.7
	return minf(0.97, d)


## The odds he sees of turning over `most` clean ones, the best way he knows.
func _chance(i: int, most: int) -> float:
	if has_droid(i) or most > others(i):
		return 0.0
	var took := []
	var risk := []
	for j in n:
		took.append(0)
		risk.append(1.0 if j == i else _guess(i, j))
	var p := 1.0
	for k in most:
		var best := -1.0
		var bj := -1
		for j in n:
			if j == i or took[j] >= count(j):
				continue
			var m := float(count(j))
			var q: float = (1.0 - risk[j] * (took[j] + 1) / m) / maxf(1e-9, 1.0 - risk[j] * took[j] / m)
			if q > best:
				best = q
				bj = j
		if bj < 0:
			return 0.0
		took[bj] += 1
		p *= best
	return p


func _wants(i: int, number: int) -> bool:
	var me: Dictionary = MEN[seats[i]]
	if _chance(i, number) >= me.nerve:
		return true
	var more := false       # (is there anybody left who could go over that?)
	var others_in := []
	for j in n:
		if j != i and not out[j]:
			others_in.append(j)
			more = more or others(j) > number
	if not has_droid(i) or not more or rnd.call() >= me.bluff:
		return false
	if others_in.size() == 1 and seats[others_in[0]] == YOU:
		return rnd.call() < float(memory[seats[i]][1]) / 0.4
	return true


func _man_turn(i: int) -> String:
	var me: Dictionary = MEN[seats[i]]
	if _wants(i, 1) and rnd.call() >= me.add:
		return "bid"
	return "droid" if hand[i][1] > 0 and rnd.call() < me.droid else "trooper"


func _man_pick(i: int) -> Card:
	var best: Card = null
	var least := INF
	for c: Card in left:
		var r := 0.0
		if MEN[seats[i]].near:
			r = posmod(c.by - i, n)
		else:
			var d := _guess(i, c.by)
			var m := float(count(c.by))
			r = d / m / maxf(1e-9, 1.0 - d * _safe[c.by] / m) + rnd.call() * 1e-6
		if r < least:
			least = r
			best = c
	return best
