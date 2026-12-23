class_name DogFight
extends Node3D
## The fighters of a space battle (v0.60). The rules still know a squadron as
## one unit in one place; this flies every craft of it for real, in all three
## directions: they cruise in formation, dive at big ships and break away
## over the hull, and chase each other's tails. Losses go down spinning.
##
## All craft of one kind are one MultiMesh, their engines another; the light
## trails are SpaceFx's.

const FORM := 0
const RUN := 1       ## diving at something
const AWAY := 2      ## breaking off
const DYING := 3
const HANGAR := 4    ## waiting its turn to launch
const HOME := 5      ## coming in to land

const LAY := 0.07    ## seconds of flight in one stretch of a trail

## Where each craft sits in its squadron (across, up, back), in craft lengths.
const SLOTS := [Vector3(0, 0, 0), Vector3(-1.5, -0.2, -1.2), Vector3(1.5, 0.2, -1.2), Vector3(0, 0.5, -2.6),
	Vector3(-3, -0.4, -2.4), Vector3(3, 0.4, -2.4), Vector3(-1.5, 0.3, -3.8), Vector3(1.5, 0.7, -3.8)]

const GLOW_CODE := "
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform;
varying vec4 tint;
void vertex() {
	vec3 c = MODEL_MATRIX[3].xyz;
	float d = distance(c, CAMERA_POSITION_WORLD);
	float s = max(length(MODEL_MATRIX[0].xyz), d * 0.0045);
	tint = COLOR;
	vec3 v = (VIEW_MATRIX * vec4(c, 1.0)).xyz;
	v.xy += (UV - 0.5) * s;
	VERTEX = v;
}
void fragment() {
	float d = length(UV * 2.0 - 1.0);
	ALBEDO = (tint.rgb * pow(max(0.0, 1.0 - d), 2.2) + vec3(1.0) * smoothstep(0.36, 0.0, d) * 0.8) * tint.a;
}
"

class Craft:
	extends RefCounted
	var kind := ""
	var side := ""
	var pos := Vector3.ZERO
	var fwd := Vector3.BACK
	var up := Vector3.UP
	var speed := 0.0
	var state := 0
	var t := 0.0            ## seconds left in this state
	var wp := Vector3.ZERO  ## where it is heading
	var prey: Craft
	var slot := Vector3.ZERO
	var size := 0.3
	var gun := 0.0
	var burst := 0
	var from: Array[Vector3] = []       ## each engine: where the newest stretch of its trail starts
	var piece: Array[int] = []          ## ... and which one that is (SpaceFx.trail)
	var last_way := Vector3.BACK        ## where she pointed then
	var last_t := -9.0                  ## ... and when
	var spin := 0.0
	var seed := 0.0
	var gone := false

	func basis() -> Basis:
		var x := up.cross(fwd).normalized()
		return Basis(x, fwd.cross(x), fwd)


var fx: SpaceFx
var hulls: Array = []      ## [centre, radius] of the big ships, to steer round
var on_hit: Callable       ## (uid, from: Vector3, at: Vector3, lands: float, torpedo: bool)
var _kinds := {}           ## kind -> {mm, node, list, scale}
var _glow := MultiMesh.new()
var _glow_node := MultiMeshInstance3D.new()
var _strays: Array[Craft] = []      ## shot down, still falling
static var _meshes := {}
static var _engines := {}           ## kind -> where its trails start


func _init() -> void:
	_glow.transform_format = MultiMesh.TRANSFORM_3D
	_glow.use_colors = true
	_glow.mesh = CineKit.quad()
	_glow.instance_count = 320
	_glow.visible_instance_count = 0
	_glow_node.multimesh = _glow
	_glow_node.material_override = CineKit.shader_mat(GLOW_CODE)
	_glow_node.custom_aabb = AABB(Vector3.ONE * -2000.0, Vector3.ONE * 4000.0)
	add_child(_glow_node)


