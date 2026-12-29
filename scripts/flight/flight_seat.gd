class_name FlightSeat
extends RefCounted
## A man in the seat of a V-19 (StarFighter): one fist on the stick, the other
## on the throttle, his boots on the pedals, and his head free to look about
## (PilotSeat does the sitting).

const FLOOR := Vector3(0.0, -0.60, -0.10)        ## where his rig stands: SEAT_TOP under the cushion
const STICK := Vector3(0.0, 0.585, 0.035)        ## the middle of the grips, on the parts that move
const THROTTLE := Vector3(0.0, 0.142, 0.014)
const PEDALS := {"l": Vector3(-0.14, -0.41, -0.93), "r": Vector3(0.14, -0.41, -0.93)}

var ship: StarFighter
var rig: TrooperRig
var seat: PilotSeat


static func put(in_ship: StarFighter, look: String) -> FlightSeat:
	var f := FlightSeat.new()
	f.ship = in_ship
	f.rig = TrooperRig.create(1.83, Color.WHITE, look, false)
	in_ship.add_child(f.rig)
	f.rig.transform = Transform3D(Basis(Vector3.UP, PI), FLOOR)
	f.seat = PilotSeat.on_rig(f.rig, in_ship)
	var r := Node3D.new()
	r.transform = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(8.0)), STICK)
	in_ship.stick.add_child(r)
	# (the throttle's bar lies across: his palm on top of it, his thumb inwards)
	var l := Node3D.new()
	l.transform = Transform3D(Basis(Vector3.BACK, -PI / 2.0), THROTTLE)
	in_ship.throttle.add_child(l)
	f.seat.hold("r", r)
	f.seat.hold("l", l)
	f.seat.elbows = {"l": 0.35, "r": 0.3}
	for s in PEDALS:
		f.seat.press(s, Transform3D(Basis(Vector3.RIGHT, deg_to_rad(38.0)), PEDALS[s]))
	return f


## Where he looks: degrees round to his left, and down.
func looks(round_: float, down := 0.0, tilt := 0.0) -> void:
	rig.head_turn = clampf(round_, -35.0, 35.0)
	rig.chest_turn = (round_ - rig.head_turn) * 0.6
	rig.head_nod = down
	rig.head_tilt = tilt
