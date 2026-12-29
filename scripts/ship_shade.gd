class_name ShipShade
extends MultiMeshInstance3D
## The soft dark on a deck under what stands there, a whole room's in one draw.
## A lamp's own shadow has an edge like a knife, and most lamps aboard throw
## none at all. (The men's is CrewShade.)

const COL := Color(0.004, 0.006, 0.010)
const OVER := 0.017            # metres over the deck (its painted lines are 12 mm)
const HIGH := 0.55             # how much is left where the picture has contact shadows of its own (AoPass)

const SHADER := "
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, fog_disabled;
uniform float much = 1.0;
uniform vec3 col;
// INSTANCE_CUSTOM: half as wide and half as long as what stands there (0 long: it's round), how
// dark, how far it spreads
varying vec2 at;
varying flat vec4 inner;       // where the fade begins: in x and z, or that far from the middle; and how long it is
varying flat float dark;
void vertex() {
	bool round_ = INSTANCE_CUSTOM.y <= 0.0;
	vec2 half_ = round_ ? INSTANCE_CUSTOM.xx : INSTANCE_CUSTOM.xy;
	float soft = INSTANCE_CUSTOM.w;
	float deep = min(soft * 0.7, min(half_.x, half_.y) * 0.9);
	at = VERTEX.xz * (half_ + soft);
	VERTEX.xz = at;
	inner = round_ ? vec4(0.0, 0.0, half_.x - deep, deep + soft) : vec4(half_ - deep, 0.0, deep + soft);
	dark = INSTANCE_CUSTOM.z;
}
void fragment() {
	float t = (length(max(abs(at) - inner.xy, 0.0)) - inner.z) / inner.w;
	ALBEDO = col;
	ALPHA = dark * much * (1.0 - smoothstep(0.0, 1.0, t));
}
"

static var _mat: ShaderMaterial

var _full := []                # each spot's INSTANCE_CUSTOM


static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = Shader.new()
		_mat.shader.code = SHADER
		_mat.set_shader_parameter("col", Vector3(COL.r, COL.g, COL.b))
		_mat.render_priority = -12        # (glass and light in the air go over it)
		_mat.set_shader_parameter("much", much())
	return _mat


static func much() -> float:
	return HIGH if Picture.level() == 2 else 1.0


## `spots`: [[where on the deck and which way it's turned, how big, how dark,
## how far it spreads], ...] in `parent`'s own space. Something round is 0 long.
static func lay(parent: Node3D, spots: Array) -> ShipShade:
	if spots.is_empty():
		return null
	var s := ShipShade.new()
	s.name = "SoftShade"
	parent.add_child(s)
	var plane := PlaneMesh.new()
	plane.size = Vector2(2, 2)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = plane
	mm.instance_count = spots.size()
	var box := AABB()
	for i in spots.size():
		var e: Array = spots[i]
		var x: Transform3D = e[0]
		var size: Vector2 = e[1]
		x = Transform3D(Basis(Vector3.UP, atan2(x.basis.z.x, x.basis.z.z)), x.origin + Vector3(0, OVER, 0))
		mm.set_instance_transform(i, x)
		var c := Color(size.x / 2.0, size.y / 2.0, float(e[2]), float(e[3]))
		mm.set_instance_custom_data(i, c)
		s._full.append(c)
		var r := Vector2(size.x, maxf(size.y, size.x)).length() / 2.0 + float(e[3])
		var b := AABB(x.origin - Vector3(r, 0.02, r), Vector3(r * 2.0, 0.04, r * 2.0))
		box = b if i == 0 else box.merge(b)
	s.multimesh = mm
	s.custom_aabb = box
	s.material_override = material()
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return s


## What something `size` big that stands on the deck has under it: a dark line
## where it meets the plates and a wide faint one round that.
static func under(at: Transform3D, size: Vector2, dark := 1.0) -> Array:
	var wide := clampf(minf(size.x, size.y) * 0.32, 0.22, 0.7)
	return [[at, size, 0.62 * dark, 0.10], [at, size, 0.46 * dark, wide]]


## How much of it there is, 0 to 1: under something that's picked up and set down.
func fade(k: float) -> void:
	visible = k > 0.004
	if visible:
		for i in _full.size():
			var c: Color = _full[i]
			multimesh.set_instance_custom_data(i, Color(c.r, c.g, c.b * k, c.a))


