extends RefCounted
## Jygat from some kilometres off: glassy towers that taper, step back and end
## in points, their feet in the haze, the lamps still on in some of the windows.
## All the towers are one mesh, all the lamps another; neither takes any light.

const HAZE := Color("63524f")       ## the sky low down, before the exposure
const BODY := Color("33354c")
const SUNNY := Color("76605f")      ## a side that has the last of the sun
const SUN := Vector2(0.78, 0.62)    ## where that comes from (x, z)
const FOOT := -20.0                 ## metres, under the hills before it
const DEEP := 54.0                  ## how far up the haze reaches
const STOREY := 2.9
const LAMPS := [Color("ffbe74"), Color("ffd9a4"), Color("f2ecdf"), Color("ffa95c"), Color("b9d4ff")]

var _st := SurfaceTool.new()
var _lit := SurfaceTool.new()
var _r: RandomNumberGenerator
var _far := 0.0                     # 0 the near row, 1 lost in the haze


static func put(up: Node3D, r: RandomNumberGenerator) -> void:
	var c := new()
	c._r = r
	c._lay(up)


func _lay(up: Node3D) -> void:
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_lit.begin(Mesh.PRIMITIVE_TRIANGLES)
	_far = 0.62
	for i in 44:
		var x := _r.randfn(-8.0, 66.0)
		_tower(Vector2(x, _r.randf_range(-395.0, -335.0)), maxf(16.0, 88.0 * exp(-pow((x + 8.0) / 78.0, 2.0)) * _r.randf_range(0.45, 1.0)), _r.randi() % 4)
	_far = 0.18
	for i in 34:
		var x := _r.randfn(-14.0, 40.0)
		_tower(Vector2(x, _r.randf_range(-300.0, -262.0)), maxf(12.0, 58.0 * exp(-pow((x + 14.0) / 46.0, 2.0)) * _r.randf_range(0.45, 1.0)), _r.randi() % 4)
	# (the three you know it by)
	_far = 0.05
	_tower(Vector2(-39.0, -256.0), 62.0, 1)
	_tower(Vector2(-11.0, -252.0), 80.0, 2)
	_tower(Vector2(9.0, -258.0), 55.0, 0)
	var glass := StandardMaterial3D.new()
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.vertex_color_use_as_albedo = true
	glass.vertex_color_is_srgb = true
	glass.disable_fog = true
	var lamps := glass.duplicate() as StandardMaterial3D
	lamps.albedo_color = Color(1.45, 1.45, 1.45)
	for e in [[_st, glass], [_lit, lamps]]:
		var m := MeshInstance3D.new()
		m.mesh = (e[0] as SurfaceTool).commit()
		m.material_override = e[1]
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		up.add_child(m)


## kind: 0 steps back to a mast, 1 runs up into a point, 2 cut off aslant like a
## crystal with a smaller one at its side, 3 a plain block with something on its roof.
func _tower(at: Vector2, tall: float, kind: int) -> void:
	var wide := lerpf(4.2, 7.6, clampf(tall / 60.0, 0.0, 1.0)) * _r.randf_range(0.8, 1.2)
	var turn := _r.randf_range(-0.5, 0.5)
	match kind:
		0:
			var y := 0.0
			var w := wide
			for k in [0.52, 0.29, 0.19]:
				_prism(at, w, w * 0.95, y, y + tall * k, 4, turn)
				y += tall * k
				w *= 0.72
			_prism(at, 0.45, 0.15, y, y + tall * 0.22, 4, turn, false)
			if _far < 0.1:
				_lamp(Vector3(at.x, FOOT + y + tall * 0.22, at.y + 0.5), Vector3.RIGHT * 0.55, Vector3.UP * 0.55, Color("ff3a24"))
		1:
			_prism(at, wide, wide * 0.82, 0.0, tall * 0.55, 6, turn)
			_prism(at, wide * 0.72, wide * 0.55, tall * 0.55, tall * 0.82, 6, turn)
			_prism(at, wide * 0.55, 0.12, tall * 0.82, tall * 1.18, 6, turn, false)
		2:
			_prism(at, wide * 0.92, wide * 0.78, 0.0, tall * 0.92, 5, turn, true, Vector2(0.9, 0.5) * (1.0 if _r.randf() < 0.5 else -1.0))
			_prism(at + Vector2(wide * 1.1, 1.5), wide * 0.55, wide * 0.42, 0.0, tall * 0.6, 5, turn + 0.6, true, Vector2(1.0, 0.0))
			_prism(at + Vector2(-wide * 0.95, 2.0), wide * 0.42, wide * 0.3, 0.0, tall * 0.42, 5, turn - 0.4, true, Vector2(-1.0, 0.3))
		3:
			_prism(at, wide * 1.12, wide * 1.08, 0.0, tall * 0.94, 4, turn)
			_prism(at + Vector2(wide * 0.2, 0.0), wide * 0.5, wide * 0.5, tall * 0.94, tall * 1.02, 4, turn, false)


