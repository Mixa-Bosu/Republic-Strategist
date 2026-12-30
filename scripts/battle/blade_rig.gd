class_name BladeRig
extends DroidRig
## A commando droid with a vibrosword and no blaster: the droid that comes to
## you, in a boarding fight. Its feet are the commando's own clips where it
## walks with care, and the hand-to-hand ones (assets/anims/droid_blade.res,
## library "blade") for everything with the sword up.

const LIB := "res://assets/anims/droid_blade.res"
## What it plays for the clips every droid is asked for.
const FOR := {"idle": "blade/idle", "idle_aiming": "blade/idle", "idle_crouching": "blade/idle", "idle_crouching_aiming": "blade/idle",
	"run_forward": "blade/run", "walk_forward": "blade/walk"}
const LONG := 0.98                     # the sword, pommel to tip (metres)
const GRIP := 0.13                     # from its pommel to the middle of its fist
const EDGE := Color("bfe9ff")

static var _mesh: Mesh
static var _edge_mat: ShaderMaterial

var _sword: Node3D
var _act := ""                         # the one-off clip it is in
var _act_left := 0.0


func _build_rigged(droid_kind: String, commander: bool, variant: String) -> bool:
	if not super(droid_kind, commander, variant):
		return false
	var lib := _lib(LIB)
	if lib != null:
		_player.add_animation_library("blade", lib)
	_sword = Node3D.new()
	var m := MeshInstance3D.new()
	m.mesh = sword()
	_sword.add_child(m)
	add_child(_sword)
	return true


func _clip_of(clip: String) -> String:
	var c := String(FOR.get(clip, clip))
	return c if _player != null and _player.has_animation(c) else clip


func drive(clip: String, speed := 1.0, blend := 0.2) -> void:
	super("" if clip == "" else _clip_of(clip), speed, blend)


func _play_state(blend: float) -> void:
	if _drive == "" and _player != null and not _dying:
		_clip_state = state
		_player.play(_clip_of(String(CLIP_FOR.get(state, "idle"))), blend)
		return
	super(blend)


## One of its own clips once ("swing", "block", "react_gut"), then back to what
## it was doing. from, to: the part of it that is played (seconds; 0 = the end).
func gesture(clip: String, blend := 0.12, speed := 1.0, from := 0.0, to := 0.0) -> bool:
	var c := "blade/" + clip.get_slice("/", 1) if clip.contains("/") else "blade/" + clip
	if _player == null or _dying or not _player.has_animation(c):
		return false
	_player.speed_scale = speed
	_player.play(c, blend)
	if from > 0.0:
		_player.seek(from)
	_act = c
	_act_left = ((to if to > 0.0 else _player.current_animation_length - 0.2) - from) / speed
	return true


## Out of the clip it is in, in so many seconds.
func ends_gesture(blend := 0.15) -> void:
	_act_left = 0.0
	_act = ""
	if _player != null and not _dying:
		_play_state(blend)


func _process(delta: float) -> void:
	if _act_left > 0.0 and not _dying:
		_t += delta
		_act_left -= delta
		if _act_left > 0.0:
			return
		_act = ""
		_play_state(0.25)
	if _player != null and not _dying and _drive == "" and String(_player.current_animation) == _clip_of(String(CLIP_FOR.get(state, "idle"))):
		return                             # (DroidRig would start it over: it knows it by its other name)
	super(delta)


## For its BodyLayer: its fist goes round the grip, whatever the clip's fingers do.
func hold_weapon(_layer: BodyLayer, _w: float, _aim: Vector3) -> void:
	if _hand_r == -1 or _sword == null:
		return
	var to_rig := global_transform.affine_inverse() * _sk.global_transform
	var hand := to_rig * _sk.get_bone_global_pose(_hand_r)
	var b := hand.basis.orthonormalized()
	# (A hand's x runs along its fingers, y out of its back; the sword comes
	# out on the thumb's side, a little forward.)
	var up := (-b.z * 0.96 + b.x * 0.28).normalized()
	var flat := (b.x - up * b.x.dot(up)).normalized()
	_sword.transform = Transform3D(Basis(flat.cross(up), up, flat).orthonormalized(), hand.origin + b * PALM)
	_curl("R")
	_curl("L")


