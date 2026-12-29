class_name ColdFight
extends Mission
## The fights of the hunt for General Renn (Cold):
##   "alarms"  the yard behind the prison, before it begins: two of your men,
##             Commander Bulwark and a trooper of his switch off the alarm posts
##             (ColdAlarms)
##   "prison"  Cold Store Nine: you and your men open the three cell blocks
##             while Renn shuts his doors in front of you and tells you what
##             you are about to do (ColdPrison)
##   "ship"    his ship, dead in space: Rook, Vale, Chime and whoever goes with
##             them fight their way to his chair (ColdShip)
##
##   battle.start_cold("prison", {"men": [soldiers], "hurt": {uid: health he lacks}})
##   ... battle.finished says "cold", and ColdFight.out holds {"what", "how": "won" | "lost",
##   "why" (lost: who was lost), "hurt": {uid: health he lacks}, "down": [uid],
##   "fates": {uid: what became of whoever went down (Downed.fate)}, "kills": {uid: n},
##   "rounds", "foes" (droids down), prison: "open" [cell blocks, the last one last], "by" (uid of who opened that one),
##   "you" {"t", "down"}, alarms: "off" [posts that are off], "mark" (where to go on from: ColdAlarms)}
##
## Going down is as in any other fight (Downed). Nothing is booked on anybody in
## here: Cold does it once the fight is won.
## The floor plans are ColdMaps, what it looks like is ColdView.

const PID := "cold"
const ROWS := {
	"alarms": {"title": "The alarm posts", "brief": "Objective: Disable the alarms (3 posts). Must live: Commander Bulwark", "won": "Alarms off", "lost": "Squad down", "goal": "Disable the alarms", "pay": {}},
	"prison": {"title": "Cold Store Nine", "brief": "Objective: Free the tank crews (3 cell blocks)", "won": "Cell blocks open", "lost": "Squad down", "goal": "Free the tank crews", "pay": {}},
	"ship": {"title": "General Renn's ship", "brief": "Objective: Capture General Renn. Must live: Rook, Vale, Chime", "won": "Bridge taken", "lost": "Boarding failed", "goal": "Capture General Renn", "pay": {}},
}
## By how hard the campaign is: droids in the yard besides the patrol, droids
## for every man of yours in the other two, what it does to their aim, and how
## much more your men can take.
const HARD := {
	"acolyte": {"guards": 4, "prison": 1.3, "ship": 1.2, "aim": -10, "tough": {"alarms": 3, "prison": 3, "ship": 7}},
	"warrior": {"guards": 5, "prison": 1.7, "ship": 1.4, "aim": -4, "tough": {"alarms": 2, "prison": 2, "ship": 6}},
	"master": {"guards": 6, "prison": 2.1, "ship": 1.6, "aim": 1, "tough": {"alarms": 2, "prison": 2, "ship": 5}},
	"lord": {"guards": 7, "prison": 2.15, "ship": 1.75, "aim": 4, "tough": {"alarms": 1, "prison": 1, "ship": 4}},
}
const LEAST := {"prison": 6, "ship": 5}
const MOST := {"prison": 18, "ship": 9}

static var next := {}          # the fight battle._begin is about to make
static var live := false
static var out := {}
static var trial := {}         # a test tries other numbers than HARD's

var what := "prison"
var args := {}
var step := {}
var men: Array = []            # yours (units), without you
var spare: Array = []          # no room for them yet (soldiers)


static func on(b: Node) -> bool:
	return b != null and b.mission is ColdFight


## The fight begins (battle.start_cold).
static func start(b: Node, which: String, with := {}) -> void:
	next = with.duplicate()
	next.what = which
	live = true
	out = {}
	b.tutorial = false
	b.test = false
	b.boarding = {}
	b.relief = {}
	b.help = {}
	b.reserves.clear()
	b.next_mission = ""
	b.next_op = {}
	b._begin(PID, "ship", "Umbara", [], [], ColdMaps.plan({"prison": "coldstore", "ship": "courier", "alarms": "yard"}[which]))


## The one that was asked for (battle._begin).
static func begun(b: Node) -> ColdFight:
	match String(next.get("what", "")):
		"ship":
			return ColdShip.new(b)
		"alarms":
			return ColdAlarms.new(b)
	return ColdPrison.new(b)


static func stop() -> void:
	live = false
	next = {}


func _init(battle: Node) -> void:
	args = next
	next = {}
	what = String(args.get("what", "prison"))
	super("clear", battle, true)
	kind = "cold_" + what
	info = ROWS[what].duplicate(true)
	guards = true
	known = ""
	step = HARD.get(Game.difficulty, HARD.warrior).duplicate()
	step.merge(trial, true)


# ================================================================ setting up

## How many of yours the numbers are for.
func heads() -> int:
	return clampi((args.get("men", []) as Array).size(), 2, 8)


