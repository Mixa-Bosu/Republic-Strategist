class_name ShipPapers
extends Node3D
## Two pieces of paper over the holotable, large and blue: what's left of
## Odom's docket, with the mark on it and half a freight stamp; and the tag that
## hung on your tube, which has the other half. The stamp's halves meet, and
## then it can be read.
##
##   var p := ShipPapers.new(); room.add_child(p)
##   p.show_stamp()  p.show_form()  p.put_away()     and p.tick(delta), every frame
##
## All of it is one picture (vet_aboard_papers.png): how bright the ink is.

signal met                        ## the two halves are one

const PIC := "res://assets/models/vet_aboard_papers.png"
const PX := 0.00172               # metres of a sheet's pixel
const STAMP := 0.00155            # ... and of the stamp's
const SHEET := Vector2(430, 573)
const MADE := 2.75                # seconds till the halves have met
const CODE := "shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D t : filter_linear_mipmap_anisotropic;
uniform vec4 part = vec4(0.0, 0.0, 1.0, 1.0);
uniform float up = 1.0;
uniform float k = 1.0;
uniform float glow = 0.0;
uniform float rises = 0.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float a = texture(t, part.xy + UV * part.zw).r;
	float v = mix(UV.y, 1.0 - UV.y, rises);
	float edge = smoothstep(up * 1.06, up * 1.06 - 0.02, v);
	float line = smoothstep(0.05, 0.0, abs(v - up * 1.06 + 0.02)) * step(up, 0.999);
	float scan = 0.80 + 0.20 * sin(wp.y * 430.0 - TIME * 3.0);
	float flick = 0.95 + 0.05 * sin(TIME * 41.0) * sin(TIME * 7.3);
	float roll = smoothstep(0.03, 0.0, abs(fract(wp.y * 0.55 - TIME * 0.12) - 0.5)) * 0.35;
	vec3 ink = mix(vec3(0.24, 0.62, 1.0), vec3(0.62, 0.88, 1.0), smoothstep(0.55, 1.0, a) * 0.6 + glow * 0.4);
	ALBEDO = ink * (a * (1.0 + roll + glow * 1.4) * edge + line * 0.5 * step(0.01, a + 0.05)) * scan * flick * k;
}"

var t := -1.0                     # seconds into what it shows
var what := ""
var gone := 0.0                   # how far it's put away, 0 to 1
var _docket: MeshInstance3D
var _tag: MeshInstance3D
var _left: MeshInstance3D
var _right: MeshInstance3D
var _ring: MeshInstance3D
var _met := false


func _init() -> void:
	name = "Papers"
	_docket = _sheet(Rect2(0, 0, 430, 573), PX)
	_tag = _sheet(Rect2(440, 0, 430, 573), PX)
	_left = _sheet(Rect2(16, 600, 400, 200), STAMP)
	_right = _sheet(Rect2(440, 600, 400, 200), STAMP)
	remove_child(_right)
	_tag.add_child(_right)
	_right.position = Vector3(-SHEET.x * PX / 2.0, -(430.0 - 286.5) * PX, 0.004)
	_ring = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.0, 0.6)
	_ring.mesh = q
	_ring.material_override = CineKit.shader_mat("shader_type spatial; render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled; uniform float u = 1.0; void fragment() { vec2 p = abs(UV * 2.0 - 1.0); float d = max(p.x, p.y); float r = mix(0.55, 0.98, u); ALBEDO = vec3(0.45, 0.8, 1.0) * smoothstep(0.05 + 0.05 * u, 0.0, abs(d - r)) * (1.0 - u) * 0.9; }", {"u": 1.0})
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)
	_ring.visible = false
	for m in [_docket, _tag, _left]:
		m.visible = false


