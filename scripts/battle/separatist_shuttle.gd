class_name SeparatistShuttle
extends RefCounted
## The Separatists' small shuttle (Sheathipede class), our own model: what her
## hinged parts are called, how far each one turns, and her engines.
##
## Nose -z, starboard +x, metres, true size (14.4 m long); y = 0 is the ground
## she stands on. The file is saved parked: ramp down, claws down. The door is
## at the back, under the tail. The ramp, the claws and the engines don't know
## about each other, so she can warm up with the ramp still down.

const MODEL := "res://assets/models/separatist_shuttle.glb"
const LONG := 14.4
## The widest part, the edge of her wings; the claws stand inside it.
const WIDE := 7.76
## To the top of the fin, and to the tip of the mast.
const TALL := 11.05
const MAST := 11.65
## The cabin floor over the ground.
const FLOOR := 0.89
## Turned from "parked" (as saved) to "in flight", degrees.
const RAMP := -113.3
const LEG := 80.0
const FIRE := Color(1.0, 0.50, 0.16)


## Her, parked, engines cold. `model` for the other paint.
static func create(model := MODEL) -> Node3D:
	var ship := (load(model) as PackedScene).instantiate() as Node3D
	var glow := part(ship, "Glow") as MeshInstance3D
	glow.material_override = glow.mesh.surface_get_material(0).duplicate()
	for i in 2:
		var l := OmniLight3D.new()
		l.name = "EngineLight%d" % (i + 1)
		l.light_color = FIRE
		l.omni_range = 5.0
		l.omni_attenuation = 1.4
		l.position = spot(ship, "Engine%d" % (i + 1)).origin
		ship.add_child(l)
	engines(ship, 0.0)
	return ship


static func part(ship: Node3D, called: String) -> Node3D:
	return ship.find_child(called, true, false) as Node3D


## The ramp at the back, down onto the ground or shut (it is the door too),
## in `seconds`. At once with 0.
static func ramp(ship: Node3D, open: bool, seconds := 0.0) -> Tween:
	return _go(ship, "ramp", set_ramp, 1.0 if open else 0.0, seconds)


## The four claws: down to stand on, or folded along her belly for flight.
static func legs(ship: Node3D, down: bool, seconds := 0.0) -> Tween:
	return _go(ship, "legs", set_legs, 1.0 if down else 0.0, seconds)


## The engines at her tail, 0 cold to 1 full power, any time and at once.
static func engines(ship: Node3D, power: float) -> void:
	var p := clampf(power, 0.0, 1.0)
	((part(ship, "Glow") as MeshInstance3D).material_override as StandardMaterial3D).emission_energy_multiplier = p * p * 1.5
	for i in 2:
		var l := ship.get_node("EngineLight%d" % (i + 1)) as OmniLight3D
		l.light_energy = p * p * 2.2
		l.visible = p > 0.01


## The ramp by hand: 0 shut, 1 down.
static func set_ramp(ship: Node3D, open: float) -> void:
	ship.set_meta("ramp", open)
	part(ship, "Ramp").rotation.x = deg_to_rad(RAMP) * (1.0 - smoothstep(0.0, 1.0, open))


## The claws by hand: 0 folded, 1 down.
static func set_legs(ship: Node3D, down: float) -> void:
	ship.set_meta("legs", down)
	var up := 1.0 - smoothstep(0.0, 1.0, down)
	for l in [["LegFR", -1.0], ["LegFL", -1.0], ["LegBR", 1.0], ["LegBL", 1.0]]:
		part(ship, l[0]).rotation.x = deg_to_rad(LEG) * float(l[1]) * up


static func _go(ship: Node3D, what: String, by: Callable, to: float, seconds: float) -> Tween:
	var old: Variant = ship.get_meta(what + "_tween") if ship.has_meta(what + "_tween") else null
	if old is Tween:
		(old as Tween).kill()
	if seconds <= 0.0 or not ship.is_inside_tree():
		by.call(ship, to)
		return null
	var t := ship.create_tween()
	t.tween_method(func(k: float) -> void: by.call(ship, k), float(ship.get_meta(what, 1.0)), to, seconds)
	ship.set_meta(what + "_tween", t)
	return t


## A marker's place in the shuttle's own space: "RampFoot" (on the ground at the
## foot of the ramp), "RampTop" (the threshold), "Inside" (standing in the
## cabin); these three face the way in. "Engine1" (starboard), "Engine2", "Bow",
## "Cockpit".
static func spot(ship: Node3D, called: String) -> Transform3D:
	return part(ship, called).transform


## The walk in, in the shuttle's space: before the ramp, its foot, its top, in
## the cabin.
static func way_in(ship: Node3D) -> PackedVector3Array:
	var foot := spot(ship, "RampFoot").origin
	return PackedVector3Array([foot + Vector3(0, 0, 0.9), foot, spot(ship, "RampTop").origin, spot(ship, "Inside").origin])


## How high the ground is under a boot at `z` (shuttle space, near the middle
## line) with the ramp down: the pad, the ramp, the cabin floor.
static func floor_at(z: float) -> float:
	return clampf(remap(z, 5.92, 4.06, 0.0, FLOOR), 0.0, FLOOR)
