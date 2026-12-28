class_name SoiKey
extends Node3D
## The 496th's shutdown key: a round plate with a handle behind it, as big as a
## fist. Its plate goes flat on a droid's back, between the shoulders, and the
## droid shuts down on its feet. (Casper, Dec 28: "can we make it so that they
## are given a device by the 496th that can turn droids off if you press it
## against their chest at the back?")
##
##   var k := SoiKey.new()                 ready: an amber ring of light
##   k.works()                             pressed: white, then green, then ready again
##   ShipHands.keep(k, "l", SoiKey.fist("l"))      by its handle
##   ShipHands.keep(k, "r", SoiKey.palm("r"))      on his open hand, the handle up
##   k.on_belt(rig)                        on his belt, wherever he goes (SoiKey.holder(rig): what it sits in)
##   k.in_hand(rig)                        in his left fist, whatever his arm does
##
## Its own frame: the middle of the handle is where it starts, x runs along the
## handle, z goes to the plate and on into the droid.

const DEEP := 0.092              ## metres from the middle of the handle to the face of the plate
const WIDE := 0.114              ## across the plate
const READY := Color("ffa126")
const WORKS := Color("1cff52")

var _ring: StandardMaterial3D
var _lamp: StandardMaterial3D
var _rides := {}                 # what it goes with: "belt" or "l", "r" -> the node on that bone


func _init() -> void:
	name = "ShutdownKey"
	var shell := VetKit.worn(Color("4a545c"), 0.12, 0.5, 0.5, 0.45, 0.0)
	var dark := Models.mat(Color("17191c"), 0.35, 0.6)
	var grip := Models.mat(Color("1d1f22"), 0.0, 0.92)
	var steel := Models.mat(Color("9aa2a8"), 0.9, 0.32)
	var copper := Models.mat(Color("c98246"), 0.95, 0.3)
	_ring = _light(1.7)
	_lamp = _light(2.4)
	var r := WIDE * 0.5
	var up := Node3D.new()           # (turned on a lathe: y is the way to the plate)
	up.rotation_degrees.x = 90.0
	add_child(up)
	VetKit.lathe(up, [[0.0, 0.058], [r - 0.012, 0.058], [r - 0.003, 0.0625], [r, 0.067], [r, 0.0695]], shell, Vector3.ZERO, 40)
	VetKit.lathe(up, [[r - 0.002, 0.0695], [r - 0.002, 0.0745]], _ring, Vector3.ZERO, 40)
	# (and all round the back of the plate: that's the side he sees while he presses it)
	VetKit.lathe(up, [[r - 0.0135, 0.058], [r - 0.0125, 0.0568], [r - 0.0035, 0.0612], [r - 0.0025, 0.0630]], _ring, Vector3.ZERO, 40)
	VetKit.lathe(up, [[r, 0.0745], [r, 0.080], [r - 0.004, 0.084], [r - 0.010, 0.085]], shell, Vector3.ZERO, 40)
	# What touches: a rubber lip, and copper in the middle.
	VetKit.lathe(up, [[r - 0.010, 0.085], [r - 0.011, 0.090], [r - 0.016, 0.0915], [r - 0.020, 0.088], [0.0, 0.0875]], grip, Vector3.ZERO, 40)
	VetKit.lathe(up, [[0.024, 0.0875], [0.024, 0.0895], [0.020, 0.0895], [0.020, 0.0875]], copper, Vector3.ZERO, 28)
	for i in 3:
		var a := TAU * i / 3.0
		VetKit.lathe(up, [[0.0045, 0.0875], [0.0045, 0.0905], [0.003, DEEP], [0.0, DEEP]], copper, Vector3(sin(a) * 0.010, 0, cos(a) * 0.010), 12)
	# The handle, on two feet.
	VetKit.rod(self, Vector3(-0.046, 0, 0), Vector3(0.046, 0, 0), 0.0135, grip)
	for x in [-0.030, -0.018, -0.006, 0.006, 0.018, 0.030]:
		VetKit.rod(self, Vector3(x - 0.0025, 0, 0), Vector3(x + 0.0025, 0, 0), 0.0147, grip)
	for s in [-1.0, 1.0]:
		VetKit.rod(self, Vector3(s * 0.044, 0, 0), Vector3(s * 0.050, 0, 0), 0.0165, steel)
		VetKit.box(self, Vector3(0.008, 0.021, 0.064), Vector3(s * 0.0475, 0, 0.029), steel)
		VetKit.box(self, Vector3(0.016, 0.030, 0.006), Vector3(s * 0.044, 0, 0.0565), dark)
	# On the back of the plate, where he sees it: a lamp, and the maker's plate.
	VetKit.box(self, Vector3(0.026, 0.014, 0.006), Vector3(0.0, 0.034, 0.0565), dark)
	VetKit.box(self, Vector3(0.018, 0.006, 0.003), Vector3(0.0, 0.034, 0.0530), _lamp)
	VetKit.box(self, Vector3(0.034, 0.012, 0.002), Vector3(0.0, -0.034, 0.0575), Models.mat(Color("c9a227"), 0.2, 0.6))
	_colour(READY)