## The deck, its doors and everybody on it. (What is only in one of the two
## fights: _set_up.)
func set_up() -> void:
	var d: Dictionary = b.deck
	b.cols = int(d.cols)
	b.rows = int(d.rows)
	b.grid = d.grid
	for c in d.cover:
		b._fixed[c] = true
	b._doors = ShipDeck.door_map(d)
	b.doors = []
	for e in d.doors:
		var lock: bool = String(e.kind) in ["1", "2", "3"]
		# (gate: nobody forces it or slices it, the doors in here are Renn's.)
		b.doors.append({"cell": e.cell, "state": "locked" if lock else "auto", "vault": false, "gate": true})
		if lock:
			b.grid[e.cell.x][e.cell.y] = 2
	map = {"start": d.deploy, "must": [], "posts": [], "zone": Rect2i(), "edges": {}, "guns": [], "gens": [], "core": Rect2i(), "tanks": [], "armour": {},
		"plates": [], "wall": {}, "canal": Rect2i(), "landmark": Rect2i(), "mounds": [], "decks": [], "sites": [], "relay": Vector2i(-1, -1),
		"bridge": Rect2i(), "catwalk": Rect2i(), "cols": b.cols, "rows": b.rows, "grid": b.grid, "lift": {}, "ramps": {}, "dome": {}, "gate": Vector2i(-1, -1)}
	b.heads = heads()
	_set_up()


func _set_up() -> void:
	pass


## One of yours on this tile: a bit tougher than he is elsewhere, with the
## health he came with.
func _mine(t: Dictionary, c: Vector2i) -> Dictionary:
	var u: Dictionary = b._make_unit(t, -3, REP, c)
	var hurt: Dictionary = args.get("hurt", {})
	var id: Variant = t.get("uid", 0)
	u.max_hp = int(u.max_hp) + int(step.tough[what])
	u.hp = clampi(int(u.max_hp) - int(hurt.get(id, hurt.get(str(id), 0))), 2, int(u.max_hp))
	men.append(u)
	b.units.append(u)
	return u


## The droids, at their posts: kinds in the order they come, n of them.
func _garrison(kinds: Array, n: int) -> void:
	var posts: Array = b.deck.posts
	var put := 0
	for turn in 4:
		for p in posts.size():
			var post: Dictionary = posts[p]
			if put >= n or turn >= (post.cells as Array).size():
				continue
			var kind_ := String(_kind_for(kinds, post, turn, put))
			var u := _droid(kind_, post.cells[turn])
			u.post = p
			u.awake = false
			u.idle = true
			u.away = bool(post.get("away", false))
			put += 1


func _kind_for(kinds: Array, _post: Dictionary, _turn: int, i: int) -> String:
	return String(kinds[i % kinds.size()])


func _droid(kind_: String, c: Vector2i) -> Dictionary:
	_made += 1
	var t := {"name": String(Beside.NAMES[kind_]) % ((10 + _made * 7 % 89) if kind_ in ["B2", "BX"] else (100 + (_made * 37) % 800)), "rank": String(Beside.RANKS.get(kind_, "private")),
		"role": "", "droid": true, "uid": -7600 - _made}
	if Beside.MODELS.has(kind_):
		t.model = Beside.MODELS[kind_]
	var u: Dictionary = b._make_unit(t, -1, CIS, c)
	u.aim = int(u.aim) + int(step.aim)
	b.units.append(u)
	return u


func droid_count(heads_: int) -> int:
	return clampi(roundi(heads_ * float(step[what])), int(LEAST[what]), int(MOST[what]))


# ================================================================ the rounds

func new_round() -> float:
	return 0.0


func droids_done() -> float:
	return 0.0


## Is this being shown, or is the computer playing it?
func _shown() -> bool:
	return b.animate and b.view != null and b.view.cold != null


func up() -> Array:
	return men.filter(func(m): return int(m.hp) > 0)


## Does this droid have its back to them? (ColdPrison: Bulwark's guns.)
func looks_away(_u: Dictionary) -> bool:
	return false


## ... and would it notice somebody on this tile all the same?
func catches(_d: Dictionary, _at: Vector2i) -> bool:
	return true


## A droid's turn, if this fight has one of its own for it: how long it takes to
## show. -1: it does what droids do.
func droid_turn(_u: Dictionary) -> float:
	return -1.0


## A shot or a blast on this tile. true: who hears it is settled here.
func noise(_c: Vector2i) -> bool:
	return false


## What the droids see that don't know about anybody, for the ground
## (Battle._overlay).
func sight_cones() -> Array:
	return []


## Somebody of yours is on his way along this path. The step he stops after
## because a door shuts in his face, or -1 (0 = he never sets off).
func stops_at(_u: Dictionary, _path: Array) -> int:
	return -1


## He is there, `t` seconds from now. How long the door takes to show.
func arrived(_u: Dictionary, _t: float) -> float:
	return 0.0


func can_leave() -> bool:
	return false


func _stays() -> bool:
	return false


func more_coming() -> bool:
	return false


func area_clear() -> bool:
	return false


func relief_in() -> int:
	return -1


func alarm(_why := "") -> void:
	pass


func incoming() -> Array:
	return []


func pay(_spoils: Dictionary) -> void:
	pass


func taste(_u: Dictionary, _c: Vector2i) -> float:
	return 0.0


