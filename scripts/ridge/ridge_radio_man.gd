class_name RidgeRadioMan
extends RefCounted
## A man on a crate at the set: the handset at his ear in his right hand, the
## key under his fingers, the edge of his blanket in his left. It's Rook both
## times: as a private, and years later when he sits down to it again (without).
##
##   var m := RidgeRadioMan.new(place, rig, seat, set_at)
##   m.talks = true                 the key is down
##   m.looks_at = some point        else he looks at nothing in particular
##   m.up_to_here = 1.0             pulls the blanket up to his chin
##   m.tick(delta)

## On his model as it stands at rest: his right ear, his mouth, and where the
## mouthpiece is while he only listens.
const EAR := Vector3(-0.112, 1.635, 0.040)
const MOUTH := Vector3(-0.052, 1.520, 0.158)
const AWAY := Vector3(-0.082, 1.492, 0.132)
const HOLDS := Vector3(0.160, 1.365, 0.202)        # his left hand on the blanket's edge
const CHIN := Vector3(0.022, 1.450, 0.228)         # and where it is when it's pulled up to here

const LAP := Vector3(-0.135, 1.270, 0.300)         # the handset when he isn't using it
const ELBOW := Vector3(-0.300, 1.120, 0.130)       # and his right elbow with it at his ear, for the way his forearm comes
const LEANS := 38.0            ## degrees his fingers lie along the bar towards its ear, at most: so his wrist stays straight
const TAKES_IT := 1.75         ## seconds from the moment he reaches for it till it's at his ear,
const GRIPS := 0.42            ## and how much of them till his hand is shut round it

var place: LiveSet
var rig: TrooperRig
var body: CrewBody
var hands := CrewHands.new()
var phone := {}                ## RidgeKit.handset
var blanket: MeshInstance3D    ## round his shoulders, or null
var talks := false
var looks_at := Vector3.INF
var bow := 11.0                ## degrees he sits bent over it
var up_to_here := 0.0
var rests := false             ## the handset's down in front of him: he's talking to somebody here
var free := false              ## he has put it down (something else moves him now)
var cord_to := Vector3.INF     ## where the cord is plugged in (world)
var _lies := Transform3D.IDENTITY  # where the handset lies till he picks it up (puts_down),
var _lift := 1.0               # and how much of the way it has come from there
var _k := 0.0                  # how much it's at his mouth
var _press := 0.0              # how far the key is down
var _pull := 0.0
var _rest := 0.0
var _cord: MeshInstance3D
var _cord_mesh := ImmediateMesh.new()
var _cord_mat: Material
var _sway := Vector3.ZERO


func _init(p: LiveSet, r: TrooperRig, seat: Transform3D, plug: Vector3, wrapped := true) -> void:
	place = p
	rig = r
	cord_to = plug
	rig.transform = seat
	rig.play_anim("sitting_idle", 0.0, 0.0)
	body = CrewBody.on_rig(rig)
	body.still = true
	body.after = _posed
	phone = RidgeKit.handset(p, p)
	if wrapped:
		blanket = RidgeKit.blanket()
		p.add_child(blanket)
	_cord = MeshInstance3D.new()
	_cord.mesh = _cord_mesh
	_cord.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cord_mat = LiveSet.worn(Color("17181a"), 0.5, 0.4, 0.7, 0.0, 0.0, true)
	p.add_child(_cord)


func tick(delta: float) -> void:
	_k = lerpf(_k, 1.0 if talks else 0.0, 1.0 - exp(-9.0 * delta))
	_press = lerpf(_press, 1.0 if talks else 0.0, 1.0 - exp(-30.0 * delta))
	_pull = lerpf(_pull, up_to_here, 1.0 - exp(-4.5 * delta))
	_rest = move_toward(_rest, 1.0 if rests else 0.0, delta / 0.8)
	body.gaze = looks_at
	body.bow = lerpf(body.bow, bow - 3.0 * _k, 1.0 - exp(-3.0 * delta))