func _light(power: float) -> StandardMaterial3D:
	var m := Models.glow(READY, 1.0)
	m.emission_energy_multiplier = power
	return m


func _colour(c: Color) -> void:
	for m in [_ring, _lamp]:
		m.albedo_color = c
		m.emission = c


## Pressed to a droid: its light jumps to white, stays green while the droid
## goes down, and is amber again after that.
func works() -> void:
	if not is_inside_tree():
		return
	var tw := create_tween()
	tw.tween_method(_colour, READY, Color.WHITE, 0.06)
	tw.tween_method(_colour, Color.WHITE, WORKS, 0.16)
	tw.tween_interval(1.1)
	tw.tween_method(_colour, WORKS, READY, 0.5)
	# Its light falls on the droid's back and on his glove as well.
	var l := OmniLight3D.new()
	l.light_color = WORKS
	l.omni_range = 0.4
	l.omni_attenuation = 1.4
	l.light_energy = 0.0
	l.position = Vector3(0, 0, 0.03)
	add_child(l)
	tw = create_tween()
	tw.tween_property(l, "light_energy", 0.05, 0.2)
	tw.tween_interval(1.0)
	tw.tween_property(l, "light_energy", 0.0, 0.5)
	tw.tween_callback(l.queue_free)


## How it lies in a palm (ShipHands.palm: x to his little finger or away from
## it, y out of the palm, z along the fingers): his fist round the handle ...
## over: the other way round, for a hand that holds it with the plate below.
static func fist(_s := "l", over := false) -> Transform3D:
	return Transform3D(Basis(Vector3.BACK, PI if over else 0.0), Vector3(0.0, 0.030, 0.036))


## ... or lying on it, face down, the handle for somebody else to take.
static func palm(s := "r") -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, PI / 2.0), HoldHand.lies("under", Vector3(WIDE, DEEP, WIDE), s) + Vector3(0, DEEP * 0.5, 0))


# ================================================================ on a man

## Under his belt, at his left behind the hip, where neither his leg nor his arm
## comes past, clear of a backpack that swings as he runs and of a pistol at his
## hip: a round holder on a loop round the belt, and the key flat in it, the
## handle outwards. (It hung beside his leg at first, off him. Casper, Dec 28:
## "it clips through his leg".) Metres on a man of our build: degrees round from
## his left side to his back, how high, and from the middle of him to the holder.
const HANGS := Vector3(48.0, 0.985, 0.150)
const KAMA := 0.006              ## (and the cloth of a kama)
const TAKEN := 60.0              ## degrees his fist comes at it from above

## Where it is on his belt (world), if it is there or not.
func at_belt(rig: TrooperRig = null) -> Transform3D:
	var n := _on(rig, "belt") if rig != null else _rides.get("belt") as Node3D
	return (n.global_transform.orthonormalized()) if n != null else global_transform


## ... and how it lies there for a hand: that turns round the handle, and comes
## down on it instead of straight at his hip.
func grip_at_belt(rig: TrooperRig = null) -> Transform3D:
	return at_belt(rig) * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(TAKEN)), Vector3.ZERO)


