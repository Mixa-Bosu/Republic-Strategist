class_name CrewShade
extends MultiMeshInstance3D
## The soft dark on the deck under men: a wide spot under a body and a small one
## under each boot, for every man of a place in one draw. The place says each
## frame who has one (`keep`); where they lie is read off his skeleton once it
## is posed for the picture, so they are never a frame behind his boots.
##
##   shade.keep(rig, 0.0, 1.0)                    every frame: his floor's height, how dark
##   shade.keep(rig, 0.0, 1.0, CrewShade.DAIS)    in a room with a raised floor in it

const MOST := 48              # men
const EACH := 4               # spots a man has: under him, the same on the raised floor, two boots
const FLOATS := 16            # a spot in the buffer: 12 of its transform, 4 of its colour
const UP := 0.021             # metres over the floor (its painted lines are 12 mm, RoomDressing's own shade 17)
const BOOT := Vector2(0.215, 0.33)     # metres from the middle of a boot to where its spot ends
const BODY := Vector2(0.60, 0.52)      # and of his body's, across him and front to back
const DARK := [0.40, 0.62]    # under his body, under a boot
enum {FLAT, DAIS, PIT, TALL}  # what else there is to stand on: the war room's raised floor, the brig's platform and its steps, and with its second floor
const GALLERY := 4.0          # what a spot in the brig lies on (_lies): its second floor
const STAIRS := 8.0           # ... or the stairs, and which step of them

const SHADER := "
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform float edge = 2.9;      // the raised floor's radius
uniform float much = 1.0;
uniform vec3 col;
uniform vec4 pit;              // the brig: its platform's middle (x, z), and which way its steps go down
uniform vec3 steps;            // its radius, half as wide as the steps, how deep each is
uniform vec4 stairs;           // the way up to its second floor: from and to the side of the middle, where it begins, how deep a step is
uniform vec3 above;            // where the floor up there is open over the stairs: from, to; and how far out its edge is
varying vec2 at;
// COLOR.r: it lies on the raised floor. That is dished: up a little towards its rim and down
// again before it (metres; Platform_Round1 in RoomDressing._dais), and the spot ends where it does.
// COLOR.g: it lies in the brig, COLOR.b thirds of the platform's height up, and is seen on what is that high.
// COLOR.b 4 is the second floor, 8 and more a step of the stairs.
float level(vec2 p) {
	vec2 q = p - pit.xy;
	float down = dot(q, pit.zw);
	if (length(q) <= steps.x) {
		return 3.0;
	}
	if (down < 0.0 || abs(q.x * pit.w - q.y * pit.z) > steps.y) {
		return 0.0;
	}
	return clamp(2.0 - floor((down - steps.x) / steps.z), 0.0, 2.0);
}
bool off(vec2 p, float on) {
	if (on < 3.5) {
		return abs(level(p) - on) > 0.5;
	}
	vec2 q = p - pit.xy;
	float down = dot(q, pit.zw);
	float side = q.y * pit.z - q.x * pit.w;
	bool there = side > stairs.x && side < stairs.y;
	if (on > 7.5) {
		return !there || abs(floor((down - stairs.z) / stairs.w) + 9.0 - on) > 0.5;
	}
	vec2 a = abs(q);
	return max(max(a.x, a.y), (a.x + a.y) * 0.70710678) < above.z || (there && down > above.x && down < above.y);
}
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	float r = length(at);
	VERTEX.y += COLOR.r * (0.12 + 0.033 * clamp((r - 1.72) / 0.79, 0.0, 1.0) - 0.053 * clamp((r - 2.51) / 0.19, 0.0, 1.0));
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float in_ = max(0.0, 1.0 - dot(p, p));
	float cut = mix(1.0, 1.0 - smoothstep(edge - 0.04, edge, length(at)), COLOR.r);
	if (COLOR.g > 0.5 && off(at, COLOR.b)) {
		cut = 0.0;
	}
	ALBEDO = col;
	ALPHA = in_ * sqrt(in_) * COLOR.a * cut * much;
}
"

class Under:
	var rig: TrooperRig
	var sk: Skeleton3D
	var feet: Array = []          # [ankle bone, toe bone, how high each is as he stands]
	var hips := -1
	var chest := -1
	var floor_y := 0.0
	var dark := 0.0
	var on := FLAT
	var asked := 0
	var slot := 0

static var _mat: ShaderMaterial
static var _pit: Variant          # what the shader has of `brig`

