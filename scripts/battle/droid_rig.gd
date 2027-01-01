class_name DroidRig
extends Node3D
## A battle droid: the rigged GMod droids (assets/models/droid_b1.fbx,
## droid_b2.fbx, on the clone's ValveBiped skeleton) playing the Lite Rifle
## Pack, retargeted onto each droid by tools/bake_anims.gd. Without those files:
## the one-piece B1 (b1_droid.glb) rocked about in code, else one built from
## simple shapes. Same states as TrooperRig so the battle can treat both alike.

enum { IDLE, RUN, AIM }

var state := IDLE
var _parts := {}
var _t := randf() * 10.0
var _recoil := 0.0
var _pushed := 0.0               # how much of that his whole body has given way to
var _aim_blend := 0.0
var _run_blend := 0.0


const MODELS := ["res://assets/models/b1_droid.glb", "res://assets/models/b1_droid.gltf"]
const HEIGHT := 1.91
const MODEL_TURN := 0.0   # degrees to spin the model if it faces the wrong way

var _body: Node3D        # the one-piece model, when there is one

## The rigged droids: model, clips, height (B1s 1.91 m, B2s a head taller and broader).
const RIGGED := {
	"b1": {"model": "res://assets/models/droid_b1.fbx", "anims": "res://assets/anims/droid_b1.res", "height": 1.91},
	"b2": {"model": "res://assets/models/droid_b2.fbx", "anims": "res://assets/anims/droid_b2.res", "height": 2.05},
	# These are on the B1's bones, with their own paint.
	"tactical": {"model": "res://assets/models/droid_tactical.glb", "anims": "res://assets/anims/droid_tactical.res", "height": 1.95, "own_paint": true, "gun": true},
	"commando": {"model": "res://assets/models/droid_commando.glb", "anims": "res://assets/anims/droid_commando.res", "height": 1.91, "own_paint": true, "gun": true},
	"blade": {"model": "res://assets/models/droid_commando.glb", "anims": "res://assets/anims/droid_commando.res", "height": 1.91, "own_paint": true},
	"radio": {"model": "res://assets/models/droid_b1.fbx", "anims": "res://assets/anims/droid_b1.res", "height": 1.91, "gun": true},
	"sharp": {"model": "res://assets/models/droid_b1.fbx", "anims": "res://assets/anims/droid_b1.res", "height": 1.91, "gun": true},
	"droideka": {"model": "res://assets/models/droid_droideka.glb", "anims": "res://assets/anims/droid_droideka.res", "height": 1.71, "own_paint": true},
}
const CLIP_FOR := {IDLE: "idle", RUN: "run_forward", AIM: "idle_aiming"}
## The droid materials (converted from the addon's VTFs):
## droid_<variant>_<material>.jpg, else the plain droid_<material>.jpg. A
## variant only ships the sheets it changes. Without any texture: flat paint
## per material [colour, metal, rough].
const PAINT := {
	"b1_body": ["c7ae84", 0.25, 0.55], "b1_head": ["c7ae84", 0.25, 0.55], "b1_backpack": ["a8916a", 0.25, 0.6],
	"b2_battledroid": ["6d7682", 0.45, 0.45],
}
## B2 bodygroups: the plain hand (the cannon arm is a variant). A radio droid
## has its set where a B1's backpack goes.
const HIDE := {"b2": ["cgi_b2_cannon"], "radio": ["b1_backpack"]}

static var _anim_libs := {}
var kind := ""                 ## "b1" or "b2" when rigged
var variant_used := ""         ## the paint it got ("" = plain)
var _sk: Skeleton3D
var _player: AnimationPlayer
var _clip_state := -1
var _dying := false
var _gun: Node3D
var _hand_r := -1
var _hand_l := -1
var _arm_r := []               # upper arm and forearm
var _arm_l := []
var _model: Node3D
var _to_model := Transform3D.IDENTITY   # from the skeleton to this (Boots)
var _model_z := 0.0
var _drive := ""               # the clip his Fighter has him play ("" = by `state`)
var _drive_speed := 1.0
var _drive_blend := 0.2
var body: BodyLayer            # his back, head and gun arm, on top of the clip


