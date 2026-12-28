class_name VetPortFly
extends Node3D
## The few who can still pay for fuel: a speeder that comes down the closed
## road, over the square, up the street over your head and away between the towers,
## and another that comes in the same way. Hardly ever two at a time.
##
##   var f := VetPortFly.new(); place.add_child(f); f.tick(delta)

const SPEED := 15.0
## what, how long till it comes the first time, how often, and its way
## (Not over the gate: there stands the mast, and it flew through it. They turn
## off where the traffic crosses, over its low lanes: ztest/ways.tscn goes along
## all of it with a ball.)
const WAYS := [
	["speeder_e", 16.0, 47.0, [Vector3(1.0, 7.0, -186), Vector3(0.6, 7.0, -152), Vector3(0.0, 7.6, -128), Vector3(-0.9, 8.0, -112), Vector3(0.4, 9.6, -97), Vector3(0.5, 14.0, -84), Vector3(0.3, 19.6, -74), Vector3(2.0, 24.2, -65.8), Vector3(8.6, 26.0, -60.9), Vector3(21, 26.5, -60.2), Vector3(60, 26.6, -60.3), Vector3(138, 26.6, -60.6)]],
	["speeder_b", 39.0, 61.0, [Vector3(-138, 26.4, -61.6), Vector3(-60, 26.4, -61.9), Vector3(-21, 26.4, -62.0), Vector3(-8.6, 26.0, -62.6), Vector3(-1.9, 24.0, -67.0), Vector3(-0.6, 19.2, -75.5), Vector3(-0.9, 13.8, -86), Vector3(-0.8, 9.6, -98), Vector3(0.6, 8.0, -113), Vector3(0.4, 7.6, -128), Vector3(-0.6, 7.0, -152), Vector3(-1.0, 7.0, -186)]]]

class Flyer:
	var node: Node3D
	var way := Curve3D.new()
	var long := 0.0
	var every := 0.0
	var t := 0.0
	var s := 0.0                 # metres along it
	var roll := 0.0

var _all: Array[Flyer] = []


func _init() -> void:
	name = "Speeders"
	for e: Array in WAYS:
		var f := Flyer.new()
		f.every = e[2]
		f.t = f.every - float(e[1])
		f.s = INF
		var p: Array = e[3]
		f.way.bake_interval = 0.5
		for i in p.size():
			var along := ((p[mini(i + 1, p.size() - 1)] as Vector3) - (p[maxi(i - 1, 0)] as Vector3)).normalized()
			var before := (p[i] as Vector3).distance_to(p[maxi(i - 1, 0)]) / 3.0
			var after := (p[i] as Vector3).distance_to(p[mini(i + 1, p.size() - 1)]) / 3.0
			f.way.add_point(p[i], -along * before, along * after)
		f.long = f.way.get_baked_length()
		f.node = Node3D.new()
		add_child(f.node)
		var body := VetProps.put(f.node, e[0], Vector3(0, -0.45, 0)) as MeshInstance3D
		body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		VetPortKit.glows(f.node, [[Vector3(0.36, 0.05, 1.75), 1.5, Color("ffe2b0")], [Vector3(-0.36, 0.05, 1.75), 1.5, Color("ffe2b0")], [Vector3(0.4, 0.2, -1.8), 0.95, Color("ff6a3a")], [Vector3(-0.4, 0.2, -1.8), 0.95, Color("ff6a3a")]])
		f.node.visible = false
		Flyby.on(f.node, "speeder")
		_all.append(f)


func tick(delta: float) -> void:
	for f in _all:
		f.t += delta
		if f.t >= f.every:
			f.t -= f.every
			f.s = 0.0
		# (slower into a bend)
		f.s += SPEED * (1.0 - 0.55 * clampf(absf(f.roll) / 0.55, 0.0, 1.0)) * delta if f.t < f.every else 0.0
		var s := f.s
		var there := s < f.long
		if f.node.visible != there:
			f.node.visible = there
		if not there:
			continue
		var at := f.way.sample_baked(s, true)
		var ahead := (f.way.sample_baked(minf(s + 1.6, f.long), true) - f.way.sample_baked(maxf(s - 0.4, 0.0), true)).normalized()
		var on := (f.way.sample_baked(minf(s + 9.0, f.long), true) - f.way.sample_baked(minf(s + 7.4, f.long - 1.6), true)).normalized()
		# (it leans into the bend that is coming)
		var bend := Vector2(ahead.z, ahead.x).angle_to(Vector2(on.z, on.x))
		f.roll = lerpf(f.roll, clampf(-bend * 1.5, -0.55, 0.55), 1.0 - exp(-2.2 * delta))
		var up := Vector3(0, 1, 0).rotated(ahead, f.roll)
		f.node.transform = Transform3D(Basis.looking_at(-ahead, up), at + Vector3(0, 0.07 * sin(f.t * 2.3), 0))
		# (far off in the haze it is only a light at first)
		f.node.scale = Vector3.ONE * clampf(minf(s, f.long - s) / 30.0, 0.02, 1.0)
