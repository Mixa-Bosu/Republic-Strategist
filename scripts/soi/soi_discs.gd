class_name SoiDiscs
extends Mission
## Soi's last mission (Casper: "an extra mission they unlock AFTER meeting the
## 496th on the ground"): back to the ridge on Umbara where 2 Platoon was lost,
## with Piton, Drift and Ash, for the identity discs of the thirty-two who never
## came down. Four places on the field, eight discs at each. The droids there
## don't know you're coming; once they do there are more of them. It is over
## when every disc has been picked up and everybody still on his feet is back
## in the landing zone. Wherever the discs have been taken a lamp is left
## burning ("to keep the lamps on").
##
## battle._begin makes one when the relief it starts has a job with "discs"
## (Soi.row). How it ends is main._on_battle_finished's.

const PLACES := [["Aid post", "ash", "Eight. I told every one of these he'd be fine."],
	["Sniper post", "drift", "...Breeze. There you are. Come on, mate."],
	["Low trench", "piton", "Eight. Dace still owes me ten credits. I'll let him off."],
	["Ridge top", "tessek", "This is where they told us to wait for sunrise."]]
const EACH := 8

const ROW := {"title": "2 Platoon's discs", "guards": true, "quiet": true, "alert": 3,
	"cols": 22, "rows": 14, "sites": [], "hills": 3, "posts": 5, "discs": 4, "guard": "gens", "zone": "left",
	"brief": "Objective: Recover 32 identity discs, reach extraction", "optional": "Stay undetected",
	"won": "Discs recovered: 32", "lost": "Discs still on Umbara", "pay": {}}

var _mv: MissionView
var _spots: Array = []         # [{node, lamp}] one for every place
var _said := {}


static func on(b: Node) -> bool:
	return b != null and b.mission is SoiDiscs


func _init(battle: Node) -> void:
	super("clear", battle, true)
	kind = "soi_discs"
	info = ROW.duplicate(true)
	guards = true


func spec() -> Dictionary:
	var s: Dictionary = info.duplicate(true)
	s.paved = false
	s.landmark = Vector2i.ZERO
	return s


func set_up() -> void:
	zone = map.get("zone", Rect2i())
	_start_foes = b.fighters(CIS).size()
	var i := 0
	for r in map.gens:
		gens.append({"rect": r, "name": PLACES[i][0], "off": false, "dead": true})
		i += 1


func left() -> int:
	return gens.filter(func(g): return not g.off).size()


# ================================================================ the rounds

func new_round() -> float:
	_talk()
	return super()


func droids_done() -> float:
	if not loud:
		_watch_gate()          # (any droid that has you in sight three rounds long calls it in)
	return super()


## They know: three more lots of them, from the far side.
func alarm(why := "") -> void:
	if loud:
		return
	super(why)
	var w := clampi(roundi(strength / 4.0), 1, 3)
	for k in [1, 3, 5]:
		waves.append({"at": int(b.round_no) + k, "n": w, "side": ["top", "bottom", "right"][randi() % 3]})
	_say("piton", "They've seen us! Get the rest of them anyway!", 0.8)


## Every droid down is no reason to leave without the discs, nor to lose.
func _outcome() -> String:
	if over != "":
		return over
	var up: Array = b.fighters(REP)
	if up.is_empty():
		return CIS
	return REP if left() == 0 and up.all(func(u): return zone.has_point(u.cell)) else ""


func clean(winner: String) -> bool:
	return winner == REP and not loud


# ================================================================ what your men can do

func options(u: Dictionary) -> Array:
	var got := []
	for i in gens.size():
		var g: Dictionary = gens[i]
		if g.off or over != "" or not _by_gun(u.cell, g):
			continue
		got.append({"kind": "mission", "i": i, "act": "discs", "label": "Collect discs: %s" % String(g.name).to_lower(), "cost": 1, "ok": true, "cell": _nearest_cell(u.cell, g.rect),
			"desc": "Discs: %d\nNoise: none" % EACH})
	return got


func use(u: Dictionary, opt: Dictionary) -> float:
	if String(opt.act) != "discs":
		return super(u, opt)
	var g: Dictionary = gens[opt.i]
	g.off = true
	var n: int = (gens.size() - left()) * EACH
	b._log_msg("[color=#7dff9a]%s collected the discs: %s.[/color] %d/%d" % [u.t.name, String(g.name).to_lower(), n, gens.size() * EACH])
	if not _shown():
		return 0.0
	_tell(true, 0.9)
	var i := int(opt.i)
	b.view.after(0.9, func(): _light(i))
	var who: Array = PLACES[opt.i]
	_say(who[1], who[2], 1.3)
	if left() == 0:
		_say("piton", "Thirty-two. That's all of us. Let's go home.", 5.0)
	return 0.4