## A piece of one: `sides` faces round, `low` and `high` its half width at both
## ends (metres over the foot). `cut`: how the top slants, metres up for each across.
func _prism(at: Vector2, r0: float, r1: float, low: float, high: float, sides: int, turn: float, lamps := true, cut := Vector2.ZERO) -> void:
	var corners := []
	for i in sides:
		var a := turn + TAU * (i + 0.5) / sides
		var d := Vector2(sin(a), cos(a))
		corners.append([Vector3(at.x + d.x * r0, FOOT + low, at.y + d.y * r0), Vector3(at.x + d.x * r1, FOOT + high + d.dot(cut) * r1, at.y + d.y * r1)])
	for i in sides:
		var a: Array = corners[i]
		var b: Array = corners[(i + 1) % sides]
		var n := Vector2((a[0] as Vector3).x + (b[0] as Vector3).x - 2.0 * at.x, (a[0] as Vector3).z + (b[0] as Vector3).z - 2.0 * at.y).normalized()
		var sun := pow(maxf(0.0, n.dot(SUN)), 1.6) * 0.85
		for p: Vector3 in [a[0], b[1], b[0], a[0], a[1], b[1]]:
			_st.set_color(_hazy(BODY.lerp(SUNNY, sun), p.y))
			_st.add_vertex(p)
		if lamps and n.y > 0.2:
			_windows(a, b, n)
	for i in range(1, sides - 1):
		for p: Vector3 in [corners[0][1], corners[i + 1][1], corners[i][1]]:
			_st.set_color(_hazy(BODY.lerp(SUNNY, 0.35), p.y))
			_st.add_vertex(p)


func _hazy(c: Color, y: float) -> Color:
	var low := 1.0 - smoothstep(0.0, DEEP, y - FOOT)
	return c.lerp(HAZE, clampf(_far + (1.0 - _far) * low * 0.9, 0.0, 1.0))


## Rows of them, whole floors lit and whole floors dark. `a`, `b`: the left and
## the right edge of the face, its foot and its top.
func _windows(a: Array, b: Array, n: Vector2) -> void:
	var foot := (a[0] as Vector3).y
	var over := (b[0] as Vector3) - (a[0] as Vector3)
	var cols := int(over.length() / 1.7)
	var rows := int((minf((a[1] as Vector3).y, (b[1] as Vector3).y) - foot) / STOREY)
	for k in rows:
		var much := 0.0 if _r.randf() < 0.35 else _r.randf_range(0.1, 0.8)
		var col: Color = LAMPS[_r.randi() % LAMPS.size()]
		var up := (k + 0.6) * STOREY
		var left := (a[0] as Vector3).lerp(a[1], up / ((a[1] as Vector3).y - foot))
		var right := (b[0] as Vector3).lerp(b[1], up / ((b[1] as Vector3).y - foot))
		for i in cols:
			if _r.randf() < much:
				_lamp(left.lerp(right, (i + 0.5) / cols) + Vector3(n.x, 0.0, n.y) * 0.12, over.normalized() * 0.42, Vector3.UP * 0.4, col.darkened(_r.randf() * 0.5))


func _lamp(p: Vector3, x: Vector3, y: Vector3, col: Color) -> void:
	var low := 1.0 - smoothstep(0.0, DEEP, p.y - FOOT)
	_lit.set_color(col.lerp(HAZE, clampf(_far * 0.85 + low * 0.45, 0.0, 0.92)))
	for q: Vector3 in [p - x - y, p + x + y, p + x - y, p - x - y, p - x + y, p + x + y]:
		_lit.add_vertex(q)