## The brig's (BrigRoom): round its platform, under its desks and posts, along the
## foot of its walls and in the cells. `root` has the room where the hangar has it.
## `two`: it has its second floor.
static func brig(root: Node3D, layer: int, two := false) -> ShipShade:
	var spots := []
	var R := BrigRoom.R
	var up := BrigRoom.HIGH
	spots.append([Transform3D(Basis.IDENTITY, BrigRoom.MID), Vector2(BrigRoom.DECK_R * 2.0 + 0.2, 0.0), 0.6, 0.16])
	spots.append([Transform3D(Basis.IDENTITY, BrigRoom.MID), Vector2(BrigRoom.DECK_R * 2.0 + 0.2, 0.0), 0.42, 0.85])
	spots.append_array(under(BrigRoom.out(180.0, BrigRoom.DECK_R + 0.32), Vector2(BrigRoom.STEPS_W * 2.0, 0.66), 0.7))
	spots.append_array(under(BrigRoom.command() * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.02)), Vector2(0.96, 0.62)))
	var edge := BrigKit.OW / 2.0 + 0.10
	var stairs := BrigUpper.CORNER if two else INF
	for i in 8:
		var a := i * 45.0
		if a + 22.5 != stairs:
			spots.append_array(under(BrigRoom.out(a + 22.5, R / cos(PI / 8.0) - 0.16), Vector2(1.06, 0.74), 0.9))
		for s: float in [-1.0, 1.0]:
			if a + 22.5 != stairs or s < 0.0:
				spots.append([BrigRoom.out(a, R) * Transform3D(Basis.IDENTITY, Vector3(s * (edge + 1.75) / 2.0, 0, 0.14)), Vector2(1.75 - edge, 0.34), 0.5, 0.32])
	for i in BrigRoom.ANGLES.size():
		var a: float = BrigRoom.ANGLES[i]
		# (its foot on the platform, the side its guard stands on)
		spots.append([BrigRoom.out(a, 1.62, up), Vector2(1.16, 0.30), 0.55, 0.26])
		spots.append_array(_in_cell(BrigRoom.out(a, R, 0.058), i))
	# the passage: its walls, the scanner's two posts
	var z0 := BrigRoom.Z0
	var z1 := BrigRoom.MID.z - R - BrigKit.FRONT
	for s: float in [-1.0, 1.0]:
		spots.append([Transform3D(Basis.IDENTITY, Vector3(BrigRoom.DOOR_X + s * BrigRoom.HALF, 0, (z0 + z1) / 2.0)), Vector2(0.06, z1 - z0), 0.5, 0.36])
		spots.append_array(under(Transform3D(Basis.IDENTITY, Vector3(BrigRoom.DOOR_X + s * (BrigRoom.HALF - 0.12), 0, (z0 + z1) / 2.0 - 0.1)), Vector2(0.46, 0.68), 0.9))
	if two:
		spots.append_array(_upstairs())
	var it := lay(root, spots)
	it.layers = layer
	return it


## Under a cell's bunk and its basin.
static func _in_cell(x: Transform3D, i: int) -> Array:
	var deep := BrigKit.FRONT + BrigKit.CELL_D
	var side := BrigRoom.bunk(i)
	return [[x * Transform3D(Basis.IDENTITY, Vector3(side * (BrigKit.CELL_W / 2.0 - 0.37), 0, deep - 1.01)), Vector2(0.74, 2.03), 0.6, 0.24],
		[x * Transform3D(Basis.IDENTITY, Vector3(-side * (BrigKit.CELL_W / 2.0 - 0.25), 0, deep - 0.52)), Vector2(0.5, 1.05), 0.55, 0.22]]


## The brig's second floor (BrigUpper): under its posts, along the foot of its walls,
## in its cells and at the head of the stairs, and round the column on the platform.
static func _upstairs() -> Array:
	var spots := []
	var U := BrigUpper.UP
	var R := BrigUpper.R
	var mid := BrigRoom.MID
	var edge := BrigKit.OW / 2.0 + 0.10
	spots.append([Transform3D(Basis.IDENTITY, mid + Vector3(0, BrigRoom.HIGH, 0)), Vector2(0.62, 0.0), 0.62, 0.12])
	spots.append([Transform3D(Basis.IDENTITY, mid + Vector3(0, BrigRoom.HIGH, 0)), Vector2(0.72, 0.0), 0.40, 0.34])
	for i in BrigUpper.ANGLES.size():
		var a: float = BrigUpper.ANGLES[i]
		if a + 22.5 != BrigUpper.CORNER:
			spots.append_array(under(BrigRoom.out(a + 22.5, R / cos(PI / 8.0) - 0.16, U), Vector2(1.22, 0.74), 0.9))
		for s: float in [-1.0, 1.0]:
			var to := BrigUpper.SIDE / 2.0
			if a == 135.0 and s > 0.0:
				to = BrigKit.CELL_W / 2.0 + 0.12
			elif a == 180.0 and s < 0.0:
				to = BrigUpper.STAIRS.x
			spots.append([BrigRoom.out(a, R, U) * Transform3D(Basis.IDENTITY, Vector3(s * (edge + to) / 2.0, 0, 0.14)), Vector2(to - edge, 0.34), 0.5, 0.32])
		spots.append_array(_in_cell(BrigRoom.out(a, R, U + 0.058), Brig.CELLS + i))
	var back := BrigUpper.BACK_Z
	var x0 := BrigUpper.STAIRS.x
	var x1 := BrigUpper.SIDE_X
	spots.append([Transform3D(Basis.IDENTITY, mid + Vector3((x0 + x1) / 2.0, U, back)), Vector2(x1 - x0, 0.06), 0.5, 0.36])
	spots.append([Transform3D(Basis.IDENTITY, mid + Vector3(x0, U, (back + BrigUpper.HIGH) / 2.0)), Vector2(0.06, BrigUpper.HIGH - back), 0.5, 0.36])
	spots.append_array(under(Transform3D(Basis.IDENTITY, mid + Vector3(x1 - 0.24, U, -7.95)), Vector2(0.44, 1.86)))
	spots.append([Transform3D(Basis.IDENTITY, mid + Vector3((x0 + BrigUpper.STAIRS.y) / 2.0, 0, BrigUpper.LOW)), Vector2(BrigUpper.STAIRS.y - x0, 0.04), 0.5, 0.26])
	return spots