func _curl(side: String) -> void:
	var hand := _hand_r if side == "R" else _hand_l
	var turn := _sk.get_bone_global_pose(hand).basis.orthonormalized()
	for f in 2:
		var chain: Array = _fingers(side)[f]
		if chain.has(-1):
			continue
		for i in 3:
			var from := _sk.get_bone_global_pose(chain[i]).origin
			var to := _sk.get_bone_global_pose(chain[i + 1]).origin
			var a := deg_to_rad([50.0, 125.0, 195.0][i])
			BodyLayer._turn(_sk, chain[i], BodyLayer._arc(to - from, turn * Vector3(cos(a), -sin(a), 0)))


## The end of its blade, in the world.
func tip() -> Vector3:
	return _sword.global_transform * Vector3(0, LONG - GRIP, 0) if _sword != null and _sword.is_inside_tree() else global_transform * Vector3(0, 1.2, 0.8)


func middle() -> Vector3:
	return _sword.global_transform * Vector3(0, LONG * 0.42, 0) if _sword != null and _sword.is_inside_tree() else tip()


func muzzle() -> Vector3:
	return tip()


## It is done for: the sword leaves its hand, turns over and lies where it falls.
func drop(into: Node3D, push: Vector3, floor_y: float) -> void:
	if _sword == null or not _sword.is_inside_tree() or not into.is_inside_tree():
		return
	var s := _sword
	_sword = null
	var from := s.global_transform
	remove_child(s)
	into.add_child(s)
	s.global_transform = from
	var way := (push * Vector3(1, 0, 1)).limit_length(2.0) * 0.35 + Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3))
	var to := Vector3(from.origin.x + way.x, floor_y + 0.02, from.origin.z + way.z)
	# (Flat on its side, whichever way it points.)
	var lie := Basis(Vector3.UP, randf() * TAU) * Basis(Vector3.BACK, PI * 0.5) * Basis(Vector3.UP, PI * 0.5)
	var q0 := from.basis.get_rotation_quaternion()
	var q1 := lie.get_rotation_quaternion()
	var tw := s.create_tween()
	tw.tween_method(func(k: float):
		var at := from.origin.lerp(to, k) + Vector3.UP * 1.4 * k * (1.0 - k)
		s.global_transform = Transform3D(Basis(q0.slerp(q1, minf(1.0, k * 1.1)) * Quaternion(Vector3.RIGHT, (1.0 - k) * TAU)), at), 0.0, 1.0, 0.5)
	tw.tween_callback(func(): Sfx.play_at("blade_clash", s, -9.0, 0.05, 1.25))


func play_death() -> bool:
	if _sword != null:
		_sword.visible = false
	return super()


# ---------------------------------------------------------------- the sword