## Paint jobs per world: [variant, weight]; "" is the plain tan B1. Commanders
## wear OOM yellow everywhere.
const WORLD_LOOK := {
	"geonosis": [["", 6], ["geonosis", 3], ["pointrain", 1]],
	"mygeeto": [["snow", 1]],
	"kamino": [["marine", 1]],
	"ship": [["security", 6], ["pilot", 4]],
	"umbara": [["rc", 1]],
	"felucia": [["", 7], ["aat", 3]],
	"kashyyyk": [["", 7], ["aat", 3]],
	"mimban": [["", 6], ["aat", 3], ["training", 1]],
}
const WORLD_LOOK_B2 := {
	"mygeeto": [["snow", 1]],
	"felucia": [["camo", 1]],
	"kashyyyk": [["camo", 1]],
	"mimban": [["camo", 1]],
}
## A planet that wins over its biome: Geonosis itself is all rust paint, while
## the other desert worlds (Anaxes, Tatooine...) keep mostly plain tan droids.
const PLANET_LOOK := {
	"geonosis": [["geonosis", 7], ["pointrain", 3]],
}
## Every paint there is, for anyone who wants to set t.droid_look by hand.
const LOOKS_B1 := ["", "aat", "commander", "geonosis", "heavy", "marine", "oom10", "pilot", "pointrain", "rc", "security", "snow", "training"]
const LOOKS_B2 := ["", "camo", "rocket", "snow", "training"]


## Which paint a droid wears on this world: t.droid_look wins, then OOM yellow
## for B1 commanders, then the planet's own (PLANET_LOOK) or the world's
## (WORLD_LOOK); B2s with no world paint are sometimes the rocket kind.
static func variant_for(t: Dictionary, world: String, planet: String = "") -> String:
	var k := kind_for(t)
	if t.has("droid_look"):
		return String(t.droid_look)
	if k == "b1" and String(t.get("rank", "private")) != "private" and not t.get("boss", false):
		return "commander"
	var table: Array = WORLD_LOOK_B2.get(world, []) if k == "b2" else PLANET_LOOK.get(planet, WORLD_LOOK.get(world, []))
	if table.is_empty():
		return ""
	var total := 0
	for e in table:
		total += int(e[1])
	var r := randi() % total
	for e in table:
		r -= int(e[1])
		if r < 0:
			return String(e[0])
	return ""


## What a droid unit is: "b2" for super battle droids, "commando", "blade" (one
## with a vibrosword), "droideka" or "tactical" (see DroidKinds), else "b1". Their generals are tactical droids.
static func kind_for(t: Dictionary) -> String:
	if String(t.get("model", "")) != "":
		return String(t.model)
	if t.get("boss", false) or "tactical droid" in String(t.get("name", "")).to_lower():
		return "tactical"
	return "b2" if "super battle" in String(t.get("name", "")).to_lower() else "b1"


static func create(commander: bool, hutt: bool = false, pirate: bool = false, droid_kind: String = "b1", variant: String = "") -> DroidRig:
	var d: DroidRig
	match droid_kind:
		"droideka":
			d = DroidekaRig.new()
		"blade":
			d = BladeRig.new()
		"radio":
			d = RadioRig.new()
		"sharp":
			d = SharpRig.new()
		"rocket":
			d = RocketRig.new()
		_:
			d = DroidRig.new()
	if not d._build_rigged(droid_kind, commander, variant):
		if not d._build_model(commander):
			d._build(commander)
	if hutt or pirate:
		# Hutt cartel muscle wears purple, pirates rust orange.
		var tint := StandardMaterial3D.new()
		tint.albedo_color = Color(0.64, 0.42, 0.84, 0.45) if hutt else Color(0.8, 0.4, 0.2, 0.5)
		tint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		tint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		for m in d.find_children("*", "MeshInstance3D", true, false):
			m.material_overlay = tint
	return d


static func _lib(path: String) -> AnimationLibrary:
	if not _anim_libs.has(path):
		_anim_libs[path] = load(path) if ResourceLoader.exists(path) else null
	return _anim_libs[path]


