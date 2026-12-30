class_name RunDisguise
extends RunHunter
## A commando droid in a trooper's armour. What one sees is a trooper's model.
## While it keeps up the act he stands there with his rifle, turns round and
## waves. When the act is over, the droid under him moves, and every bone of his
## goes the way the droid's does. When it goes down the helmet comes off, and
## there is a droid's head in it.
##
##   var d := part.put(squad, "fraud", at, deg) as RunDisguise
##   d.turns_to(yaw); d.waves(); d.looks_away(); d.bares()

enum {STANDS = 60, TURNS, FACES}

const WAVE := 2.1                 ## seconds, the same every time
const TURN := 1.7
const AWAY := 165.0               ## degrees its head goes round
const LEGS := 0.946               ## a trooper's legs beside a droid's
const ROLLS := 0.145              ## the helmet, half as thick as it is
const HAND := "ValveBiped.Bip01_R_Hand"
const EYES := Vector3(0.036, 0.128, 0.160)     ## from his head bone as he stands: right, up, ahead

var man: TrooperRig
var rifle: Node3D                 ## the one it had, once it has let go of it
var helmet: Node3D
var _under: Node3D                # the droid's own head
var _rag: Ragdoll
var _skin: Laid
var _pairs: Array = []            # [his bone, the droid's]
var _turns: Array[Quaternion] = []
var _hips := Vector3.ZERO
var _held := Transform3D.IDENTITY   # the sword, from the droid's hand
var _own := 0.0                   # 1: he moves as the droid does
var _own_to := 0.0
var _from_yaw := 0.0
var _to_yaw := 0.0
var _wave_at := -1.0
var _neck := 0.0                  # how far round his head is, radians
var _neck_t := -1.0
var _glare := 0.0
var _shines: Array[MeshInstance3D] = []
var _gleams: Array[StandardMaterial3D] = []
var _straight := {}                   # his left fingers, straight
var _hat := {}                    # the helmet on its way: {at, v, turn, dead}


## Comes after everything else that moves his bones.
class Laid extends SkeletonModifier3D:
	var of: RunDisguise

	func _process_modification_with_delta(_delta: float) -> void:
		if of != null:
			of._dresses(get_skeleton())


func setup(part: Node3D, of: RunSquad, _what: String, at: Vector3, deg: float, r: DroidRig = null) -> RunDroid:
	super(part, of, "blade", at, deg, r)
	DroidWreck.cut(rig)
	for m: MeshInstance3D in rig._model.find_children("*", "MeshInstance3D", true, false):
		m.visible = false
	_head.visible = false
	_sword_shows(false)
	man = RidgeMen.make(land, "hand", {"gun": "dc15s", "set": "loco", "mud": 0.0})
	man.drive("idle", 1.0, 0.0)
	var a := rig._sk
	var b := man.skeleton()
	for i in b.get_bone_count():
		var j := a.find_bone(b.get_bone_name(i))
		if j != -1:
			_pairs.append([i, j])
			_turns.append(a.get_bone_rest(j).basis.get_rotation_quaternion())
	_hips = a.get_bone_rest(0).origin
	a.skeleton_updated.connect(_reads)
	_skin = Laid.new()
	_skin.of = self
	b.add_child(_skin)
	b.skeleton_updated.connect(_follows)
	_eyes_in_there()
	mode = STANDS
	_stands_there()
	return self


## It keeps up the act: nobody has to have seen through it to come near.
func unaware() -> bool:
	return acts() or super()


func acts() -> bool:
	return mode in [STANDS, TURNS, FACES]


func turns_to(deg: float) -> void:
	_from_yaw = yaw
	_to_yaw = deg
	_go(TURNS)


func waves() -> void:
	_wave_at = 0.0
	Sfx.play_from("armour_move", land, pos + Vector3.UP * 1.3, -8.0, 0.0)


## His head goes on turning.
func looks_away() -> void:
	_neck_t = 0.0