var brig := Transform3D.IDENTITY  # from where the hub has the brig to where it is here
var _men := {}                # rig's instance id -> Under
var _free: Array[int] = []
var _buf := PackedFloat32Array()
var _new := false
var _round := 0             # frames in which the place has said who has one (none while the game stands still)
var _frame := -1
var _level := -1


static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = Shader.new()
		_mat.shader.code = SHADER
		_mat.set_shader_parameter("edge", RoomDressing.DAIS_R)
		_mat.set_shader_parameter("col", Vector3(ShipShade.COL.r, ShipShade.COL.g, ShipShade.COL.b))
		_mat.set_shader_parameter("steps", Vector3(BrigRoom.DECK_R + 0.04, BrigRoom.STEPS_W, BrigRoom.STEP))
		_mat.set_shader_parameter("stairs", Vector4(BrigUpper.STAIRS.x, BrigUpper.STAIRS.y, -BrigUpper.LOW, BrigUpper.TREAD))
		_mat.set_shader_parameter("above", Vector3(-BrigUpper.OVER, -BrigUpper.HIGH, BrigRoom.R - 0.18))
		_mat.render_priority = -10       # (glass and light in the air go over it)
	return _mat


## Which of the raised floors that room has. `two`: the brig has its second one.
static func raised(room: String, two := false) -> int:
	return DAIS if room == "war" else ((TALL if two else PIT) if room == "brig" else FLAT)


func _init() -> void:
	name = "CrewShade"
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-200, -200, -200), Vector3(400, 400, 400))
	layers = (1 << 20) - 1          # (it takes no light: whatever room, whatever camera)
	material_override = material()
	var q := PlaneMesh.new()
	q.size = Vector2(2, 2)
	q.subdivide_width = 5
	q.subdivide_depth = 5
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = q
	multimesh.instance_count = MOST * EACH
	_buf.resize(MOST * EACH * FLOATS)
	for i in range(MOST - 1, -1, -1):
		_free.append(i)
	_new = true


func _enter_tree() -> void:
	RenderingServer.frame_pre_draw.connect(_send)


func _exit_tree() -> void:
	RenderingServer.frame_pre_draw.disconnect(_send)


## He's to be seen, on a floor `floor_y` high (world).
func keep(rig: TrooperRig, floor_y: float, dark := 1.0, on := FLAT) -> void:
	var u: Under = _men.get(rig.get_instance_id())
	if u == null:
		u = _learn(rig)
		if u == null:
			return
	if _frame != Engine.get_process_frames():
		_frame = Engine.get_process_frames()
		_round += 1
	u.asked = _round
	u.floor_y = floor_y
	u.dark = dark
	u.on = on
	if on >= PIT and _pit != brig:
		_pit = brig
		var mid := brig * BrigRoom.MID
		var down := brig.basis * Vector3.FORWARD
		_mat.set_shader_parameter("pit", Vector4(mid.x, mid.z, down.x, down.z))


func _learn(rig: TrooperRig) -> Under:
	var sk := rig.skeleton()
	if sk == null or _free.is_empty() or rig._leg.is_empty() or not rig._bone.has("pelvis") or not rig._bone.has("chest"):
		return null
	var u := Under.new()
	u.rig = rig
	u.sk = sk
	for s in ["l", "r"]:
		var leg: Dictionary = rig._leg[s]
		u.feet.append([int(rig._bone[s + "_foot"]), int(rig._bone[s + "_toe"]), float(leg.ankle.y), float(leg.toe.y)])
	u.hips = rig._bone.pelvis
	u.chest = rig._bone.chest
	u.slot = _free.pop_back()
	sk.skeleton_updated.connect(_lie.bind(u))
	_men[rig.get_instance_id()] = u
	return u