# ================================================================ playing it without you

func act(u: Dictionary) -> float:
	if u.get("thing", false) or u.side == CIS or left() == 0:
		return -1.0
	var steps: Dictionary = b.reachable(u, int(u.move))
	steps[u.cell] = 0
	var best := Vector2i(-1, -1)
	for g in gens:
		if g.off:
			continue
		for c in steps:
			if _by_gun(c, g) and (best.x < 0 or int(steps[c]) < int(steps[best])):
				best = c
	if best.x < 0 or int(u.ap) < (1 if best == u.cell else 2):
		return -1.0
	if best != u.cell:
		await b.pause(b.move_unit(u, best))
		if u.hp <= 0:
			return 0.0
	var pick: Array = options(u)
	if pick.is_empty():
		return -1.0
	await b.pause(b.interact(u, pick[0]))
	return -1.0 if int(u.ap) > 0 and over == "" else 0.0


func pull(u: Dictionary) -> Array:
	if u.side != REP:
		return []
	if left() == 0:
		return FieldMap._cells(zone).filter(func(c): return b.walkable(c) or c == u.cell)
	var got := []
	for g in gens:
		if not g.off:
			got.append_array(_round(g.rect))
	return got


func taste(u: Dictionary, c: Vector2i) -> float:
	if u.side != REP:
		return 0.0
	if left() == 0:
		return 26.0 if zone.has_point(c) else 0.0
	if not loud and alert == 0:
		return -10.0 * b.alive(CIS).filter(func(d): return b.in_sight(d) and not d.get("awake", true) and b.notices(d, u, c)).size()
	return 0.0


# ================================================================ what you are shown

func goal_state() -> Dictionary:
	var s := super()
	var up: Array = b.fighters(REP)
	var got := (gens.size() - left()) * EACH
	var quiet := Mission.optional("Stay undetected", not loud and _outcome() == REP)
	s.lines = [Mission._line("Collect discs", got, gens.size() * EACH), quiet,
		Mission._line("Reach extraction", up.filter(func(u): return zone.has_point(u.cell)).size() if left() == 0 else 0, maxi(1, up.size()))]
	if not loud and alert > 0 and String(s.warn) == "":
		s.warn = "Alarm: %d/%d" % [alert, alert_at()]
	return s


func marks() -> Array:
	var got := super()
	for g in gens:
		if not g.off:
			got.append({"kind": "gun", "rect": g.rect, "col": "gold", "text": String(g.name)})
	if left() == 0:
		got.append({"kind": "zone", "rect": zone, "col": "blue", "text": "Extraction"})
	return got


func _shown() -> bool:
	return b.animate and b.view != null


## One of them says something over the fight, if he's there and on his feet.
func _say(id: String, words: String, wait := 0.4) -> void:
	if not _shown():
		return
	for u in b.fighters(REP):
		if String(u.t.get("id", "")) == id or String(u.t.get("cast", "")) == id:
			var talk: KillTalk = b.hud.talk
			talk._told.append({"by": u, "id": KillTalk.id_of(u.t), "words": words, "at": talk._clock + wait, "answer": false})
			return


func _talk() -> void:
	if int(b.round_no) == 2 and not _said.has("in"):
		_said["in"] = true
		_say("tessek", "Same wind. Same dark. Keep your lamps off, they're still up there.", 1.0)


# ================================================================ the picture

const WARM := Color("ffc27a")

func dress(mv: MissionView) -> void:
	_mv = mv
	var rng := RandomNumberGenerator.new()
	rng.seed = 212
	for g in gens:
		var n := Node3D.new()
		mv.add_child(n)
		n.position = mv._mid(g.rect)
		n.rotation.y = rng.randi_range(0, 3) * PI * 0.5 + rng.randf_range(-0.2, 0.2)
		SoiKit.fallen(n, rng)
		_spots.append({"node": n, "lamp": null})
	for i in gens.size():
		if gens[i].off:
			_light(i)


## The lamp they leave there.
func _light(i: int) -> void:
	if _mv == null or i >= _spots.size() or _spots[i].lamp != null:
		return
	_spots[i].lamp = SoiKit.lantern(_spots[i].node, Vector3(0, 0.39, 0), WARM)


func solids() -> Array:
	return _spots.map(func(s): return s.node)