func _sheet(r: Rect2, size: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = r.size * size
	m.mesh = q
	m.material_override = CineKit.shader_mat(CODE, {"t": load(PIC), "part": Vector4(r.position.x, r.position.y, r.size.x, r.size.y) / 1024.0})
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m


func show_stamp() -> void:
	what = "stamp"
	t = 0.0
	gone = 0.0
	_met = false
	_place()


func show_form() -> void:
	if what == "":
		show_stamp()
		t = 9.0
		_place()
	what = "form"
	t = 0.0
	_met = false


func put_away() -> void:
	if what != "":
		what = "off"


## Is anything of it still to be seen?
func seen() -> bool:
	return what != "" and gone < 1.0


func tick(delta: float) -> void:
	if what == "":
		return
	t += delta
	if what == "off":
		gone = minf(1.0, gone + delta / 0.7)
		if gone >= 1.0:
			what = ""
	_place()
	if what == "form" and not _met and t >= MADE:
		_met = true
		met.emit()


static func _part(t_: float, from: float, to: float) -> float:
	return TrooperRig.ease(t_, from, to)


func _put_up(m: MeshInstance3D, key: String, v: float) -> void:
	(m.material_override as ShaderMaterial).set_shader_parameter(key, v)


## Everything where it belongs at `t`.
func _place() -> void:
	# The docket comes down line by line; its bit of stamp is lifted out and grows beside it.
	var a := 1.0 if what != "stamp" else _part(t, 1.5, 2.7)
	var f := 0.0 if what == "stamp" else (_part(t, 0.0, 1.3) if what == "form" else 1.0)
	var fade := 1.0 - gone * gone
	_docket.visible = what != ""
	_docket.position = Vector3(lerpf(lerpf(0.0, -0.34, a), -0.94, f), lerpf(0.0, 0.03, f), -0.16 * f)
	_docket.scale = Vector3.ONE * lerpf(1.0, 0.82, f)
	_docket.rotation.y = 0.30 * f
	_put_up(_docket, "up", (_part(t, 0.05, 1.15) if what == "stamp" else 1.0) * (1.0 - gone))
	_put_up(_docket, "k", lerpf(1.05, 0.42, f) * fade)
	# (where the small one is on the sheet)
	var small := _docket.transform * Vector3((115.0 - 215.0) * PX, (286.5 - 503.5) * PX, 0.004)
	var out := Vector3(0.52, -0.05, 0.03)
	var tag_x := 0.27
	var meet := Vector3(tag_x - SHEET.x * PX / 2.0, -(430.0 - 286.5) * PX, 0.004)
	var near := _part(t, 0.1, 1.5) if what == "form" else 1.0
	var last := smoothstep(0.0, 1.0, clampf((t - 2.05) / (MADE - 2.05), 0.0, 1.0)) if what == "form" else 1.0
	_left.visible = what != "" and (what != "stamp" or t > 1.35)
	if what == "stamp":
		_left.position = small.lerp(out, a)
		_left.scale = Vector3.ONE * lerpf(190.0 * PX / (400.0 * STAMP), 1.3, a)
		_put_up(_left, "k", smoothstep(1.35, 1.7, t) * 1.15)
		_put_up(_left, "glow", 0.45 * exp(-maxf(0.0, t - 2.7) * 1.3) * smoothstep(1.35, 1.8, t))
	else:
		var waits := meet + Vector3(-0.17, 0.0, 0.0)
		_left.position = out.lerp(waits, near).lerp(meet, last * last)
		_left.scale = Vector3.ONE * lerpf(1.3, 1.0, near)
		_put_up(_left, "k", 1.15 * fade)
	# The tag comes up out of the table, with its own half.
	_tag.visible = what in ["form", "off"] and _tag_was()
	if _tag.visible:
		var u := _part(t, 0.55, 1.9) if what == "form" else 1.0
		_tag.position = Vector3(lerpf(0.0, tag_x, u), lerpf(-0.75, 0.0, u), 0.0)
		_tag.scale = Vector3.ONE * lerpf(0.25, 1.0, u)
		_put_up(_tag, "rises", 1.0)
		_put_up(_tag, "up", (_part(t, 0.6, 1.9) if what == "form" else 1.0) * (1.0 - gone))
		_put_up(_tag, "k", 1.05 * fade)
		_put_up(_right, "k", 1.15 * fade * (smoothstep(1.2, 1.9, t) if what == "form" else 1.0))
	var since := t - MADE if what == "form" else 9.0
	if what != "stamp":
		var g := 0.0 if since < 0.0 else exp(-since * 1.1)
		_put_up(_left, "glow", g)
		_put_up(_right, "glow", g)
	_ring.visible = since > 0.0 and since < 1.0
	if _ring.visible:
		_ring.position = meet + Vector3(0, 0, 0.01)
		(_ring.material_override as ShaderMaterial).set_shader_parameter("u", since)


func _tag_was() -> bool:
	return what == "form" or _met
