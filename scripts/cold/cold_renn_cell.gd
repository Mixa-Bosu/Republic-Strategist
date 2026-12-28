class_name ColdRennCell
extends RefCounted
## General Renn in the Mixoo-1's brig (story/cold/brig): on a stool close to
## the bars, his hands on his lap, his coat without a crease. One cold light on
## his face, the bars turned down, so that you see who you're talking to.
##
##   [do renn up]           he gets up and stands at the bars        [wait_cue renn_up]
##   [do renn lens 1.8]     how bright his glass is (1 = as always), and it goes there softly
##   [do renn smile 0.5]    the corners of his mouth ([do renn worry 0.2])
##
## marks: renn_front (you, close before the bars), renn_side (somebody beside you)

## A bar of light that burns low: hot along its middle, red at its edges.
const BAR := "
shader_type spatial;
render_mode unshaded, shadows_disabled;
void fragment() {
	float k = pow(clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.2);
	float beat = 0.94 + 0.06 * sin(TIME * 37.0) * sin(TIME * 5.1);
	ALBEDO = mix(vec3(0.42, 0.035, 0.006), vec3(1.25, 0.42, 0.13), k) * beat;
}
"
const SEAT := Vector3(0.03, 0.13, 0.07)       # his stool, from the middle of the cell

const STEP := 0.43                            # from the stool to where he stands before them: up, and one step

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


func _init(place: LivePlace, brig: Node3D, cell: Vector3, bars: Node3D, bars_lamp: Light3D) -> void:
	p = place
	var up: Node3D = brig
	at = Transform3D(Basis(Vector3.UP, deg_to_rad(11.0)), cell + SEAT)      # (turned to where you'll stand: he sees you between two bars, and you him)
	p.mark("renn_front", cell + Vector3(0.38, 0, 1.52), 194.0)      # (your toes just clear of the ring the cage stands on)
	p.mark("renn_side", cell + Vector3(1.16, 0, 1.36), 220.0)
	var steel := VetKit.worn(Color("3a414a"), 0.4, 0.5, 0.5, 0.6, 0.0)
	var seat := VetKit.lathe(up, [[0.0, 0.0], [0.15, 0.0], [0.15, 0.02], [0.05, 0.05], [0.05, 0.345], [0.17, 0.385], [0.17, 0.42], [0.0, 0.42]], steel, Vector3.ZERO, 28)
	seat.transform = up.transform.affine_inverse() * at.translated(Vector3(0, 0, -0.03))
	seat.layers = 0
	RoomDressing._set_layer(seat, RoomDressing.ANNEX_LAYER)
	# (the cell has a floor of its own, a step up)
	var under := p.floor_at
	p.floor_at = func(q: Vector2) -> float:
		return SEAT.y if absf(q.x - cell.x) < 0.8 and absf(q.y - cell.z) < 0.8 else (float(under.call(q)) if under.is_valid() else 0.0)
	renn = VetAboardRenn.make(p, at)
	m = ShipCaller.take_in(p.stage, "renn", renn, 1.24)
	m.under = ColdRennActs.SITS_UNDER
	m.pose = "sitting_idle"
	m._stand(0.0)
	hands = ShipHands.on_rig(renn)
	ColdRennActs.fold(hands, 0.01)
	# (the bars burn low: what's behind them is what you've come to see)
	if bars != null:
		var low := CineKit.shader_mat(BAR)
		for b: MeshInstance3D in bars.find_children("*", "MeshInstance3D", true, false) + ([bars] if bars is MeshInstance3D else []):
			for i in b.mesh.get_surface_count():
				b.set_surface_override_material(i, low)
	if bars_lamp != null:
		bars_lamp.light_energy = 0.55
	for l: SpotLight3D in up.find_children("*", "SpotLight3D", false, false):
		if l.light_energy > 5.0:
			l.light_energy = 1.9          # (the one straight over him: it cuts a face like his to pieces)
	_light = ShipKit.spot(p, cell + Vector3(-0.85, 2.15, 1.95), cell + Vector3(0.05, 1.30, 0.20), Color("cfdcff"), 4.3, 15.0, 3.6, false)
	_light.light_cull_mask = bars_lamp.light_cull_mask if bars_lamp != null else 0xFFFFF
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
	# (first the hands, then the step: the other way round one of them swings out through the bars)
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