func clear() -> void:
	for k in _kinds:
		_kinds[k].node.queue_free()
	_kinds.clear()
	_strays.clear()
	hulls.clear()
	_glow.visible_instance_count = 0


# ---------------------------------------------------------------- the models

## One mesh for the whole craft, a ship length long, bow along +Z.
static func mesh_of(kind: String) -> Array:
	if _meshes.has(kind):
		return _meshes[kind]
	var holder := CineKit.ship(kind, 1.0, false, false)
	var top: Node3D = holder.get_child(0)
	var by_mat := {}
	for mi in top.find_children("*", "MeshInstance3D", true, false):
		var xf := Transform3D.IDENTITY
		var n: Node = mi
		while n != holder:
			if n is Node3D:
				xf = (n as Node3D).transform * xf
			n = n.get_parent()
		xf = Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO) * xf
		var mesh: Mesh = (mi as MeshInstance3D).mesh
		for i in mesh.get_surface_count():
			var m := (mi as MeshInstance3D).get_active_material(i)
			if not by_mat.has(m):
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				by_mat[m] = st
			(by_mat[m] as SurfaceTool).append_from(mesh, i, xf)
	var out := ArrayMesh.new()
	for m in by_mat:
		(by_mat[m] as SurfaceTool).commit(out)
		var use: Material = m
		if m is BaseMaterial3D and m.metallic > 0.3:
			use = m.duplicate()
			use.metallic = 0.25
		out.surface_set_material(out.get_surface_count() - 1, use)
	var b := out.get_aabb()
	holder.free()
	_meshes[kind] = [out, 1.0 / maxf(0.001, maxf(b.size.x, maxf(b.size.y, b.size.z)))]
	return _meshes[kind]


func _kind(kind: String) -> Dictionary:
	if not _kinds.has(kind):
		var made := mesh_of(kind)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = made[0]
		mm.instance_count = 48
		mm.visible_instance_count = 0
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.custom_aabb = AABB(Vector3.ONE * -2000.0, Vector3.ONE * 4000.0)
		add_child(node)
		_kinds[kind] = {"mm": mm, "node": node, "list": [], "scale": float(made[1])}
	return _kinds[kind]


# ---------------------------------------------------------------- squadrons

## `many` craft for a squadron at `at` heading `fwd`. launching = they come
## out of `from` one after another.
func add(kind: String, side: String, many: int, size: float, at: Vector3, fwd: Vector3, launching := false, from := Vector3.ZERO) -> Array:
	var out: Array = []
	var list: Array = _kind(kind).list
	for i in many:
		var c := Craft.new()
		c.kind = kind
		c.side = side
		c.size = size
		c.slot = SLOTS[i % SLOTS.size()] * size
		c.fwd = fwd
		c.seed = randf()
		c.pos = from if launching else at + _turned(fwd) * c.slot
		c.state = HANGAR if launching else FORM
		c.t = 0.35 * i if launching else 0.0
		c.gun = randf()
		list.append(c)
		out.append(c)
	return out


static func _turned(fwd: Vector3) -> Basis:
	var x := Vector3.UP.cross(fwd).normalized()
	if x == Vector3.ZERO:
		x = Vector3.RIGHT
	return Basis(x, fwd.cross(x), fwd)


## The middle of what is still flying.
static func middle(craft: Array, or_at: Vector3) -> Vector3:
	var at := Vector3.ZERO
	var n := 0
	for c in craft:
		if c.state != HANGAR:
			at += c.pos
			n += 1
	return at / n if n > 0 else or_at


## Shot down: some go up at once, some fall away burning first.
func kill(c: Craft) -> void:
	c.prey = null
	if randf() < 0.5:
		_pop(c)
	else:
		c.state = DYING
		c.t = randf_range(0.5, 1.4)
		c.spin = [-1.0, 1.0].pick_random() * randf_range(5.0, 11.0)
		_strays.append(c)
		fx.pop(c.pos, c.size * 0.7, c.fwd * c.speed)