## The act is over.
func bares() -> void:
	if not acts():
		return
	_lets_go_rifle(Vector3(sin(yaw + 1.2), 0, cos(yaw + 1.2)))
	_sword_shows(true)
	_own_to = 1.0
	_notices = 1.0
	Sfx.play_from("blade_swing", land, middle(), -2.0, 0.05, 1.2)
	_has_you()


# ================================================================ a frame

func tick(dt: float) -> void:
	if _wave_at >= 0.0:
		_wave_at += dt
		if _wave_at > WAVE:
			_wave_at = -1.0
	_own = move_toward(_own, _own_to, dt / 0.28)
	if acts():
		t += dt
		t_all += dt
		vel = Vector3.ZERO
		_plays(dt)
		_place()
	else:
		super(dt)
		_neck = move_toward(_neck, 0.0, 9.0 * dt)
	_stands_there()
	_gleam(dt)
	if not _hat.is_empty():
		_hat_rolls(dt)


func _plays(dt: float) -> void:
	rig.drive("idle", 1.0, 0.0)
	if _neck_t >= 0.0:
		_neck_t += dt
		# (in two goes, the second further than a neck allows)
		_neck = deg_to_rad(AWAY) * (0.42 * smoothstep(0.0, 0.7, _neck_t) + 0.58 * smoothstep(1.15, 2.3, _neck_t))
	if mode != TURNS:
		man.drive("idle", 1.0, 0.25)
		return
	var k := clampf(t / TURN, 0.0, 1.0)
	var way := angle_difference(_from_yaw, _to_yaw)
	yaw = _from_yaw + way * (k * k * (3.0 - 2.0 * k))
	man.drive("turn_90_left" if way > 0.0 else "turn_90_right", 0.98 * 2.0 / TURN, 0.2)
	if k >= 1.0:
		yaw = _to_yaw
		_go(FACES)


func _stands_there() -> void:
	if man == null or _rag != null:
		return
	man.position = pos
	man.rotation.y = yaw


func _sword_shows(yes: bool) -> void:
	var s := (rig as BladeRig)._sword
	if s != null:
		s.visible = yes


# ================================================================ his bones

## What the droid's bones do now.
func _reads() -> void:
	var a := rig._sk
	for i in _pairs.size():
		_turns[i] = a.get_bone_pose_rotation(_pairs[i][1])
	_hips = a.get_bone_pose_position(0)
	var s := (rig as BladeRig)._sword
	if s != null and s.is_inside_tree():
		_held = _bone(a, HAND).affine_inverse() * s.global_transform


static func _bone(sk: Skeleton3D, called: String) -> Transform3D:
	return (sk.global_transform * sk.get_bone_global_pose(sk.find_bone(called))).orthonormalized()


func _dresses(sk: Skeleton3D) -> void:
	if man == null or sk == null:
		return
	if _wave_at >= 0.0:
		_waves(sk, smoothstep(0.0, 0.38, _wave_at) * (1.0 - smoothstep(WAVE - 0.42, WAVE, _wave_at)))
	if _own > 0.0:
		for i in _pairs.size():
			var b: int = _pairs[i][0]
			sk.set_bone_pose_rotation(b, sk.get_bone_pose_rotation(b).slerp(_turns[i], _own))
		var a := rig._sk
		var from := (_hips - a.get_bone_rest(0).origin)
		var to_man := (man.global_transform.basis.inverse() * sk.global_transform.basis).inverse() * (rig.global_transform.basis.inverse() * a.global_transform.basis)
		sk.set_bone_pose_position(0, sk.get_bone_pose_position(0).lerp(sk.get_bone_rest(0).origin + to_man * from * LEGS, _own))
	if absf(_neck) > 0.001:
		var up_ := (sk.global_transform.basis.inverse() * Vector3.UP).normalized()
		BodyLayer._turn(sk, sk.find_bone("ValveBiped.Bip01_Neck1"), Quaternion(up_, _neck * 0.2))
		BodyLayer._turn(sk, sk.find_bone("ValveBiped.Bip01_Head1"), Quaternion(up_, _neck * 0.8))