## A plain, straight thing: a long grip with no guard to speak of, a dark spine
## and a pale edge that hums. The blade runs along +y, its edge along +z, and
## the fist closes round the origin.
static func sword() -> Mesh:
	if _mesh != null:
		return _mesh
	var am := ArrayMesh.new()
	var y0 := -GRIP
	# The grip: ribbed, eight-sided, flat on two sides.
	var grip := SurfaceTool.new()
	grip.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := [[y0, 0.0], [y0, 0.019], [y0 + 0.02, 0.021], [y0 + 0.022, 0.016]]
	for i in 9:
		rings.append([y0 + 0.03 + i * 0.024, 0.0155 if i % 2 == 0 else 0.0175])
	rings.append_array([[y0 + 0.245, 0.017], [y0 + 0.25, 0.026], [y0 + 0.268, 0.026], [y0 + 0.275, 0.014]])
	for r in rings.size() - 1:
		for k in 8:
			var a0 := TAU * k / 8.0
			var a1 := TAU * (k + 1) / 8.0
			var at := func(ring: Array, a: float) -> Vector3:
				return Vector3(cos(a) * float(ring[1]) * 0.72, float(ring[0]), sin(a) * float(ring[1]) * 1.15)
			var q := [at.call(rings[r], a0), at.call(rings[r], a1), at.call(rings[r + 1], a1), at.call(rings[r + 1], a0)]
			for v in [0, 2, 1, 0, 3, 2]:
				grip.add_vertex(q[v])
	grip.generate_normals()
	grip.commit(am)
	am.surface_set_material(0, Models.mat(Color("1b1d21"), 0.35, 0.6))
	# The blade: a spine and a bevel, cut off slantwise at the tip.
	var top := LONG + y0
	var root := y0 + 0.27
	var blade := SurfaceTool.new()
	blade.begin(Mesh.PRIMITIVE_TRIANGLES)
	var edge := SurfaceTool.new()
	edge.begin(Mesh.PRIMITIVE_TRIANGLES)
	# [y, back z, bevel z, edge z, half its thickness]
	var cut := [[root, -0.017, 0.006, 0.02, 0.0042], [root + 0.05, -0.02, 0.008, 0.026, 0.0042],
		[top - 0.13, -0.017, 0.007, 0.023, 0.0034], [top - 0.0, -0.016, -0.0155, -0.015, 0.0006]]
	for i in cut.size() - 1:
		var a: Array = cut[i]
		var c: Array = cut[i + 1]
		for s: float in [1.0, -1.0]:
			var quad := func(tool: SurfaceTool, z0: int, z1: int, x0: float, x1: float):
				var p := [Vector3(s * x0 * a[4], a[0], a[z0]), Vector3(s * x1 * a[4], a[0], a[z1]),
					Vector3(s * x1 * c[4], c[0], c[z1]), Vector3(s * x0 * c[4], c[0], c[z0])]
				for v in ([0, 1, 2, 0, 2, 3] if s < 0.0 else [0, 2, 1, 0, 3, 2]):
					tool.add_vertex(p[v])
			quad.call(blade, 1, 2, 1.0, 1.0)
			quad.call(edge, 2, 3, 1.0, 0.0)
		# Its back.
		for v in [[1.0, a], [-1.0, a], [-1.0, c], [1.0, a], [-1.0, c], [1.0, c]]:
			blade.add_vertex(Vector3(v[0] * v[1][4], v[1][0], v[1][1]))
	blade.generate_normals()
	blade.commit(am)
	am.surface_set_material(1, Models.mat(Color("5b626c"), 0.75, 0.32))
	edge.generate_normals()
	edge.commit(am)
	am.surface_set_material(2, _hum())
	_mesh = am
	return am


## The edge trembles too fast to see: a pale light that runs up it.
static func _hum() -> ShaderMaterial:
	if _edge_mat == null:
		var sh := Shader.new()
		sh.code = "shader_type spatial;
render_mode cull_disabled, shadows_disabled;
uniform vec3 col : source_color;
varying float up;
void vertex() { up = VERTEX.y; VERTEX.x += sin(TIME * 160.0 + VERTEX.y * 90.0) * 0.0012; }
void fragment() {
	float run = pow(0.5 + 0.5 * sin(up * 22.0 - TIME * 26.0), 4.0);
	ALBEDO = col * 0.55;
	METALLIC = 0.2;
	ROUGHNESS = 0.3;
	EMISSION = col * (0.35 + 0.8 * run);
}
"
		_edge_mat = ShaderMaterial.new()
		_edge_mat.shader = sh
		_edge_mat.set_shader_parameter("col", EDGE)
	return _edge_mat