func _posed(delta: float) -> void:
	if free:
		hands.apply(rig, delta)
		return
	var me := rig.global_transform
	var h := me.affine_inverse() * body.head
	var ear := h * EAR
	var mouth := h * AWAY.lerp(MOUTH, _k)
	var y := (ear - mouth).normalized()
	var z := (h.basis * Vector3(-0.86, -0.12, 0.42))
	z = (z - y * z.dot(y)).normalized()
	var x := y.cross(z)
	var mid := (ear + mouth) * 0.5
	var at := Transform3D(Basis(x, y, z), mid)
	var rest := smoothstep(0.0, 1.0, _rest)
	if rest > 0.0:
		var b := me.affine_inverse() * body.back
		var up := (b.basis * Vector3(-0.34, 0.80, 0.50)).normalized()
		var front := (b.basis * Vector3(-0.72, -0.10, 0.69))
		front = (front - up * front.dot(up)).normalized()
		at = at.interpolate_with(Transform3D(Basis(up.cross(front), up, front), b * LAP), rest)
		x = at.basis.x
		y = at.basis.y
		z = at.basis.z
		mid = at.origin
	var reaches := 0.5
	if _lift < 1.0:
		# (his hand's on it first, then it comes up)
		_lift = minf(1.0, _lift + delta / TAKES_IT)
		reaches = GRIPS * TAKES_IT * 0.92
		var up_ := smoothstep(GRIPS, 1.0, _lift)
		at = (me.affine_inverse() * _lies).interpolate_with(at, up_)
		at.origin += Vector3(0, 0.05, 0.06) * sin(PI * up_)
		x = at.basis.x
		y = at.basis.y
		z = at.basis.z
		mid = at.origin
	(phone.node as Node3D).global_transform = me * at
	(phone.key as Node3D).position.z = -0.006 + 0.005 * _press
	var c := me.affine_inverse() * body.back
	hands.on("r", "phone", [mid + z * 0.027 - y * 0.012, round_it(at.basis, mid - c * ELBOW), -z, 0.62 + 0.06 * _press], reaches)
	if blanket != null:
		var pull := smoothstep(0.0, 1.0, _pull)
		blanket.global_transform = body.back
		(blanket.material_override as ShaderMaterial).set_shader_parameter("pull", pull)
		hands.on("l", "blanket", [c * HOLDS.lerp(CHIN, pull), c.basis * Vector3(-0.80, 0.42, 0.42).lerp(Vector3(-0.72, 0.66, 0.2), pull), c.basis * Vector3(-0.35, -0.10, -0.93).lerp(Vector3(-0.3, -0.35, -0.88), pull), 0.86], 0.6)
	hands.apply(rig, delta, {"phone": Vector3(0.22, -1.0, 0.12), "blanket": Vector3(0.24, -1.0, 0.05)})
	_cord_shape(me * (at * Vector3(0, -0.10, 0.012)), delta)


## Which way his fingers lie as they close round the bar of a handset that lies
## like `b`. His thumb is always at the ear of it: a hand that takes it the
## other way round has its wrist bent right back. `arm`: the way his forearm comes.
static func round_it(b: Basis, arm: Vector3) -> Vector3:
	var a := deg_to_rad(LEANS) * clampf(arm.normalized().dot(b.y.normalized()) * 1.25, -0.2, 1.0)
	return (b.x.normalized() * cos(a) + b.y.normalized() * sin(a)).normalized()


## The cord from the mouthpiece down to the set: it hangs, and swings a little
## when he moves.
func _cord_shape(from: Vector3, delta: float) -> void:
	_cord_mesh.clear_surfaces()
	if cord_to == Vector3.INF:
		return
	var a := _cord.to_local(from)
	var b := _cord.to_local(cord_to)
	var low := (a + b) * 0.5 + Vector3(0, -0.20, 0) + (b - a).cross(Vector3.UP).normalized() * 0.03
	_sway = _sway.lerp(low, 1.0 - exp(-6.0 * delta)) if _sway != Vector3.ZERO else low
	low = _sway
	var pts := PackedVector3Array()
	for i in 19:
		var u := i / 18.0
		pts.append(a * (1.0 - u) * (1.0 - u) + low * 2.0 * u * (1.0 - u) + b * u * u)
	_cord_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _cord_mat)
	for i in 18:
		var way := (pts[i + 1] - pts[i]).normalized()
		var next := (pts[mini(i + 2, 18)] - pts[mini(i + 1, 17)]).normalized()
		for k in 5:
			var q := []
			for e in [[pts[i], way, k], [pts[i + 1], next, k], [pts[i], way, k + 1], [pts[i + 1], next, k + 1]]:
				var s: Vector3 = (e[1] as Vector3).cross(Vector3.FORWARD).normalized()
				var t: Vector3 = s.cross(e[1])
				var n: Vector3 = s * cos(TAU * int(e[2]) / 5.0) + t * sin(TAU * int(e[2]) / 5.0)
				q.append([e[0] + n * 0.0042, n])
			for v in [0, 1, 2, 2, 1, 3]:
				_cord_mesh.surface_set_normal(q[v][1])
				_cord_mesh.surface_add_vertex(q[v][0])
	_cord_mesh.surface_end()


## The handset lies there and his hands are his own, until he picks it up.
func puts_down(where: Transform3D) -> void:
	_lies = where
	_lift = 0.0
	free = true
	hands.free_up()
	(phone.node as Node3D).global_transform = where
	_cord_shape(where * Vector3(0, -0.10, 0.012), 1.0)


func picks_up(at_once := false) -> void:
	free = false
	_lift = 1.0 if at_once else 0.0


## He lets it all go: the handset drops onto the table, his hands are his own.
func lets_go(table: Transform3D) -> void:
	free = true
	hands.free_up()
	(phone.node as Node3D).global_transform = table
	_cord_shape(table * Vector3(0, -0.10, 0.012), 1.0)