## The rigged droid, scaled to its height, painted, with its clips.
func _build_rigged(droid_kind: String, commander: bool, variant: String) -> bool:
	if not RIGGED.has(droid_kind):
		return false
	var info: Dictionary = RIGGED[droid_kind]
	if not ResourceLoader.exists(info.model):
		return false
	var lib := _lib(info.anims)
	var ps: PackedScene = load(info.model)
	if ps == null or lib == null:
		return false
	var model: Node3D = ps.instantiate()
	var found := model.find_children("*", "Skeleton3D", true, false)
	if found.is_empty():
		model.free()
		return false
	kind = droid_kind
	_sk = found[0]
	add_child(model)
	# Height from the meshes, in model space (the armature is scaled 100x).
	var box := AABB()
	var first := true
	var hide: Array = HIDE.get(droid_kind, [])
	for m in model.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		var hidden := false
		for h in hide:
			if String(mi.name).begins_with(h):
				hidden = true
		if hidden:
			mi.visible = false
			continue
		if not info.get("own_paint", false):
			_paint(mi, droid_kind, commander, variant)
		var xf := Transform3D.IDENTITY
		var n: Node = mi
		while n != model:
			xf = (n as Node3D).transform * xf
			n = n.get_parent()
		var b: AABB = xf * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	var k: float = float(info.height) / maxf(box.size.y, 0.001)
	model.scale = Vector3.ONE * k
	model.position = Vector3(-box.get_center().x * k, -box.position.y * k, -box.get_center().z * k)
	_model = model
	_model_z = model.position.z
	_hand_r = _sk.find_bone("ValveBiped.Bip01_R_Hand")
	_hand_l = _sk.find_bone("ValveBiped.Bip01_L_Hand")
	_arm_r = [_sk.find_bone("ValveBiped.Bip01_R_UpperArm"), _sk.find_bone("ValveBiped.Bip01_R_Forearm")]
	_arm_l = [_sk.find_bone("ValveBiped.Bip01_L_UpperArm"), _sk.find_bone("ValveBiped.Bip01_L_Forearm")]
	if droid_kind == "b1" or info.get("gun", false):
		_gun = _e5()
		add_child(_gun)
	_player = AnimationPlayer.new()
	_sk.add_child(_player)
	_player.root_node = NodePath("..")
	_player.add_animation_library("", lib)
	body = BodyLayer.new()
	_sk.add_child(body)
	body.setup(self)
	body.keep_pose = true
	_play_state(0.0)
	if _player.current_animation_length > 0.1:
		_player.seek(randf() * _player.current_animation_length, true)
	return true


func _paint(mi: MeshInstance3D, droid_kind: String, commander: bool, variant: String) -> void:
	var prefixes: Array[String] = []
	if variant != "":
		prefixes.append("droid_%s_" % variant)
	elif commander and droid_kind == "b1":
		prefixes.append("droid_commander_")
	prefixes.append("droid_")
	for i in mi.mesh.get_surface_count():
		var src: Material = mi.mesh.surface_get_material(i)
		var mname := src.resource_name.to_lower() if src != null else ""
		var tex: Texture2D = null
		for p in prefixes:
			if tex == null:
				tex = Models.model_texture(p + mname)
		var m: StandardMaterial3D
		if tex != null:
			m = Models.mat(Color.WHITE, 0.15, 0.55)
			m.albedo_texture = tex
			variant_used = variant if variant != "" else ("commander" if commander and droid_kind == "b1" else "")
		else:
			var pt: Array = PAINT.get(mname, ["b9a27a", 0.25, 0.55])
			m = Models.mat(Color(String(pt[0])), float(pt[1]), float(pt[2]))
			if commander and droid_kind == "b1" and mname != "b1_backpack":
				m.albedo_color = Color("d9b23c")   # OOM command droids wear yellow
		mi.set_surface_override_material(i, m)


