class_name RadioPack
extends Node3D
## The long-range radio on a radio droid's back (RadioRig): a set with two
## power cells, a mast that runs up when it calls, and a small dish on top that
## opens and turns while the call is on the air. Built here from plain shapes.
## Its own space: the droid's back is at z = 0, its left is +x, the set sticks out to -z, y = 0
## is the bottom of it.

const SIZE := Vector3(0.27, 0.36, 0.12)
const MAST := Vector3(-0.085, 0.35, -0.065)     # the foot of the mast
const STEP := 0.44                             # each of its three lengths
const DOWN := 0.07                             # how much of the next length shows when it is run in
const DISH := 0.15
const HOOK := Vector3(0.21, 0.2, -0.05)      # where the handset hangs
const LEAD := Vector3(0.1, 0.05, -0.12)       # where its lead comes out
const RED := Color("ff4a38")

static var _parts := {}

var on := false                # on the air
var dead := false              # shot, or the call was cut off for good
var up := 0.0                  # 0 to 1: how far the mast is out
var _t := randf() * 5.0
var _limp := 0.0               # the dish hangs after a call was cut off
var _mast: Array[Node3D] = []
var _dish: Node3D
var _lamp: StandardMaterial3D
var _panel: StandardMaterial3D
var _waves: Array = []         # [ring, its material]


func _init() -> void:
	var dark := _mat("3b3a35", 0.35, 0.6)
	var plate := _mat("8f8468", 0.25, 0.55)
	var steel := _mat("8b8d8c", 0.5, 0.4)
	var red := _mat("9c3022", 0.2, 0.6)
	_add(self, _part("box", func(): return block(SIZE, 0.018)), dark, Vector3(0, SIZE.y * 0.5, -SIZE.z * 0.5 - 0.02))
	_add(self, _part("lid", func(): return block(Vector3(0.21, 0.15, 0.03), 0.01)), plate, Vector3(0, 0.255, -SIZE.z - 0.028))
	_add(self, _part("band", func(): return block(Vector3(0.276, 0.028, 0.126), 0.006)), red, Vector3(0, 0.155, -SIZE.z * 0.5 - 0.02))
	_add(self, _part("strap", func(): return block(Vector3(0.05, 0.4, 0.03), 0.006)), dark, Vector3(0, 0.2, -0.005))
	for x in [-1.0, 1.0]:
		_add(self, _part("cell", func(): return tube(0.034, 0.27, 12)), plate, Vector3(x * 0.155, 0.16, -0.085))
		_add(self, _part("cap", func(): return tube(0.038, 0.03, 12)), dark, Vector3(x * 0.155, 0.305, -0.085))
		_add(self, _part("cap", func(): return tube(0.038, 0.03, 12)), dark, Vector3(x * 0.155, 0.025, -0.085))
	for i in 5:
		_add(self, _part("vent", func(): return block(Vector3(0.17, 0.008, 0.02), 0.002)), steel, Vector3(0, 0.035 + i * 0.02, -SIZE.z - 0.018))
	# The dial and three lamps on the lid.
	_add(self, _part("dial", func(): return tube(0.026, 0.02, 14)), steel, Vector3(-0.058, 0.265, -SIZE.z - 0.046), Vector3(90, 0, 0))
	_panel = Models.glow(Color("4a1510"), 1.0)
	for i in 3:
		_add(self, _part("lamp", func(): return tube(0.0085, 0.012, 8)), _panel, Vector3(0.015 + i * 0.03, 0.275, -SIZE.z - 0.046), Vector3(90, 0, 0))
	_add(self, _part("foot", func(): return tube(0.026, 0.07, 10)), dark, MAST + Vector3(0, 0.02, 0))
	var on_to: Node3D = self
	for i in 3:
		var n := Node3D.new()
		on_to.add_child(n)
		_add(n, _part("mast%d" % i, func(): return tube(0.0125 - i * 0.003, STEP, 8)), steel if i != 1 else plate, Vector3(0, STEP * 0.5, 0))
		_add(n, _part("joint%d" % i, func(): return tube(0.0165 - i * 0.003, 0.02, 8)), dark, Vector3(0, STEP, 0))
		_mast.append(n)
		on_to = n
	_dish = Node3D.new()
	on_to.add_child(_dish)
	_dish.position.y = STEP + 0.02
	_add(_dish, _part("dish", func(): return bowl(DISH, 0.05)), plate, Vector3.ZERO)
	_add(_dish, _part("horn", func(): return tube(0.005, 0.11, 6)), steel, Vector3(0, 0.055, 0))
	_lamp = Models.glow(RED, 1.0)
	var bulb := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.016
	ball.height = 0.032
	ball.radial_segments = 10
	ball.rings = 5
	bulb.mesh = ball
	bulb.material_override = _lamp
	bulb.position.y = 0.115
	_dish.add_child(bulb)
	for i in 3:
		var m := Models.glow(RED, 0.0)
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var w := MeshInstance3D.new()
		w.mesh = _part("wave", func():
			var tor := TorusMesh.new()
			tor.inner_radius = 0.94
			tor.outer_radius = 1.0
			tor.rings = 40
			tor.ring_segments = 6
			return tor)
		w.material_override = m
		w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		w.visible = false
		_dish.add_child(w)
		_waves.append([w, m])
	_pose()


