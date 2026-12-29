class_name RidgeActs
extends RefCounted
## What people do with their hands in Lieutenant Rook's scenes aboard: ShipActs
## hands it the words it doesn't know itself. The rifle (RidgeRifle), Vale's
## folder (RidgeReport), Minks's five names (RidgeNames), and two small ones:
##
##   [do nods ID on|off]      he nods off on his feet: his head goes down, comes up, goes down
##   [do lamp on|off|still]   a small amber lamp on Chime's console, that wants an answer

const WORDS := ["rifle", "leaf", "cross", "five", "nods", "lamp"]
const LAMP := Vector3(-0.617, 1.000, -0.555)
const LAMP_COL := Color("ffb347")
const SLEEPS := [Vector2(3.0, 32.0), Vector2(0.45, -30.0), Vector2(1.1, 6.0), Vector2(3.4, 30.0)]     # seconds, and how much further his head goes down in them

var acts: ShipActs
var _rifle: RidgeRifle
var _folders := {}               # man's id -> RidgeReport
var _nods := {}                  # man's id -> seconds he has been at it
var _lamp: Node3D
var _glass: StandardMaterial3D
var _light: OmniLight3D
var _blinks := true
var _t := 0.0


func _init(a: ShipActs) -> void:
	acts = a
	acts.ticked.connect(_tick)


## a: who, b: how (story/ridge/*.txt; each of the three says what it knows)
func cue(what: String, a: String, b: String) -> bool:
	match what:
		"lamp":
			lamp(a)
		"rifle":
			if _rifle == null:
				_rifle = RidgeRifle.new(acts)
			_rifle.cue(a, b)
		"leaf", "cross":
			if not _folders.has(a):
				_folders[a] = RidgeReport.new(acts, a)
			var f: RidgeReport = _folders[a]
			if what == "leaf":
				f.turn()
			elif b == "off":
				f.stop()
			else:
				f.cross(b)
		"five":
			var m := acts.man(a)
			if b == "off":
				if acts.names.has(m.id):
					(acts.names[m.id] as ShipNames).gone()
					acts.names.erase(m.id)
				return true
			if not acts.names.get(m.id) is RidgeNames:
				acts.names[m.id] = RidgeNames.new(acts, m)
			(acts.names[m.id] as RidgeNames).cue(b)
		"nods":
			if b == "off":
				_nods.erase(a)
				acts.hands(a).head.y = 0.0
				acts.hands(a).lean = 0.0
			else:
				_nods[a] = 0.0
		_:
			return false
	return true


func _tick(delta: float) -> void:
	_t += delta
	for id: String in _nods.keys():
		var h := acts.hands(id)
		if h == null:
			_nods.erase(id)
			continue
		_nods[id] += delta
		var t: float = _nods[id]
		var down := 0.0
		for e: Vector2 in SLEEPS:
			down += e.y * TrooperRig.ease(t / e.x)
			t -= e.x
			if t <= 0.0:
				break
		h.head.y = down
		h.lean = down * 0.22
	if _light != null:
		# (on for a moment, and a long nothing)
		var k := 1.0 if not _blinks else smoothstep(0.0, 0.06, fposmod(_t, 1.7)) * smoothstep(0.62, 0.40, fposmod(_t, 1.7))
		_glass.emission_energy_multiplier = 0.12 + 3.4 * k
		_light.light_energy = 1.5 * k


## The lamp of a line that wants an answer.
func lamp(how: String) -> void:
	if how == "off":
		if _lamp != null:
			_lamp.queue_free()
		_lamp = null
		_light = null
		return
	_blinks = how != "still"
	if _lamp != null:
		return
	_lamp = Node3D.new()
	acts.place.add_child(_lamp)
	_lamp.position = LAMP
	VetKit.lathe(_lamp, [[0.0, 0.0], [0.033, 0.0], [0.033, 0.010], [0.027, 0.016], [0.0, 0.016]], VetKit.worn(Color("3a4048"), 0.4, 0.5, 0.5, 0.5, 0.0), Vector3.ZERO, 20)
	_glass = StandardMaterial3D.new()
	_glass.albedo_color = Color("8a5a1c")
	_glass.roughness = 0.25
	_glass.emission_enabled = true
	_glass.emission = LAMP_COL
	VetKit.lathe(_lamp, [[0.025, 0.016], [0.0245, 0.030], [0.018, 0.043], [0.0, 0.048]], _glass, Vector3.ZERO, 20)
	_light = ShipKit.lamp(_lamp, Vector3(0, 0.12, 0), LAMP_COL, 0.0, 1.9, false)
	acts.place.marks["lamp"] = Transform3D(Basis.IDENTITY, LAMP)          # ([look ID lamp])
	LiveStage.show_up(_lamp)