func _pop(c: Craft) -> void:
	fx.pop(c.pos, c.size * 1.7, c.fwd * c.speed * 0.5)
	_drop(c)


func _drop(c: Craft) -> void:
	c.gone = true
	if _kinds.has(c.kind):
		_kinds[c.kind].list.erase(c)


## The squadron leaves the battle without a bang: `jumped` to hyperspace, or
## it has landed.
func leave(craft: Array, jumped: bool) -> void:
	for c in craft:
		if jumped and c.state != HANGAR:
			fx.flash(c.pos, c.size * 5.0, Color(0.6, 0.82, 1.0), 0.4)
			fx.bolt(c.pos, c.pos + c.fwd * 40.0, Color(0.6, 0.82, 1.0, 0.8), c.size * 0.35, 14.0, 130.0)
		_drop(c)
	craft.clear()


# ---------------------------------------------------------------- flying

## One squadron, one frame. anchor = where the rules have it, head = the way
## it is going. foe: {} or {uid, at, size, craft (their list, for a dogfight),
## point: Callable -> a spot on the hull to aim at}.
func fly(craft: Array, anchor: Vector3, head: Vector3, foe: Dictionary, bomber: bool, col: Color, dt: float) -> void:
	var turned := _turned(head)
	for c: Craft in craft:
		if c.state == HANGAR:
			c.t -= dt
			if c.t > 0.0:
				continue
			c.state = FORM
			c.last_t = -9.0
			c.speed = 7.0
			fx.flash(c.pos, c.size * 2.0, Color(0.6, 0.8, 1.0), 0.25)
		var leash := c.pos.distance_to(anchor)
		var want := Vector3.ZERO
		var pace := 5.5
		var nimble := 3.0 if not bomber else 1.8
		if foe.is_empty():
			# In formation behind the leader.
			if c.state != FORM:
				c.state = FORM
				c.prey = null
			var place := anchor + turned * c.slot + Vector3(0, sin(fx.now * 0.9 + c.seed * 9.0) * c.size * 0.15, 0)
			want = place - c.pos
			var gap := want.length()
			pace = clampf(gap * 2.2, 0.0, 40.0) + 0.4
			if gap < c.size * 1.6:
				want = head * (c.size * 1.6 - gap) * 2.0 + want
			nimble = 4.0
		else:
			var rivals: Array = foe.get("craft", [])
			c.t -= dt
			if c.state == FORM:
				_dive(c, foe, rivals, bomber)
			if c.state == RUN:
				if not rivals.is_empty():
					if c.prey == null or c.prey.gone:
						c.prey = rivals.pick_random()
					c.wp = c.prey.pos + c.prey.fwd * c.prey.speed * 0.25
					if c.t <= 0.0 or c.pos.distance_to(c.wp) < c.size * 2.0:
						_break(c, foe)
				elif c.pos.distance_to(c.wp) < float(foe.size) * 0.2 + 0.7 or c.t <= 0.0:
					_break(c, foe)
			elif c.t <= 0.0 or c.pos.distance_to(c.wp) < 0.7:
				_dive(c, foe, rivals, bomber)
			want = c.wp - c.pos
			pace = 6.0 if not bomber else 4.2
			if leash > 11.0:
				# Strayed too far from where the rules have the squadron.
				want = want.normalized().lerp((anchor - c.pos).normalized(), clampf((leash - 11.0) / 6.0, 0.0, 1.0))
				pace += (leash - 11.0) * 1.2
			_shoot(c, foe, bomber, col, dt)
		_steer(c, want, pace, nimble, dt)
		_trail(c, col)


func _dive(c: Craft, foe: Dictionary, rivals: Array, bomber: bool) -> void:
	c.state = RUN
	c.t = randf_range(2.4, 4.6)
	c.burst = 0
	if rivals.is_empty():
		c.wp = (foe.point as Callable).call(c.pos) if foe.has("point") else foe.at
		c.t = 6.0 if bomber else 4.5
	else:
		c.prey = rivals.pick_random()
		c.wp = c.prey.pos