## Its E-5 (DimitriDev's, off the commando droid), muzzle towards -Z: one mesh
## every droid shares.
const E5_GRIP := Vector3(0, -0.1, 0.01)        # the middle of the pistol grip
const E5_FORE := Vector3(0, -0.072, -0.25)     # under the barrel shroud, where the other hand goes
const E5_BUTT := Vector3(0, 0.0, 0.222)
const E5_MUZZLE := Vector3(0, 0.002, -0.42)
var gun_butt := E5_BUTT             # (the long rifle has its own: SharpRig)
var gun_tip := E5_MUZZLE
var gun_pad := SHOULDER
static var _e5_mesh: Mesh
func _e5() -> Node3D:
	if _e5_mesh == null:
		var model := Models.load_model(["res://assets/models/e5.glb"])
		if model != null:
			_e5_mesh = (model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
			model.free()
	var gun := MeshInstance3D.new()
	gun.mesh = _e5_mesh
	return gun


func _play_state(blend: float) -> void:
	if _player == null or _dying:
		return
	_clip_state = state
	var clip: String = _drive if _drive != "" else String(CLIP_FOR.get(state, "idle"))
	if _player.has_animation(clip):
		if body != null and blend > 0.0 and kind != "droideka":
			body.ease_over(blend)          # (over on its own momentum, as a clone: TrooperRig._go)
			blend = 0.0
		_player.play(clip, blend)


## Which clip it plays until told otherwise (its Fighter's), as TrooperRig.drive.
func drive(clip: String, speed := 1.0, blend := 0.2) -> void:
	_drive = clip if clip == "" or (_player != null and _player.has_animation(clip)) else ""
	_drive_speed = speed
	_drive_blend = blend


## Its throw (tools/bake_anims.gd "throw"): with the left hand, the blaster in the
## right one meanwhile. Then back to what it was doing. False if it has none.
const THROWS := {"b1": "b1", "radio": "b1", "sharp": "b1", "commando": "commando", "tactical": "tactical"}
var _throwing := 0.0                     # seconds of it left
var _off := 0.0                          # its left hand off the blaster for it

func throws(speed: float, lasts: float) -> bool:
	if _player == null or _dying or body == null or not THROWS.has(kind):
		return false
	var lib := _lib("res://assets/anims/throw_%s.res" % THROWS[kind])
	if lib == null:
		return false
	if not _player.has_animation_library("throw"):
		_player.add_animation_library("throw", lib)
	body.ease_over(0.2)
	_player.speed_scale = speed
	_player.play("throw/throw", 0.0)
	_throwing = lasts / speed
	return true


## Where its left hand is, in the world.
func left_hand() -> Vector3:
	return _sk.global_transform * body.last_pose(_hand_l).origin if body != null and _hand_l != -1 else global_position + Vector3(0, 1.4, 0)


## The same, and he goes into it `at` so far (seconds).
func drive_from(clip: String, at: float, speed := 1.0, blend := 0.2) -> void:
	drive(clip, speed, blend)
	if _drive == "" or _player == null or _dying or String(_player.current_animation) == _drive:
		return
	_player.speed_scale = speed
	_play_state(blend)
	_player.seek(at, true)


## No blaster: he stands and walks with his hands folded (the clones' clips,
## baked onto him: tools/bake_anims.gd "officer"). Only the tactical droid.
const OFFICER := "res://assets/anims/droid_officer.res"
var unarmed := false

func lays_down_arms() -> void:
	var lib := _lib(OFFICER)
	if _player == null or lib == null:
		return
	unarmed = true
	if _gun != null:
		_gun.visible = false
	if body != null:
		body.active = false
	if not _player.has_animation_library("officer"):
		_player.add_animation_library("officer", lib)
	drive("officer/stand")
	_player.play("officer/stand")


## Off duty: a B1 on one of the clones' own walks, upright (tools/bake_anims.gd
## "walks": officer, stiff, slouch, march) instead of the crouch it fights in.
## carry: "hang" (its blaster in its right hand, at its side), "across" (in both
## hands in front of its belly, whatever its arms do in the clip) or "none".
## Returns the clip's name for drive().
const WALKS := "res://assets/anims/droid_walks.res"
var carry := ""                          # "" = in both hands, as its clip has it
var _port := 0.0                         # 1: "across"
## 0 to 1: its left hand is wanted elsewhere (on the lip of a trench), so it has
## its blaster in the right one alone, muzzle up.
var free_hand := 0.0
const ONE_HAND := Vector3(0.10, 0.62, 0.78)

func strolls(gait: String, carries := "hang") -> String:
	var lib := _lib(WALKS)
	if _player == null or lib == null or not lib.has_animation(gait):
		return ""
	if not _player.has_animation_library("walks"):
		_player.add_animation_library("walks", lib)
	carry = carries
	if _gun != null:
		_gun.visible = carries != "none"
	return "walks/" + gait


func has_clip(clip: String) -> bool:
	return _player != null and _player.has_animation(clip)


## For its BodyLayer (see TrooperRig.barrel).
func barrel(to_rig: Transform3D) -> Array:
	if _hand_r == -1 or _hand_l == -1:
		return [Vector3(0, 1.4, 0), Vector3(0, 0, 1)]
	if kind == "b2":
		# (it has no rifle to go by: its chest goes round to the front, and its arm up)
		var l := to_rig * _sk.get_bone_global_pose(_arm_l[0]).origin
		var r := to_rig * _sk.get_bone_global_pose(_arm_r[0]).origin
		return [r, Vector3(r.z - l.z, 0.0, l.x - r.x).normalized()]
	var gp := to_rig * _sk.get_bone_global_pose(_hand_r).origin
	var way := to_rig * _sk.get_bone_global_pose(_hand_l).origin - gp
	return [gp, way.normalized() if way.length() > 0.05 else Vector3(0, 0, 1)]


## For its BodyLayer, last of all: the E-5 lies along the aim with both hands
## on it; a B2, which has its blasters in its arms, points a straight arm.
func hold_weapon(layer: BodyLayer, w: float, aim: Vector3) -> void:
	if _dying or _hand_r == -1 or _hand_l == -1:
		return
	var to_rig := global_transform.affine_inverse() * _sk.global_transform
	var k := layer.kicked()
	if _gun == null:
		if w > 0.001:
			if _has_two():
				# (whichever arm the mark is on the side of)
				_lefty = move_toward(_lefty, 1.0 if aim.x > (0.12 if _lefty > 0.5 else 0.42) else 0.0, get_process_delta_time() * 2.6)
			for e in [[_arm_r, _hand_r, 1.0 - _lefty], [_arm_l, _hand_l, _lefty]]:
				var by := w * smoothstep(0.0, 1.0, float(e[2]))
				if by > 0.001:
					_points(to_rig, e[0], e[1], aim, by, k)
		elif _lefty > 0.0:
			_lefty = 0.0
		return
	if not _gun.visible:
		return
	if carry == "hang" and w <= 0.001:
		_hang(to_rig)
		return
	# Low and ready the way the clip carries it; aiming, its butt is in the
	# right shoulder and it lies along the aim. Then both hands go to it.
	_port = move_toward(_port, 1.0 if carry == "across" else 0.0, 4.0 * get_process_delta_time())
	var g := _carried(to_rig)
	if _port > 0.0:
		g = g.interpolate_with(_across(to_rig), smoothstep(0.0, 1.0, _port))
	var free := maxf(free_hand, smoothstep(0.0, 1.0, _off))
	if free > 0.0:
		var b := Basis.looking_at(ONE_HAND.normalized(), Vector3.UP)
		g = g.interpolate_with(Transform3D(b, to_rig * _sk.get_bone_global_pose(_hand_r).origin + b * Vector3(0, -0.03, -0.05) - b * E5_GRIP), free)
	if w > 0.001 or k > 0.004:
		var up := Vector3.UP - aim * aim.y
		if up.length() > 0.05:
			var b := Basis.looking_at(aim, up)
			var pad := to_rig * _sk.get_bone_global_pose(_arm_r[0]).origin + gun_pad
			var there := Transform3D(b, pad - b * gun_butt)
			g = Transform3D(Basis(g.basis.get_rotation_quaternion().slerp(b.get_rotation_quaternion(), w)), g.origin.lerp(there.origin, w))
		g.basis = Basis(g.basis.x.normalized(), deg_to_rad(5.0 * k)) * g.basis
		g.origin += g.basis.z * 0.05 * k
	_gun.transform = g
	# The right hand round the pistol grip from behind, the left one under the
	# barrel shroud from its own side.
	var gb := g.basis
	_grasp(to_rig, _arm_r, _hand_r, g * E5_GRIP, Basis(-gb.z * 0.97 - gb.y * 0.24, gb.x, Vector3.ZERO), "R", [[18.0, 62.0, 70.0], [55.0, 130.0, 200.0]])
	if free > 0.99:
		return
	var had := {}
	if free > 0.0:
		for i: int in _arm_l + [_hand_l] + _fingers("L")[0] + _fingers("L")[1]:
			had[i] = _sk.get_bone_pose_rotation(i)
	_grasp(to_rig, _arm_l, _hand_l, g * E5_FORE, Basis(gb.x * 0.72 - gb.z * 0.66 + gb.y * 0.10, -gb.y, Vector3.ZERO), "L", [[42.0, 100.0, 165.0], [42.0, 100.0, 165.0]])
	for i: int in had:
		_sk.set_bone_pose_rotation(i, _sk.get_bone_pose_rotation(i).slerp(had[i], free))


## A B2 has blasters in both its arms (a rocket in one of them: RocketRig).
var _lefty := 0.0                         # 1: it's the left one it points
func _has_two() -> bool:
	return true


## An arm straight out at what it aims at.
func _points(to_rig: Transform3D, arm: Array, hand: int, aim: Vector3, w: float, k: float) -> void:
	var sh := to_rig * _sk.get_bone_global_pose(arm[0]).origin
	var el := to_rig * _sk.get_bone_global_pose(arm[1]).origin
	var ha := to_rig * _sk.get_bone_global_pose(hand).origin
	var reach := sh.distance_to(el) + el.distance_to(ha)
	var out := sh + (aim + Vector3(0, 0.1 * k, 0)).normalized() * reach * (0.97 - 0.1 * k)
	BodyLayer.arm_to(_sk, arm[0], arm[1], hand, to_rig.affine_inverse() * ha.lerp(out, w), false)


## Where the butt sits, from its shoulder joint: a touch in, down and forward.
const SHOULDER := Vector3(-0.015, -0.03, 0.05)
## From its wrist to the middle of its palm, along the fingers and out of the palm.
const PALM := Vector3(0.082, -0.026, 0.0)


## The blaster as its clip carries it: in the right palm, pointing past the left hand.
func _carried(to_rig: Transform3D) -> Transform3D:
	var hr := to_rig * _sk.get_bone_global_pose(_hand_r)
	var gp := hr.origin
	var dir := to_rig * _sk.get_bone_global_pose(_hand_l).origin - gp
	if dir.length() < 0.05:
		dir = Vector3(0, 0, 1)
	dir = dir.normalized().lerp(Vector3(0, -0.1, 1).normalized(), 0.35).normalized()
	var b := Basis.looking_at(dir, Vector3.UP)
	return Transform3D(b, gp + dir * 0.08 - b * E5_GRIP)


## In front of its belly, the muzzle up over its left arm: it goes along with
## the shoulders.
func _across(to_rig: Transform3D) -> Transform3D:
	var l := to_rig * _sk.get_bone_global_pose(_arm_l[0]).origin
	var r := to_rig * _sk.get_bone_global_pose(_arm_r[0]).origin
	var mid := (l + r) * 0.5
	var left := Vector3(l.x - r.x, 0.0, l.z - r.z).normalized()
	var on := Vector3(-left.z, 0.0, left.x)
	if on.z < 0.0:
		on = -on
	var dir := (left * 0.80 + Vector3.UP * (0.40 + (l.y - r.y) * 0.5) + on * 0.36).normalized()
	var b := Basis.looking_at(dir, Vector3.UP)
	return Transform3D(b, mid + left * -0.13 + on * 0.27 + Vector3.DOWN * 0.34 - b * E5_GRIP)


## In its right hand alone, the arm down: the muzzle goes ahead and at the
## ground, and swings with the arm.
func _hang(to_rig: Transform3D) -> void:
	var gp := to_rig * _sk.get_bone_global_pose(_hand_r).origin
	var down := (gp - to_rig * _sk.get_bone_global_pose(_arm_r[1]).origin).normalized()
	var dir := (down * 0.62 + Vector3(-0.05, -0.05, 0.80)).normalized()
	var b := Basis.looking_at(dir, Vector3.UP)
	var g := Transform3D(b, gp + down * 0.075 - b * E5_GRIP)
	_gun.transform = g
	_grasp(to_rig, _arm_r, _hand_r, g * E5_GRIP, Basis(-b.z * 0.80 - b.y * 0.60, b.x, Vector3.ZERO), "R", [[18.0, 62.0, 70.0], [55.0, 130.0, 200.0]])


## A hand closes on a thing at `at` (its own space). way.x: which way its
## fingers run, way.y: out of the back of its hand. bends: how far each
## finger's joints curl, in degrees (the index finger first).
func _grasp(to_rig: Transform3D, arm: Array, hand: int, at: Vector3, way: Basis, side: String, bends: Array) -> void:
	var x := way.x.normalized()
	var y := (way.y - x * way.y.dot(x)).normalized()
	var b := Basis(x, y, x.cross(y))
	var back := to_rig.affine_inverse()
	BodyLayer.arm_to(_sk, arm[0], arm[1], hand, back * (at - b * PALM), false)
	var turn := back.basis.orthonormalized() * b
	BodyLayer._set_global(_sk, hand, turn.get_rotation_quaternion())
	for f in 2:
		var chain: Array = _fingers(side)[f]
		for i in 3:
			var from := _sk.get_bone_global_pose(chain[i]).origin
			var to := _sk.get_bone_global_pose(chain[i + 1]).origin
			var a := deg_to_rad(float(bends[f][i]))
			BodyLayer._turn(_sk, chain[i], BodyLayer._arc(to - from, turn * Vector3(cos(a), -sin(a), 0)))


## Its two long fingers' bones, knuckle to tip: [index, the other].
var _finger_bones := {}
func _fingers(side: String) -> Array:
	if not _finger_bones.has(side):
		var out := []
		for f in ["Finger1", "Finger2"]:
			out.append(["", "1", "2", "2_end"].map(func(e): return _sk.find_bone("ValveBiped.Bip01_%s_%s%s" % [side, f, e])))
		_finger_bones[side] = out
	return _finger_bones[side]


## Where its muzzle is, in world space (a B2 fires from its wrist).
## Whose pieces it breaks into (DroidWreck cuts each kind once).
func cut_as() -> String:
	return kind


func muzzle() -> Vector3:
	if _gun != null and _gun.is_inside_tree():
		return _gun.global_transform * gun_tip
	if _sk != null and _hand_r != -1:
		return _sk.global_transform * _sk.get_bone_global_pose(_hand_l if _lefty > 0.5 else _hand_r).origin
	return global_transform * Vector3(-0.2, 1.3, 0.5)


var falls := "death_front_head"      ## the clip it goes down with

## A death from the pack. Returns false for droids without clips.
func play_death() -> bool:
	if _player == null or not _player.has_animation(falls):
		return false
	_dying = true
	_player.speed_scale = 1.0
	if body != null:
		body.active = false
	_player.play(falls, 0.1)
	if _gun:
		_gun.visible = false
	return true


func is_animated() -> bool:
	return _player != null


## The model file holds two droids side by side: keep the first one.
func _build_model(commander: bool) -> bool:
	var model := Models.load_model(MODELS)
	if model == null:
		return false
	var meshes := model.find_children("*", "MeshInstance3D", true, false)
	for i in range(1, meshes.size()):
		meshes[i].queue_free()
	if meshes.is_empty():
		return false
	var keep: MeshInstance3D = meshes[0]
	# Measure just that droid, in model space.
	var xf := Transform3D.IDENTITY
	var n: Node = keep
	var chain := []
	while n != model:
		chain.push_front(n)
		n = n.get_parent()
	for c in chain:
		xf = xf * c.transform
	var box: AABB = xf * keep.mesh.get_aabb()
	var k := HEIGHT / box.size.y
	var turn := Node3D.new()
	turn.rotation_degrees.y = MODEL_TURN
	add_child(turn)
	_body = Node3D.new()
	turn.add_child(_body)
	model.scale = Vector3.ONE * k
	model.position = Vector3(-box.get_center().x * k, -box.position.y * k, -box.get_center().z * k)
	_body.add_child(model)
	# E-5 blaster in the right hand (the model's arms hang at its sides).
	var gun := Node3D.new()
	gun.position = Vector3(-0.27, 0.84, 0.12)
	_body.add_child(gun)
	for part in [[Vector3(0.05, 0.07, 0.5), Vector3(0, 0, 0.05)], [Vector3(0.03, 0.1, 0.05), Vector3(0, -0.06, -0.08)]]:
		var gm := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = part[0]
		gm.mesh = bm
		gm.position = part[1]
		gm.material_override = Models.mat(Color("2a2621"), 0.5, 0.5)
		gun.add_child(gm)
	if commander:
		# OOM command droids wear yellow markings.
		var tint := StandardMaterial3D.new()
		tint.albedo_color = Color(0.95, 0.75, 0.2, 0.35)
		tint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		tint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		keep.material_overlay = tint
	return true


func _build(commander: bool) -> void:
	var tan := Color("c9a46a") if not commander else Color("8a8f99")
	var dark := Color("6e5a3c") if not commander else Color("3e434b")
	var body := Models.mat(tan, 0.2, 0.7)
	var joint := Models.mat(dark, 0.3, 0.6)
	# pivot name -> [parent, pivot position]
	var pivots := {
		"hips": [null, Vector3(0, 1.0, 0)],
		"torso": ["hips", Vector3(0, 0.05, 0)],
		"head": ["torso", Vector3(0, 0.62, 0.08)],
		"l_leg": ["hips", Vector3(0.1, 0, 0)],
		"r_leg": ["hips", Vector3(-0.1, 0, 0)],
		"l_shin": ["l_leg", Vector3(0, -0.5, 0)],
		"r_shin": ["r_leg", Vector3(0, -0.5, 0)],
		"l_arm": ["torso", Vector3(0.22, 0.5, 0)],
		"r_arm": ["torso", Vector3(-0.22, 0.5, 0)],
	}
	for key in pivots:
		var n := Node3D.new()
		n.position = pivots[key][1]
		var parent: Node3D = self if pivots[key][0] == null else _parts[pivots[key][0]]
		parent.add_child(n)
		_parts[key] = n
	# [pivot, size, offset, material]
	var boxes := [
		["torso", Vector3(0.34, 0.36, 0.22), Vector3(0, 0.35, 0), body],
		["torso", Vector3(0.08, 0.2, 0.08), Vector3(0, 0.12, 0), joint],
		["head", Vector3(0.12, 0.1, 0.36), Vector3(0, 0.02, 0.12), body],
		["head", Vector3(0.06, 0.06, 0.06), Vector3(0, 0.0, -0.05), joint],
		["l_leg", Vector3(0.06, 0.5, 0.06), Vector3(0, -0.25, 0), body],
		["r_leg", Vector3(0.06, 0.5, 0.06), Vector3(0, -0.25, 0), body],
		["l_shin", Vector3(0.06, 0.48, 0.06), Vector3(0, -0.24, 0), body],
		["r_shin", Vector3(0.06, 0.48, 0.06), Vector3(0, -0.24, 0), body],
		["l_shin", Vector3(0.1, 0.04, 0.18), Vector3(0, -0.48, 0.04), joint],
		["r_shin", Vector3(0.1, 0.04, 0.18), Vector3(0, -0.48, 0.04), joint],
		["l_arm", Vector3(0.05, 0.55, 0.05), Vector3(0, -0.27, 0), body],
		["r_arm", Vector3(0.05, 0.55, 0.05), Vector3(0, -0.27, 0), body],
		["r_arm", Vector3(0.05, 0.08, 0.4), Vector3(0, -0.55, 0.12), joint],  # blaster
	]
	for b in boxes:
		var m := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = b[1]
		m.mesh = mesh
		m.position = b[2]
		m.material_override = b[3]
		_parts[b[0]].add_child(m)


func recoil() -> void:
	_recoil = 1.0
	if body != null:
		body.kick(0.9)


func _process(delta: float) -> void:
	_t += delta
	_recoil = move_toward(_recoil, 0.0, delta * 6.0)
	if _player != null:
		if _throwing > 0.0 and not _dying:
			_throwing -= delta
			_off = move_toward(_off, 1.0, delta * 6.0)
			if _throwing > 0.0:
				return
			_player.speed_scale = 1.0
			_play_state(0.28)
		_off = move_toward(_off, 0.0, delta * 4.0)
		if not _dying:
			if _drive != "":
				_player.speed_scale = _drive_speed
				if String(_player.current_animation) != _drive:
					_play_state(_drive_blend)
			elif state != _clip_state or String(_player.current_animation) != String(CLIP_FOR.get(state, "idle")):
				_player.speed_scale = 1.0
				_play_state(0.22)
		_pushed = lerpf(_pushed, _recoil, 1.0 - exp(-24.0 * delta))
		_model.position.z = _model_z - _pushed * 0.05     # the shot kicks it back a touch
		return
	_aim_blend = move_toward(_aim_blend, 1.0 if state == AIM else 0.0, delta * 5.0)
	_run_blend = move_toward(_run_blend, 1.0 if state == RUN else 0.0, delta * 6.0)
	if _body != null:
		_animate_model()
		return
	var run := _t * 10.0
	var sw := sin(run) * _run_blend
	_parts.l_leg.rotation.x = -sw * 0.6
	_parts.r_leg.rotation.x = sw * 0.6
	_parts.l_shin.rotation.x = maxf(0.0, cos(run)) * 0.8 * _run_blend
	_parts.r_shin.rotation.x = maxf(0.0, -cos(run)) * 0.8 * _run_blend
	_parts.hips.position.y = 1.0 + absf(sin(run)) * 0.05 * _run_blend
	_parts.torso.rotation.x = 0.15 * _run_blend + sin(_t * 1.7) * 0.02
	_parts.head.rotation.y = sin(_t * 0.9) * 0.15 * (1.0 - _aim_blend)
	_parts.l_arm.rotation.x = lerpf(sw * 0.5, -1.2, _aim_blend)
	_parts.r_arm.rotation.x = lerpf(-sw * 0.5, -1.45, _aim_blend) + _recoil * 0.3


## The model is one solid piece, so it moves as a whole: a stiff, clattering
## droid march (rock side to side with little hops), a lean into the aim and
## a kick when it fires.
func _animate_model() -> void:
	var run := _t * 9.0
	var march := _run_blend
	_body.position.y = absf(sin(run)) * 0.06 * march
	_body.rotation.z = sin(run) * 0.07 * march
	_body.rotation.x = 0.12 * march + 0.08 * _aim_blend - _recoil * 0.08 + sin(_t * 1.7) * 0.01
	_body.rotation.y = sin(_t * 0.7) * 0.05 * (1.0 - _aim_blend) * (1.0 - march)
	_body.position.z = -_recoil * 0.05