## His skeleton is as it will be drawn.
func _lie(u: Under) -> void:
	if u.dark <= 0.0 or not u.sk.is_inside_tree():
		return
	var to := u.sk.global_transform
	var hips := (to * u.sk.get_bone_global_pose(u.hips)).origin
	var chest := (to * u.sk.get_bone_global_pose(u.chest)).origin
	var low := 9.0                     # metres his lower boot is off the floor
	var a := Vector3.ZERO
	var b := Vector3.ZERO
	for i in 2:
		var f: Array = u.feet[i]
		var ankle := (to * u.sk.get_bone_global_pose(f[0])).origin
		var toe := (to * u.sk.get_bone_global_pose(f[1])).origin
		var y := _floor(u, ankle if u.on != TALL else (ankle + toe) / 2.0)
		var h0 := ankle.y - y - float(f[2])
		var h1 := toe.y - y - float(f[3])
		low = minf(low, minf(h0, h1))
		if i == 0:
			a = ankle
		else:
			b = ankle
		_boot(u, 2 + i, ankle, toe, y, h0, h1)
	# Round the middle of what's over the deck: his boots, his hips, his chest.
	var mid := (a + b + hips * 2.0 + chest) / 5.0
	var out := a - b
	var side := Vector2(out.x, out.z)
	side = side.normalized() if side.length() > 0.02 else Vector2(1, 0)
	var ahead := Vector2(-side.y, side.x)
	var xx := BODY.x * BODY.x * side.x * side.x + BODY.y * BODY.y * ahead.x * ahead.x
	var zz := BODY.x * BODY.x * side.y * side.y + BODY.y * BODY.y * ahead.y * ahead.y
	var xz := BODY.x * BODY.x * side.x * side.y + BODY.y * BODY.y * ahead.x * ahead.y
	var more := (_spread(a, mid) + _spread(b, mid) + _spread(hips, mid) + _spread(chest, mid)) * 0.5
	xx += more.x
	zz += more.y
	xz += more.z
	var l0 := sqrt(xx)
	var l1 := xz / l0
	var x := Vector3(l0, 0, l1)
	var z := Vector3(0, 0, sqrt(maxf(zz - l1 * l1, 0.0001)))
	var dark: float = DARK[0] * u.dark * (1.0 - smoothstep(0.06, 0.45, low))
	var at := Vector3(mid.x, u.floor_y + UP, mid.z)
	var over := _floor(u, mid) - u.floor_y
	if u.on == TALL and (over > BrigUpper.UP - 0.1 or _on_stairs(mid)):
		# (on the stairs only his boots have theirs)
		var there := _in_brig(mid)
		var way := minf(BrigUpper.LOW - there.y, there.y - BrigUpper.HIGH) if over < BrigUpper.UP - 0.1 else 0.0
		var high := maxf(over, BrigUpper.UP) if over > BrigUpper.UP / 2.0 else 0.0
		_spot(u, 0, x, z, at + Vector3(0, high, 0), dark * (1.0 - smoothstep(0.0, 0.3, way)), Vector3(0, 1, GALLERY if high > 0.0 else 0.0))
		_spot(u, 1, x, z, at, 0.0, Vector3.ZERO)
	elif u.on >= PIT:
		_spot(u, 0, x, z, at, dark, Vector3(0, 1, 0))
		_spot(u, 1, x, z, at + Vector3(0, over, 0), dark * _on_step(mid) if over > 0.01 else 0.0, _lies(u, over, mid))
	else:
		var far := Vector2(mid.x, mid.z).length() if u.on == DAIS else 99.0
		_spot(u, 0, x, z, at, dark if far > RoomDressing.DAIS_R - 0.7 else 0.0, Vector3.ZERO)
		_spot(u, 1, x, z, at, dark if far < RoomDressing.DAIS_R + 0.7 else 0.0, Vector3(1, 0, 0))
	_new = true


## What the shader is told of a spot that lies `up` metres over the deck at `p` (COLOR).
func _lies(u: Under, up: float, p: Vector3) -> Vector3:
	if u.on == TALL and up > BrigUpper.UP - 0.1:
		return Vector3(0, 1, GALLERY)
	if u.on == TALL and _on_stairs(p):
		return Vector3(0, 1, STAIRS + roundf(up / BrigUpper.RISE))
	if u.on >= PIT:
		return Vector3(0, 1, roundf(up / BrigRoom.HIGH * 3.0))
	return Vector3(1, 0, 0) if up > 0.01 else Vector3.ZERO


## From the middle of the brig's platform, as BrigRoom has it.
func _in_brig(p: Vector3) -> Vector2:
	var l := brig.affine_inverse() * p - BrigRoom.MID
	return Vector2(l.x, l.z)


func _on_stairs(p: Vector3) -> bool:
	return BrigUpper.on_stairs(_in_brig(p))