## His left arm up beside him, and the hand goes to and fro. (The skeleton's space.)
func _waves(sk: Skeleton3D, k: float) -> void:
	var ids := []
	var was := []
	for b: String in ["UpperArm", "Forearm", "Hand"]:
		ids.append(sk.find_bone("ValveBiped.Bip01_L_" + b))
		was.append(sk.get_bone_pose_rotation(ids[-1]))
	var turn := (man.global_transform.basis.inverse() * sk.global_transform.basis).orthonormalized().inverse()
	var swing := sin((_wave_at - 0.38) * TAU / 0.44) * 0.30
	var up_ := turn * Vector3(0.80, -0.42, 0.42).normalized()
	var fore := turn * Vector3(0.12 + swing, 1.0, 0.20).normalized()
	var at := func(i: int) -> Vector3: return sk.get_bone_global_pose(i).origin
	BodyLayer._turn(sk, ids[0], BodyLayer._arc((at.call(ids[1]) as Vector3) - (at.call(ids[0]) as Vector3), up_))
	BodyLayer._turn(sk, ids[1], BodyLayer._arc((at.call(ids[2]) as Vector3) - (at.call(ids[1]) as Vector3), fore))
	# (its palm to whoever looks)
	var x := fore
	var y := turn * Vector3(0, 0, -1)
	y = (y - x * y.dot(x)).normalized()
	BodyLayer._set_global(sk, ids[2], Basis(x, y, x.cross(y)).get_rotation_quaternion())
	for i in 3:
		sk.set_bone_pose_rotation(ids[i], (was[i] as Quaternion).slerp(sk.get_bone_pose_rotation(ids[i]), k))
	if _straight.is_empty():
		_opens(sk)
	for i: int in _straight:
		sk.set_bone_pose_rotation(i, sk.get_bone_pose_rotation(i).slerp(_straight[i], k))


## His fingers straight, as a clip has them.
func _opens(sk: Skeleton3D) -> void:
	var a := (load("res://assets/anims/life.res") as AnimationLibrary).get_animation("salute")
	for i in a.get_track_count():
		var b := String(a.track_get_path(i)).get_slice(":", 1)
		if a.track_get_type(i) == Animation.TYPE_ROTATION_3D and "L_Finger" in b:
			_straight[sk.find_bone(b)] = a.rotation_track_interpolate(i, 0.47)


## What hangs on him goes where his bones are.
func _follows() -> void:
	if man == null:
		return
	var sk := man.skeleton()
	var s := (rig as BladeRig)._sword
	if s != null and s.is_inside_tree() and _own > 0.0 and mode != OFF:
		s.global_transform = _bone(sk, HAND) * _held
	var head_ := _bone(sk, "ValveBiped.Bip01_Head1")
	for i in _shines.size():
		_shines[i].global_position = head_ * _eye_at[i]
	if _under != null:
		_under.global_transform = head_ * Transform3D(Basis.from_scale(Vector3.ONE * rig._sk.global_transform.basis.get_scale().x), Vector3.ZERO)
	if helmet != null and _hat.is_empty():
		helmet.global_transform = man.worn_at(helmet, "helmet")


# ================================================================ behind his visor

var _eye_at: Array[Vector3] = []

func _eyes_in_there() -> void:
	var sk := man.skeleton()
	var rest := (man._to_model * sk.get_bone_global_rest(sk.find_bone("ValveBiped.Bip01_Head1"))).basis.orthonormalized()
	for e: Array in [[-1.0, 0.10, Color(0.92, 0.96, 1.0)], [1.0, 0.10, Color(0.92, 0.96, 1.0)], [0.0, 0.42, Color(0.55, 0.72, 1.0)]]:
		var m := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2.ONE * float(e[1])
		m.mesh = q
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := RidgeTrenchDroid.glare(e[2])
		m.material_override = mat
		land.add_child(m)
		_shines.append(m)
		_gleams.append(mat)
		_eye_at.append(rest.inverse() * (EYES * Vector3(float(e[0]), 1, 1)))