func _break(c: Craft, foe: Dictionary) -> void:
	c.state = AWAY
	c.prey = null
	var out: Vector3 = (c.pos - (foe.at as Vector3)).normalized()
	var wild := Vector3(randfn(0, 0.8), randfn(0.15, 0.6), randfn(0, 0.8))
	c.wp = c.pos + (c.fwd * 1.3 + out * 0.9 + wild).normalized() * (float(foe.size) * 0.5 + randf_range(2.5, 4.5))
	c.t = randf_range(0.9, 1.9)


func _steer(c: Craft, want: Vector3, pace: float, nimble: float, dt: float) -> void:
	var dir := want.normalized() if want.length() > 0.001 else c.fwd
	# Round the big ships, not through them.
	for h in hulls:
		var off: Vector3 = c.pos - (h[0] as Vector3)
		var r: float = float(h[1]) + 0.5
		var d := off.length()
		if d < r and d > 0.01:
			dir = (dir + off / d * (1.0 - d / r) * 3.5).normalized()
	var turn := c.fwd.angle_to(dir)
	if turn > 0.0005:
		var step := minf(turn, nimble * dt)
		var axis := c.fwd.cross(dir)
		axis = axis.normalized() if axis.length() > 0.0001 else c.up
		c.fwd = c.fwd.rotated(axis, step).normalized()
		# Bank into the turn.
		var pull := axis.cross(c.fwd) * minf(1.0, turn * 1.6)
		c.up = c.up.lerp((Vector3.UP * 0.55 + pull * 1.5).normalized(), 1.0 - exp(-dt * 5.0))
	else:
		c.up = c.up.lerp(Vector3.UP, 1.0 - exp(-dt * 2.0))
	c.up = (c.up - c.fwd * c.up.dot(c.fwd)).normalized()
	if c.up == Vector3.ZERO:
		c.up = Vector3.UP if absf(c.fwd.y) < 0.9 else Vector3.RIGHT
	c.speed = lerpf(c.speed, pace, 1.0 - exp(-dt * 2.5))
	c.pos += c.fwd * c.speed * dt


func _shoot(c: Craft, foe: Dictionary, bomber: bool, col: Color, dt: float) -> void:
	if c.state != RUN or not foe.get("hot", true):
		return
	c.gun -= dt
	if c.gun > 0.0:
		return
	var to := c.wp - c.pos
	var far := to.length()
	if far > (8.0 if bomber else 6.0) or c.fwd.angle_to(to) > 0.3:
		c.gun = 0.08
		return
	var bas := c.basis()
	if bomber and (foe.get("craft", []) as Array).is_empty():
		var at: Vector3 = c.wp
		var lands := fx.bolt(c.pos, at, Color(0.75, 0.8, 1.0) if c.side == "republic" else Color(1.0, 0.5, 0.35), 0.14, 0.35, 7.0)
		if on_hit.is_valid():
			on_hit.call(int(foe.uid), c.pos, at, lands, true)
		c.gun = 1.1
		return
	var spot := c.wp + Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)) * (0.12 if foe.has("point") else 0.3)
	for s in [-1.0, 1.0]:
		var from: Vector3 = c.pos + bas * Vector3(s * c.size * 0.3, 0, c.size * 0.3)
		var past := spot if foe.has("point") else from + (spot - from) * 1.8
		var lands := fx.bolt(from, past, col, 0.028, 0.42, 26.0)
		if s > 0.0 and on_hit.is_valid() and foe.has("point"):
			on_hit.call(int(foe.uid), from, spot, lands, false)
	c.burst += 1
	c.gun = 0.13 if c.burst % 5 != 0 else randf_range(0.5, 0.9)