## 0 to 1: how much of his body is over that one step (as he goes on to the next
## his spot goes with him, and would jump).
func _on_step(p: Vector3) -> float:
	var l := _in_brig(p)
	if -l.y < BrigRoom.DECK_R - 0.1 or absf(l.x) > BrigRoom.STEPS_W:
		return 1.0
	var d := (-l.y - BrigRoom.DECK_R - 0.04) / BrigRoom.STEP
	return smoothstep(0.0, 0.3, absf(d - roundf(d)))


static func _spread(p: Vector3, mid: Vector3) -> Vector3:
	var x := p.x - mid.x
	var z := p.z - mid.z
	return Vector3(x * x, z * z, x * z)


## A boot's spot stays with the part of it that's still down as it rolls off
## its toes, and is wider and paler the higher it is.
func _boot(u: Under, i: int, ankle: Vector3, toe: Vector3, y: float, h0: float, h1: float) -> void:
	var on0 := 1.0 - smoothstep(0.01, 0.17, h0)
	var on1 := 1.0 - smoothstep(0.01, 0.17, h1)
	var way := Vector3(toe.x - ankle.x, 0, toe.z - ankle.z)
	way = way.normalized() if way.length() > 0.01 else Vector3(0, 0, 1)
	var sum := on0 + on1
	var t := 0.62 * (0.5 if sum < 0.001 else on1 / sum) * 2.0
	var at := ankle.lerp(toe, t)
	var wide := 1.0 + 0.5 * clampf(minf(h0, h1) / 0.17, 0.0, 1.0)
	var long := lerpf(0.72, 1.0, clampf(minf(on0, on1), 0.0, 1.0))
	var dark: float = DARK[1] * u.dark * maxf(on0, on1)
	var up := y - u.floor_y
	_spot(u, i, Vector3(way.z, 0, -way.x) * BOOT.x * wide, way * BOOT.y * wide * long, Vector3(at.x, u.floor_y + UP + 0.001 * i + (up if u.on >= PIT else 0.0), at.z), dark, _lies(u, up, (ankle + toe) / 2.0))


func _floor(u: Under, p: Vector3) -> float:
	match u.on:
		DAIS:
			return u.floor_y + RoomDressing.floor_at(Vector2(p.x, p.z))
		PIT:
			var l := brig.affine_inverse() * p
			return u.floor_y + BrigRoom.floor_at(Vector2(l.x, l.z), 0.0, false)
		TALL:
			var l := brig.affine_inverse() * p
			var high := u.rig.global_position.y - u.floor_y
			var up := BrigUpper.step_at(_in_brig(p), high)
			return u.floor_y + (up if not is_nan(up) else BrigRoom.floor_at(Vector2(l.x, l.z), high, false))
	return u.floor_y


## `lies`: what it lies on (_lies).
func _spot(u: Under, i: int, x: Vector3, z: Vector3, at: Vector3, dark: float, lies: Vector3) -> void:
	var n := (u.slot * EACH + i) * FLOATS
	if dark < 0.004:
		x = Vector3.ZERO
		z = Vector3.ZERO
	_buf[n] = x.x
	_buf[n + 1] = 0.0
	_buf[n + 2] = z.x
	_buf[n + 3] = at.x
	_buf[n + 4] = 0.0
	_buf[n + 5] = 1.0
	_buf[n + 6] = 0.0
	_buf[n + 7] = at.y
	_buf[n + 8] = x.z
	_buf[n + 9] = 0.0
	_buf[n + 10] = z.z
	_buf[n + 11] = at.z
	_buf[n + 12] = lies.x
	_buf[n + 13] = lies.y
	_buf[n + 14] = lies.z
	_buf[n + 15] = dark


## Whoever isn't kept any more, or can't be seen, has none.
func _send() -> void:
	for id in _men:
		var u: Under = _men[id]
		if not is_instance_valid(u.rig):
			_wipe(u.slot)
			_free.append(u.slot)
			_men.erase(id)
			break                      # (one a frame: the list has changed)
		if (_round - u.asked > 1 or not u.rig.visible) and u.dark > 0.0:
			u.dark = 0.0
			_wipe(u.slot)
	if Picture.level() != _level:
		_level = Picture.level()
		_mat.set_shader_parameter("much", ShipShade.much())
		ShipShade.material().set_shader_parameter("much", ShipShade.much())
	if _new:
		_new = false
		RenderingServer.multimesh_set_buffer(multimesh.get_rid(), _buf)


func _wipe(slot: int) -> void:
	for n in range(slot * EACH * FLOATS, (slot + 1) * EACH * FLOATS):
		_buf[n] = 0.0
	_new = true