func on_belt(rig: TrooperRig, takes := 0.0) -> void:
	if not rig.is_node_ready():      # (a gunship is manned before it is put anywhere)
		rig.ready.connect(on_belt.bind(rig, takes), CONNECT_ONE_SHOT)
		return
	_on(rig, "belt").visible = true
	_go(_on(rig, "belt"), Transform3D.IDENTITY, takes)


func in_hand(rig: TrooperRig, s := "l", takes := 0.12) -> void:
	_go(_on(rig, s), fist(s), takes)


## The hand it will be in: made before it is wanted (in its first frame such a
## node is where the clip has that hand, and the key flew there and back).
func gets_to_know(rig: TrooperRig, s := "l") -> void:
	_on(rig, s)


var _on_way: Tween

func _go(to: Node3D, lies: Transform3D, takes: float) -> void:
	if to == null:
		return
	if _on_way != null:
		_on_way.kill()
	var was := global_transform if is_inside_tree() else Transform3D.IDENTITY
	top_level = false
	if get_parent() == null:
		to.add_child(self)
		takes = 0.0
	elif get_parent() != to:
		reparent(to, false)
	if takes <= 0.0:
		transform = lies
		return
	var from := (to.global_transform.orthonormalized().affine_inverse() * was).orthonormalized()
	transform = from
	_on_way = create_tween()
	_on_way.tween_method(func(k: float): transform = from.interpolate_with(lies, smoothstep(0.0, 1.0, k)), 0.0, 1.0, takes)


## A node on that bone of his whose units are metres.
func _on(rig: TrooperRig, what: String) -> Node3D:
	if _rides.has(what) and is_instance_valid(_rides[what]) and rig.is_ancestor_of(_rides[what]):
		return _rides[what]
	if what == "belt":
		_rides[what] = holder(rig)
		return _rides[what]
	var n := Node3D.new()
	n.name = "KeyOn" + what.capitalize()
	_rides[what] = rig.hand_prop(n, what, 0.0)
	return _rides[what]


## The holder on his belt. It comes with the key, and from then on he has it on
## him whether the key is in it or not.
static func holder(rig: TrooperRig) -> Node3D:
	if rig.has_meta("key_holder") and is_instance_valid(rig.get_meta("key_holder")):
		return rig.get_meta("key_holder")
	var n := Node3D.new()
	n.name = "KeyOnBelt"
	n.visible = false
	var hip := BoneAttachment3D.new()
	hip.bone_name = "ValveBiped.Bip01_Pelvis"
	rig.skeleton().add_child(hip)
	hip.add_child(n)
	rig.set_meta("key_holder", n)
	var rest := rig._to_model * rig.skeleton().get_bone_global_rest(rig.skeleton().find_bone(hip.bone_name))
	var b := Bodygroups.decode(rig.outfit.trim_prefix("clone_unassigned:")) if rig.outfit.begins_with("clone_unassigned:") else {}
	var out := Vector3.RIGHT.rotated(Vector3.UP, deg_to_rad(HANGS.x))
	var far := HANGS.z + (KAMA if b.get("kama", false) else 0.0) + DEEP
	n.transform = rest.affine_inverse() * Transform3D(Basis(Vector3.UP.cross(-out), Vector3.UP, -out), Vector3(0, HANGS.y, rest.origin.z) + out * far)
	var web := Models.mat(Color("24272b"), 0.0, 0.95)
	var top := 1.165 - HANGS.y          # (up over the belt)
	VetKit.box(n, Vector3(0.040, top + 0.045, 0.026), Vector3(0, (top - 0.045) * 0.5, DEEP + 0.017), web)
	var up := Node3D.new()
	up.rotation_degrees.x = 90.0
	n.add_child(up)
	var r := WIDE * 0.5
	VetKit.lathe(up, [[0.0, DEEP + 0.001], [r - 0.006, DEEP + 0.001], [r - 0.003, DEEP + 0.003], [r - 0.003, DEEP + 0.008], [0.0, DEEP + 0.008]], Models.mat(Color("33383e"), 0.4, 0.55), Vector3.ZERO, 32)
	return n