## How far up its dish is: where a beam of light or a word would go (world space).
func top() -> Vector3:
	return _dish.global_position if _dish.is_inside_tree() else global_position + Vector3(0, 1, 0)


## Cut off: the lamps go dark and the dish drops.
func cut(for_good := false) -> void:
	on = false
	dead = dead or for_good
	_limp = 1.0


func _process(delta: float) -> void:
	_t += delta
	var want := 1.0 if on else 0.0
	if on:
		_limp = move_toward(_limp, 0.0, delta * 3.0)
	elif _limp > 0.0:
		want = up if dead else (0.0 if _limp < 0.35 else up)     # (it hangs a moment, then the mast runs in)
		if not dead:
			_limp = move_toward(_limp, 0.0, delta * 0.7)
	up = move_toward(up, want, delta * 1.25)
	_pose()
	var beat := fmod(_t, 0.9)
	var lit := (1.0 if beat < 0.12 or (beat > 0.24 and beat < 0.36) else 0.12) if on else (0.0 if dead else (1.0 if fmod(_t, 2.4) < 0.1 else 0.06))
	_lamp.albedo_color = Color("2a0806").lerp(RED.lightened(0.3), lit)
	_lamp.emission_energy_multiplier = 0.1 + 3.4 * lit
	_panel.albedo_color = Color("2a0b08").lerp(Color("ff7a4a"), (0.5 + 0.5 * sin(_t * 23.0)) if on else 0.15 * (0.0 if dead else 1.0))
	for i in _waves.size():
		var w: MeshInstance3D = _waves[i][0]
		w.visible = on and up > 0.8
		if w.visible:
			var k := fposmod(_t / 1.5 + float(i) / _waves.size(), 1.0)
			w.position.y = 0.15 + k * 1.15
			w.scale = Vector3.ONE * (0.09 + k * 0.52)
			(_waves[i][1] as StandardMaterial3D).albedo_color = Color(RED, 0.75 * sin(PI * minf(1.0, k * 1.15 + 0.1)) * (1.0 - k * 0.5))


func _pose() -> void:
	var k := up * up * (3.0 - 2.0 * up)
	for i in 3:
		_mast[i].position = MAST if i == 0 else Vector3(0, lerpf(DOWN, STEP, clampf(k * 1.5 - (2 - i) * 0.25, 0.0, 1.0)), 0)
	# Run in, the first length stands inside its foot.
	_mast[0].position.y = MAST.y - lerpf(STEP - 0.12, 0.0, k)
	# Its back leans when it kneels: the mast doesn't, or not much.
	if is_inside_tree():
		var sky := (global_basis.orthonormalized().inverse() * Vector3.UP).normalized()
		var by := Vector3.UP.angle_to(sky) * 0.8 * k * (0.0 if dead else 1.0)
		_mast[0].basis = Basis(Vector3.UP.cross(sky).normalized(), by) if by > 0.01 else Basis.IDENTITY
	# Run in, the dish lies back against the mast; out, it looks up and turns.
	var tilt := lerpf(-0.15, 0.62, k)
	tilt = lerpf(tilt, 2.3 + 0.12 * sin(_t * 5.0) * _limp, smoothstep(0.0, 1.0, _limp) * k)
	_dish.rotation = Vector3(tilt, (_t * 0.9 if on else _dish.rotation.y), 0)
	_dish.scale = Vector3.ONE * lerpf(0.55, 1.0, k)


