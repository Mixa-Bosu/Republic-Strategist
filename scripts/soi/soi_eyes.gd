class_name SoiEyes
extends Control
## What the droids make of you, over their heads: a ring that fills as one
## sees more of you, amber and then red. One who is out of the picture has it at
## the edge, with a tip that points to him.

const R := 13.0
const EDGE := 58.0

var cam: Camera3D
var rows := Callable()           ## -> [{"at": Vector3, "k": 0 to 1, "heard": bool}]
var _was := {}
var _t := 0.0


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	if cam == null or not rows.is_valid():
		return
	var i := 0
	for r: Dictionary in rows.call():
		i += 1
		var k := float(r.k)
		var on := move_toward(float(_was.get(i, 0.0)), 1.0 if k > 0.02 else 0.0, 0.08)
		_was[i] = on
		if on <= 0.0:
			continue
		var p := _place(r.at)
		if r.get("aim", false):
			# (the one you have your rifle on: four corners round it)
			if not p[1]:
				var h := clampf(float(r.get("tall", 1.7)) * full_scale(r.at) * 0.62, 20.0, 240.0)
				var w := h * 0.62
				for sx: float in [-1.0, 1.0]:
					for sy: float in [-1.0, 1.0]:
						var q: Vector2 = p[0] + Vector2(sx * w, sy * h)
						draw_polyline(PackedVector2Array([q - Vector2(sx * w * 0.42, 0), q, q - Vector2(0, sy * w * 0.42)]), Color(UITheme.GOLD, 0.95 * on), 2.2, true)
			continue
		var col := UITheme.GOLD.lerp(Color("ff4a30"), smoothstep(0.45, 0.95, k))
		var c: Vector2 = p[0]
		draw_circle(c, R + 4.0, Color(0.016, 0.055, 0.10, 0.62 * on))
		draw_arc(c, R, 0.0, TAU, 40, Color(0.7, 0.85, 1.0, 0.22 * on), 2.0, true)
		if k > 0.0:
			draw_arc(c, R, -PI / 2.0, -PI / 2.0 + TAU * k, 40, Color(col, on), 3.4, true)
		# An eye, or an ear's two waves.
		if r.get("heard", false):
			for q in [4.0, 8.0]:
				draw_arc(c + Vector2(-4, 0), q, -0.9, 0.9, 10, Color(col, on), 2.0, true)
		else:
			var e := PackedVector2Array()
			for q in 13:
				var a := PI * q / 12.0
				e.append(c + Vector2(-cos(a) * 7.0, -sin(a) * 4.4))
			for q in 13:
				var a := PI * q / 12.0
				e.append(c + Vector2(cos(a) * 7.0, sin(a) * 4.4))
			draw_polyline(e, Color(col, on), 1.6, true)
			draw_circle(c, 2.1 + 0.4 * sin(_t * 9.0) * float(k > 0.5), Color(col, on))
		if p[1]:
			var way: Vector2 = p[2]
			var n := Vector2(-way.y, way.x)
			draw_colored_polygon(PackedVector2Array([c + way * (R + 14.0), c + way * (R + 6.0) + n * 5.0, c + way * (R + 6.0) - n * 5.0]), Color(col, on))


## How many points of the picture a metre is, there.
func full_scale(at: Vector3) -> float:
	var d := maxf(0.5, -(cam.global_transform.affine_inverse() * at).z)
	return size.y * 0.5 / (d * tan(deg_to_rad(cam.fov) * 0.5))


## [where in the picture, is it at the edge, which way from the middle]
func _place(at: Vector3) -> Array:
	var full := size
	var mid := full * 0.5
	var behind := cam.is_position_behind(at)
	var p := cam.unproject_position(at)
	if not behind and Rect2(Vector2.ZERO, full).grow(-EDGE).has_point(p):
		return [p, false, Vector2.ZERO]
	var local := cam.global_transform.affine_inverse() * at
	var way := Vector2(local.x, -local.y)
	if behind:
		way = Vector2(local.x, maxf(absf(local.z) * 0.35, 0.1))
	way = way.normalized()
	var half := mid - Vector2.ONE * EDGE
	var k := minf(half.x / maxf(absf(way.x), 0.001), half.y / maxf(absf(way.y), 0.001))
	return [mid + way * k, true, way]
