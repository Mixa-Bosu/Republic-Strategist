class_name RidgeFlare
extends RefCounted
## A flare over the ridge: it hangs in the fog, drifts and comes down slowly, and
## whoever stands between you and it is dark against it.
##
##   var f := RidgeFlare.new(place, Vector3(-47, 13, -5), Vector3(-29, 0, 0))    where, and what it lights
##   f.goes_up()     f.tick(dt)     f.burns_out()     f.light: how bright it is now, 0 to 1

const SECS := 30.0               ## it burns
const COL := Color(0.80, 0.90, 1.0)

var place: Node3D
var at := Vector3.ZERO
var lights := Vector3.ZERO
var secs := SECS
var strong := 1.0                ## how much of the fog behind them lights up
var light := 0.0
var now := Vector3.ZERO           ## where it is by now
var up := false                  ## it has been sent up
var _t := -1.0
var _node: Node3D
var _spot := {}
var _sun := []


func _init(p: Node3D, where: Vector3, what: Vector3) -> void:
	place = p
	at = where
	lights = what


func burns() -> bool:
	return _t >= 0.0


func goes_up() -> void:
	up = true
	_t = 0.0
	if _node == null:
		_node = Node3D.new()
		place.add_child(_node)
		for e: Array in [[1.1, 0.95], [6.5, 0.30]]:
			var m := MeshInstance3D.new()
			var q := QuadMesh.new()
			q.size = Vector2.ONE * float(e[0])
			m.mesh = q
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			m.material_override = RidgeTrenchDroid.glare(Color(0.92, 0.96, 1.0))
			m.set_meta("k", e[1])
			_node.add_child(m)
		var p := Sfx.loop_at("flare_burn", _node, -6.0, 14.0, 90.0)
		if p != null:
			p.name = "Burns"
	_node.show()
	_sun = [place.sun.light_energy, place.sun.light_color, place.sun.transform]
	_spot = {"at": at, "age": 0.0, "long": 9999.0, "power": 0.0, "col": COL}


func tick(dt: float) -> void:
	if _t < 0.0:
		return
	_t += dt
	var k := smoothstep(0.3, 1.3, _t) * (1.0 - smoothstep(secs - 4.0, secs, _t))
	light = k
	k *= 0.90 + 0.07 * sin(_t * 23.0) + 0.05 * sin(_t * 41.0 + 1.0)
	now = at + Vector3(sin(_t * 0.5), 2.0 * smoothstep(0.0, 1.0, _t) - 0.22 * _t, _t * 0.12 + 0.8 * sin(_t * 0.37))
	_node.position = now
	for m: MeshInstance3D in _node.find_children("*", "MeshInstance3D", false, false):
		(m.material_override as StandardMaterial3D).albedo_color.a = k * float(m.get_meta("k"))
	place.sun.light_energy = lerpf(_sun[0], 0.85, k)
	place.sun.light_color = (_sun[1] as Color).lerp(Color(0.74, 0.85, 1.0), k)
	# (the light comes from it, while it burns)
	if _t < 0.35:
		place.sun.look_at_from_position(now, lights)
	_spot.at = now + Vector3(0, -6.0, 0)
	_spot.power = 0.85 * k * strong
	if not place.mist._spots.has(_spot):
		place.mist._spots.append(_spot)
	if _t > secs:
		burns_out()


func burns_out() -> void:
	light = 0.0
	if _t < 0.0:
		return
	_t = -1.0
	place.mist._spots.erase(_spot)
	place.sun.light_energy = _sun[0]
	place.sun.light_color = _sun[1]
	place.sun.transform = _sun[2]
	for m: MeshInstance3D in _node.find_children("*", "MeshInstance3D", false, false):
		(m.material_override as StandardMaterial3D).albedo_color.a = 0.0
	_node.hide()             # (and its hiss with it)