# ---------------------------------------------------------------- shapes

static func _mat(col: String, metal: float, rough: float) -> StandardMaterial3D:
	return Models.mat(Color(col), metal, rough)


static func _part(name_: String, make: Callable) -> Mesh:
	if not _parts.has(name_):
		_parts[name_] = make.call()
	return _parts[name_]


static func _add(to: Node3D, mesh: Mesh, m: Material, at: Vector3, turn := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = at
	mi.rotation_degrees = turn
	to.add_child(mi)
	return mi


static func tube(r: float, h: float, sides: int) -> Mesh:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	c.radial_segments = sides
	c.rings = 1
	return c


## A box with its edges cut off, `c` wide.
static func block(size: Vector3, c: float) -> Mesh:
	var h := size * 0.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# A corner point belonging to the face that looks along `axis`.
	var at := func(s: Vector3, axis: int) -> Vector3:
		var p := Vector3(s.x * (h.x - c), s.y * (h.y - c), s.z * (h.z - c))
		p[axis] = s[axis] * h[axis]
		return p
	var face := func(pts: Array):
		var mid := Vector3.ZERO
		for p in pts:
			mid += p
		var n: Vector3 = ((pts[1] - pts[0]) as Vector3).cross(pts[2] - pts[0]).normalized()
		if n.dot(mid) < 0.0:
			n = -n
		else:
			pts = pts.duplicate()
			pts.reverse()                 # (Godot's front faces go round clockwise)
		for i in range(1, pts.size() - 1):
			for p in [pts[0], pts[i], pts[i + 1]]:
				st.set_normal(n)
				st.add_vertex(p)
	for a in 3:
		var b := (a + 1) % 3
		var d := (a + 2) % 3
		for s in [-1.0, 1.0]:
			var q := []
			for e in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
				var v := Vector3.ZERO
				v[a] = s
				v[b] = e[0]
				v[d] = e[1]
				q.append(at.call(v, a))
			face.call(q)
			for s2 in [-1.0, 1.0]:
				var v1 := Vector3.ZERO
				v1[a] = s
				v1[b] = s2
				v1[d] = -1.0
				var v2 := v1
				v2[d] = 1.0
				face.call([at.call(v1, a), at.call(v2, a), at.call(v2, b), at.call(v1, b)])
	for x in [-1.0, 1.0]:
		for y in [-1.0, 1.0]:
			for z in [-1.0, 1.0]:
				var v := Vector3(x, y, z)
				face.call([at.call(v, 0), at.call(v, 1), at.call(v, 2)])
	return st.commit()


## A shallow dish, open to +y, seen from both sides.
static func bowl(r: float, deep: float) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 20
	var rings := 4
	var pt := func(i: int, k: int, out: float) -> Vector3:
		var q := float(k) / rings
		var a := TAU * i / sides
		return Vector3(cos(a) * r * q, deep * q * q - out * 0.008, sin(a) * r * q)
	for side in [0.0, 1.0]:
		for i in sides:
			for k in rings:
				var p := [pt.call(i, k, side), pt.call(i + 1, k, side), pt.call(i + 1, k + 1, side), pt.call(i, k + 1, side)]
				var tris := [[0, 1, 2], [0, 2, 3]] if side == 0.0 else [[0, 2, 1], [0, 3, 2]]
				for tr in tris:
					for j in tr:
						var v: Vector3 = p[j]
						var n := Vector3(-v.x * 2.0 * deep / (r * r), 1.0, -v.z * 2.0 * deep / (r * r)).normalized()
						st.set_normal(n if side == 0.0 else -n)
						st.add_vertex(v)
	return st.commit()