## A trail from every engine. The stretch she is flying now grows with her,
## frame by frame; after LAY seconds the next one starts where it ended.
func _trail(c: Craft, col: Color) -> void:
	var since := fx.now - c.last_t
	var bas := c.basis()
	var jets := _jets(c.kind)
	if c.speed <= 1.2 or since > 0.5:
		_cut(c, bas, jets)       # (standing still, or the battle stood still)
		return
	if since <= 0.0:
		return
	var burning := c.state == DYING
	var ink := Color(1.0, 0.42, 0.12, 0.95) if burning else Color(col, clampf(0.25 + c.speed / 11.0, 0.3, 0.85))
	for i in jets.size():
		var at: Vector3 = c.pos + bas * (jets[i] as Vector3) * c.size
		c.piece[i] = fx.trail(c.from[i], c.last_way, c.last_t, at, c.fwd, fx.now, c.size * (0.3 if jets.size() == 1 else 0.21), ink, c.seed, burning, c.piece[i])
	if since >= LAY:
		_cut(c, bas, jets)


## The next stretch starts here.
func _cut(c: Craft, bas: Basis, jets: Array) -> void:
	c.from.resize(jets.size())
	c.piece.resize(jets.size())
	for i in jets.size():
		c.from[i] = c.pos + bas * (jets[i] as Vector3) * c.size
		c.piece[i] = -1
	c.last_way = c.fwd
	c.last_t = fx.now


## Where her engines are from her middle (bow +Z), for a craft of size 1. A
## pair at most: a trail from each of three would be a smear.
static func _jets(kind: String) -> Array:
	if not _engines.has(kind):
		var out: Array = []
		for e in CineKit.info(kind).engines:
			out.append(Vector3(-float(e[0]), float(e[1]), -float(e[2])) * float(mesh_of(kind)[1]))
		if out.size() > 2:
			out = [out[0], out[-1]]
		_engines[kind] = out if not out.is_empty() else [Vector3(0, 0, -0.4) * float(mesh_of(kind)[1])]
	return _engines[kind]


## After every squadron has flown: the falling ones, and all the models.
func frame(dt: float) -> void:
	for c in _strays.duplicate():
		c.t -= dt
		c.fwd = (c.fwd + Vector3(sin(c.seed * 40.0 + c.t * 3.0), -0.5, cos(c.seed * 30.0)) * dt * 0.8).normalized()
		c.up = c.up.rotated(c.fwd, c.spin * dt)
		c.up = (c.up - c.fwd * c.up.dot(c.fwd)).normalized()
		c.pos += c.fwd * c.speed * dt
		_trail(c, Color.WHITE)
		if randf() < dt * 14.0:
			fx.fire(c.pos, c.size * randf_range(0.7, 1.3), 0.6)
		if c.t <= 0.0:
			_strays.erase(c)
			_pop(c)
	var g := 0
	for k in _kinds:
		var kd: Dictionary = _kinds[k]
		var list: Array = kd.list
		var mm: MultiMesh = kd.mm
		if list.size() > mm.instance_count:
			mm.instance_count = list.size() + 32
		var n := 0
		var glow: Color = CineKit.info(k).glow
		var jets := _jets(k)
		var bright := 0.5 if jets.size() == 1 else 0.36
		for c: Craft in list:
			if c.state == HANGAR:
				continue
			var sc: float = c.size * float(kd.scale)
			var bas := c.basis()
			mm.set_instance_transform(n, Transform3D(bas.scaled(Vector3.ONE * sc), c.pos))
			n += 1
			if c.state == DYING:
				continue
			for j: Vector3 in jets:
				if g < _glow.instance_count:
					_glow.set_instance_transform(g, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * c.size * bright), c.pos + bas * j * c.size))
					_glow.set_instance_color(g, Color(glow, 0.5 + 0.3 * clampf(c.speed / 6.0, 0.0, 1.0)))
					g += 1
		mm.visible_instance_count = n
	_glow.visible_instance_count = g