func prize(_u: Dictionary, _f: Dictionary) -> int:
	return 0


func clean(_winner: String) -> bool:
	return false


# ================================================================ playing it without you

## Nobody in sight to shoot at: on to what they came for, as far as his legs
## carry him. (Droids do what droids do.)
func act(u: Dictionary) -> float:
	if u.side != REP or u.get("thing", false):
		return -1.0
	var pick: Array = options(u).filter(func(o): return o.ok and int(o.cost) <= int(u.ap))
	if not pick.is_empty():
		await b.pause(b.interact(u, pick[0]))
		return -1.0 if int(u.ap) > 0 and result() == "" else 0.0
	if _hot(u):
		return -1.0
	var field: Dictionary = b._walk_field(pull(u))
	var steps: Dictionary = b.reachable(u)
	var best: Vector2i = u.cell
	for c in steps:
		if int(field.get(c, 999)) < int(field.get(best, 999)):
			best = c
	if best == u.cell:
		return -1.0
	await b.pause(b.move_unit(u, best))
	if int(u.ap) <= 0 or int(u.hp) <= 0 or result() != "":
		return 0.0
	# (There, with an action left: do it, or shoot, or wait there. Not back
	# the way he came.)
	for o in options(u):
		if o.ok and int(o.cost) <= int(u.ap):
			await b.pause(b.interact(u, o))
			return 0.0
	if _hot(u):
		return -1.0
	u.ap = 0
	return 0.0


## Is somebody about who would shoot at him?
func _hot(u: Dictionary) -> bool:
	return b.fighters(CIS).any(func(f): return Vector2(f.cell).distance_to(Vector2(u.cell)) <= 11.0 and (f.get("awake", false) or b.line_of_sight(u.cell, f.cell)))


# ================================================================ the end

func last_word(winner: String) -> String:
	return String(info.won) if winner == REP else why()


## What it was lost by.
func why() -> String:
	return String(info.lost)


## Who it was lost with, if it was one man.
func fallen() -> Dictionary:
	return {}


## Seconds the picture stays on them when it's over.
func _last_look(won: bool) -> float:
	_caption(last_word(REP if won else CIS), won)
	if won:
		b.view.cheer(b.units)
		_goes_dark(2.1, 0.6)
		return 2.8
	b.view.gloat(b.units)
	var u := fallen()
	if not u.is_empty():
		b.view.cold.glide(b.view.cell_pos(u.cell), 46.0, 13.0, 1.2)
	return 2.8


## The panels go, and then the picture, `after` seconds from now: the scene that
## comes next begins in the same black (ColdRun).
func _goes_dark(after: float, secs: float) -> void:
	var black := ColorRect.new()
	black.color = Color(0, 0, 0, 0)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.fill(black)
	b.add_child(black)
	var hud: Control = b.hud
	var t := black.create_tween()
	t.tween_property(hud, "modulate:a", 0.0, 0.5).set_delay(maxf(0.0, after - 0.6))
	t.tween_property(black, "color:a", 1.0, secs).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_interval(0.5)
	t.tween_callback(func():
		hud.modulate.a = 1.0
		black.queue_free())


## How it ended, across the picture.
func _caption(words: String, won: bool) -> void:
	var l := UITheme.title(words, 46)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_color", Color("cfe9ff") if won else Color("ff9a86"))
	l.add_theme_color_override("font_outline_color", Color(0, 0.02, 0.05, 0.85))
	l.add_theme_constant_override("outline_size", 12)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.hud.add_child(l)
	l.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	l.offset_top = 150.0
	l.modulate.a = 0.0
	var t := l.create_tween()
	t.tween_property(l, "modulate:a", 1.0, 0.35)
	t.tween_interval(3.0)
	t.tween_callback(l.queue_free)


## What else ColdRun wants to know about it.
func _and_out() -> void:
	pass


## No report and nothing on the map: how they are goes back to ColdRun.
func wrap_up(winner: String) -> void:
	b._log_msg("[b]%s[/b]" % last_word(winner))
	b._bleed_sweep(true)
	b._bleed_stops()
	var won := winner == REP
	out = {"what": what, "how": "won" if won else "lost", "hurt": {}, "down": [], "fates": {}, "kills": {}, "rounds": int(b.round_no),
		"foes": b.units.filter(func(u): return u.side == CIS and int(u.hp) <= 0).size()}
	if not won:
		out.why = why()
	_and_out()
	for u in men:
		var id: Variant = u.t.get("uid", 0)
		out.hurt[id] = maxi(0, int(u.max_hp) - maxi(0, int(u.hp)))
		out.kills[id] = int(u.get("kills", 0))
		var how := Downed.fate(u)
		if how != "fine":
			out.fates[id] = how
		if int(u.hp) <= 0:
			out.down.append(id)
	b._refresh_ui()
	var fight: int = b._fight
	if _shown():
		await b.get_tree().create_timer(_last_look(won)).timeout
		if b._left(fight):
			return
	stop()
	b.hide()
	if b.view != null:
		b.view.hide()
	b.finished.emit(PID, {}, winner)