func _gleam(dt: float) -> void:
	var want := 0.0 if mode == OFF or acts() and _neck_t < 2.45 else 1.0
	if want > 0.0 and _glare < 0.02:
		Sfx.play_from("switches", land, pos + Vector3.UP * 1.7, -4.0, 0.05, 1.3)
	_glare = lerpf(_glare, want, 1.0 - exp(-(11.0 if mode != OFF else 30.0) * dt))
	var c := land.get_viewport().get_camera_3d()
	if c == null:
		return
	var to := (c.global_position - _shines[2].global_position).normalized()
	var ahead := yaw + _neck
	var k := smoothstep(0.0, 0.5, to.dot(Vector3(sin(ahead), 0, cos(ahead)))) * _glare
	_gleams[0].albedo_color.a = k * 0.9
	_gleams[1].albedo_color.a = k * 0.9
	_gleams[2].albedo_color.a = k * 0.35


func _shine(_dt: float) -> void:
	pass


# ================================================================ hit

func thrown(way: Vector3, k := 2.4, secs := 0.5) -> void:
	bares()
	super(way, k, secs)


func _falls_apart(at: Vector3, way: Vector3, blown := false) -> void:
	var with_blade := not acts()
	_lets_go_rifle(way)
	_go(OFF)
	_wave_at = -1.0
	_neck_t = -1.0
	if rig.body != null:
		rig.body.aim_at = null
		rig.body.look_at = null
	var fx: BattleFx = up.fx
	var n := fx.get_child_count()
	fx.sparks(at, -way, 16, Color(1.0, 0.75, 0.35), 1.0)
	up.through_fog(n)
	Sfx.play_from("droid_break", land, at, -3.0, 0.07)
	var flat := Vector3(way.x, 0, way.z).normalized()
	var push := flat * minf(2.3, 0.6 + 1.6 * land.earth(pos + Vector3.UP * 0.8, flat, 2.0))
	push.y = 0.0 if not blown else 2.2
	if with_blade:
		_drops(push)
	_rag = Ragdoll.fall(man, push, func(p: Vector2) -> float: return land.lie(p.x, p.y), land.solids, blown)
	_rag.landed.connect(func(where: Vector3, _speed: float) -> void: Sfx.play_from("body_fall", land, where, -3.0, 0.08))
	up.after(0.34, _helmet_off.bind(flat))
	fell.emit(self)


## What it held falls beside him.
func _lets_go_rifle(way: Vector3) -> void:
	var g: Node3D = man._gun
	if rifle != null or g == null:
		return
	rifle = g.duplicate(0)
	land.add_child(rifle)
	rifle.global_transform = g.global_transform
	rifle.visible = true
	g.visible = false
	var from := rifle.global_transform
	var there := from.origin + Vector3(way.x, 0, way.z).normalized() * 0.35
	var p := land.keep_out(Vector2(there.x, there.z), 0.30, pos.y)
	there = Vector3(p.x, land.lie(p.x, p.y) + 0.045, p.y)
	var ahead := from.basis.z.normalized()
	var lies := (Basis(Vector3.UP, atan2(ahead.x, ahead.z) + 0.5) * Basis(Vector3.BACK, PI * 0.5)).get_rotation_quaternion()
	var was := from.basis.orthonormalized().get_rotation_quaternion()
	var size := from.basis.get_scale()
	var secs := sqrt(maxf(from.origin.y - there.y, 0.1) * 2.0 / 9.8)
	var it := rifle
	var tw := it.create_tween()
	tw.tween_method(func(k: float) -> void:
		it.global_transform = Transform3D(Basis(was.slerp(lies, k)).scaled_local(size), Vector3(lerpf(from.origin.x, there.x, k), lerpf(from.origin.y, there.y, k * k), lerpf(from.origin.z, there.z, k))), 0.0, 1.0, secs)
	tw.tween_callback(func() -> void: Sfx.play_from("hit_metal", land, there, -6.0, 0.1, 1.2))


# ================================================================ what was under it

