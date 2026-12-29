class_name ColdRennCell
extends RefCounted
## General Renn in the Mixoo-1's brig (story/cold/brig): on a stool close to
## his shield, his hands on his lap, his coat without a crease. One cold light on
## his face, the shield turned down, so that you see who you're talking to.
##
##   [do renn up]           he gets up and stands at the shield      [wait_cue renn_up]
##   [do renn lens 1.8]     how bright his glass is (1 = as always), and it goes there softly
##   [do renn smile 0.5]    the corners of his mouth ([do renn worry 0.2])
##
## marks: renn_front (you, close before the shield), renn_side (somebody beside you)

const SEAT := Vector3(0.03, 0.058, -0.77)     # his stool, from the middle of the shield

const STEP := 0.43                            # from the stool to where he stands before it: up, and one step
const LOW := 0.45                             # how bright it is

var p: LivePlace
var renn: TrooperRig
var m: ShipCaller
var hands: ShipHands
var at: Transform3D
var _t := 0.0
var _up := -1.0
var _steps := -1.0
var _folds := -1.0
var _lens := 1.0
var _lens_to := 1.0
var _light: SpotLight3D
var _on := Vector3.INF


func _init(place: LivePlace, brig: BrigSet) -> void:
	p = place
	at = Transform3D(Basis(Vector3.UP, deg_to_rad(11.0)), BrigSet.AT + SEAT)      # (turned to where you'll stand)
	p.mark("renn_front", BrigSet.before(0.38, 0.68), 194.0)
	p.mark("renn_side", BrigSet.before(1.16, 0.52), 220.0)
	var steel := VetKit.worn(Color("3a414a"), 0.4, 0.5, 0.5, 0.6, 0.0)
	var seat := VetKit.lathe(brig, [[0.0, 0.0], [0.15, 0.0], [0.15, 0.02], [0.05, 0.05], [0.05, 0.345], [0.17, 0.385], [0.17, 0.42], [0.0, 0.42]], steel, Vector3.ZERO, 28)
	seat.transform = brig.transform.affine_inverse() * at.translated(Vector3(0, 0, -0.03))
	seat.layers = 0
	RoomDressing._set_layer(seat, RoomDressing.ANNEX_LAYER)
	renn = VetAboardRenn.make(p, at)
	m = ShipCaller.take_in(p.stage, "renn", renn, 1.24)
	m.under = ColdRennActs.SITS_UNDER
	m.pose = "sitting_idle"
	m._stand(0.0)
	hands = ShipHands.on_rig(renn)
	ColdRennActs.fold(hands, 0.01)
	# (his shield burns low: what's behind it is what you've come to see)
	brig.cells.keep(BrigSet.CELL, "renn", LOW)
	for l: SpotLight3D in (brig.cells.rows[BrigSet.CELL].node as Node3D).find_children("*", "SpotLight3D", true, false):
		l.light_energy = 1.3          # (the one over the door: it cuts a face like his to pieces)
	_light = ShipKit.spot(p, BrigSet.before(-0.85, 1.11, 2.15), BrigSet.before(0.05, -0.64, 1.30), Color("cfdcff"), 4.3, 15.0, 3.6, false)
	_light.light_cull_mask = 1 << (RoomDressing.ANNEX_LAYER - 1)
	VetAboardRenn.pale(renn, 0.52)


func tick(dt: float) -> void:
	_t += dt
	VetAboardRenn.spare_bones(renn)
	ColdRennActs.eye_up(m, renn)
	# (his lamp stays on his face)
	var face := p.to_local(VetAboardRenn.head(renn).origin) + Vector3(0, 0.04, 0)
	_on = face if _on == Vector3.INF else _on.lerp(face, 1.0 - exp(-3.5 * dt))
	_light.look_at_from_position(_light.position, _on)
	if absf(_lens - _lens_to) > 0.001:
		_lens = move_toward(_lens, _lens_to, dt * 0.9)
		VetAboardRenn.lens(renn, _lens)
	if _up >= 0.0:
		_up += dt
		if ColdRennActs.rises(m, renn, at, _up):
			_up = -1.0
			_folds = 0.0
			ColdRennActs.fold_standing(hands, 0.7)
	# (first the hands, then the step: the other way round one of them swings out through the shield)
	if _folds >= 0.0:
		_folds += dt
		if _folds > 0.62:
			_folds = -1.0
			_steps = 0.0
			m.go([at * Vector3(0, 0, STEP)], null)
	if _steps >= 0.0:
		_steps += dt
		if _steps > 0.3 and m.doing == LiveMan.STAND or _steps > 3.0:
			_steps = -1.0
			p.done.emit("renn_up")


func cue(args: Array) -> void:
	var k := float(args[1]) if args.size() > 1 else 1.0
	match String(args[0]) if not args.is_empty() else "":
		"up":
			ColdRennActs.get_up(m, renn)
			hands.free_up()
			_up = 0.0
		"lens":
			_lens_to = k
		"smile":
			VetAboardRenn.face(renn).smile = k
		"worry":
			VetAboardRenn.face(renn).worry = k