func _helmet_off(flat: Vector3) -> void:
	if man == null or helmet != null:
		return
	helmet = man.take_off("helmet")
	if helmet == null:
		return
	land.add_child(helmet)
	helmet.global_transform = man.global_transform
	man.wear(false)
	for m: MeshInstance3D in man._model.find_children("*", "MeshInstance3D", true, false):
		var called := String(m.name).to_lower()
		if called.contains("head") or called.contains("hair"):
			m.visible = false
	var piece: Dictionary = DroidWreck.cut(rig).get("head", {})
	if not piece.is_empty():
		_under = Node3D.new()
		var m := MeshInstance3D.new()
		m.mesh = piece.mesh
		var skins := {}
		for x: MeshInstance3D in rig._model.find_children("*", "MeshInstance3D", true, false):
			skins[String(x.name)] = x
		for s in (piece.from as Array).size():
			var src: MeshInstance3D = skins.get(piece.from[s][0])
			var was := src.get_active_material(int(piece.from[s][1])) as BaseMaterial3D if src != null else null
			if was != null:
				# (nobody at home any more)
				var dead := was.duplicate() as BaseMaterial3D
				dead.emission_energy_multiplier *= 0.04
				m.set_surface_override_material(s, dead)
		_under.add_child(m)
		land.add_child(_under)
	Sfx.play_from("helmet_on", land, pos + Vector3.UP * 0.9, -4.0, 0.05, 0.9)
	await man.skeleton().skeleton_updated
	if helmet == null or not is_instance_valid(helmet):
		return
	helmet.global_transform = man.worn_at(helmet, "helmet")
	var high: float = (helmet.get_meta("size") as Vector3).y * 0.5
	var mid := helmet.global_transform * Vector3(0, high, 0)
	_hat = {"at": mid, "high": high, "v": flat.rotated(Vector3.UP, 0.7 * _side) * 1.9 + Vector3.UP * 1.0, "turn": helmet.global_transform.basis.orthonormalized().get_rotation_quaternion(), "still": 0.0}


func _hat_rolls(dt: float) -> void:
	if float(_hat.still) >= 1.0:
		return
	var v: Vector3 = _hat.v
	var at: Vector3 = _hat.at
	v.y -= 9.8 * dt
	at += v * dt
	var q := land.keep_out(Vector2(at.x, at.z), ROLLS + 0.04, pos.y)
	if q.distance_to(Vector2(at.x, at.z)) > 0.002:
		var out := (q - Vector2(at.x, at.z)).normalized()
		var into := Vector2(v.x, v.z).dot(out)
		if into < 0.0:
			v -= Vector3(out.x, 0, out.y) * into * 1.35
		at.x = q.x
		at.z = q.y
	var ground := land.lie(at.x, at.z) + ROLLS
	var flat := Vector3(v.x, 0, v.z)
	if at.y <= ground:
		at.y = ground
		if v.y < -0.7:
			Sfx.play_from("hit_armour", land, at, clampf(-10.0 - 3.0 / v.y, -12.0, -4.0), 0.1, 1.2)
		v.y = -v.y * 0.32 if v.y < -0.5 else 0.0
		flat = flat.move_toward(Vector3.ZERO, 1.15 * dt)
	var go := flat.length()
	if go > 0.02:
		_hat.turn = (Quaternion(Vector3.UP.cross(flat / go), go * dt / ROLLS) * (_hat.turn as Quaternion)).normalized()
	elif v.y == 0.0:
		# (it tips over onto its side)
		_hat.still = minf(1.0, float(_hat.still) + dt / 0.35)
		var b := Basis(_hat.turn as Quaternion)
		var side := b.y
		side.y = 0.0
		if side.length() > 0.05:
			_hat.turn = (Quaternion.IDENTITY.slerp(BodyLayer._arc(b.y, side), 1.0 - exp(-9.0 * dt)) * (_hat.turn as Quaternion)).normalized()
	_hat.v = Vector3(flat.x, v.y, flat.z)
	_hat.at = at
	helmet.global_transform = Transform3D(Basis(_hat.turn as Quaternion), at) * Transform3D(Basis.IDENTITY, Vector3(0, -float(_hat.high), 0))


func away() -> void:
	super()
	if _rag != null and is_instance_valid(_rag):
		_rag.clear_up()
	for n: Variant in [man, helmet, _under, rifle] + _shines:
		if is_instance_valid(n):
			(n as Node).queue_free()
	man = null
	helmet = null
	_under = null
	rifle = null
