class_name VetPortCrowd
extends RefCounted
## Everybody in the port who isn't in the story: who stands behind the
## counters, who buys, who sits in the canteen, who goes home, and the droids.
## They are all past the gate, so they come one a frame while the picture fades
## in; building fifty people at once would be three seconds.
##
##   for c in VetPortCrowd.crowd(life, town): c.call()       # one a frame
##
## Those inside a shop are only there when you are near enough to look in
## (Man.far).

const SEE_IN := 27.0             # metres from which one sees who is behind a counter
const TALK := [["life/talking", 4.0, 8.0], ["life/listening", 5.0, 9.0], ["gest/idle_neutral", 6.0, 9.0], ["gest/weight_shift", 9.0, 9.0]]
const LOOKS := [["gest/idle_neutral", 6.0, 9.0], ["walk/chin", 6.0, 10.0], ["gest/weight_shift", 9.0, 9.0]]
## The same for somebody in a cape: an arm before his chest pulls it round him.
const CAPED := [["gest/idle_neutral", 6.0, 9.0], ["life/listening", 5.0, 8.0], ["gest/weight_shift", 9.0, 9.0]]
const SELLS := [["gest/idle_neutral", 6.0, 10.0], ["life/listening", 5.0, 8.0], ["life/talking", 4.0, 7.0], ["gest/weight_shift", 9.0, 9.0]]


## Behind the counter of a house: xf its front (as VetPortTown._house has it),
## at in that front's own space, on the floor of the shop.
static func keeper(life: VetPortLife, kind: String, xf: Transform3D, at: Vector3, yaw := 0.0) -> VetPortLife.Man:
	var m := life.stander(kind, xf * at, rad_to_deg(xf.basis.get_euler().y) + yaw, SELLS)
	m.rig.position.y = (xf * Vector3(0, 0.06, 0)).y
	m.far = SEE_IN
	return m


static func crowd(life: VetPortLife, _town: VetPortTown) -> Array:
	var P := VetPortTown.PAVE
	var left := func(z: float) -> Transform3D: return VetPortKit.put(Vector3(-VetPortTown.FRONT, P, z), 90.0)
	var right := func(z: float) -> Transform3D: return VetPortKit.put(Vector3(VetPortTown.FRONT, P, z), -90.0)
	var pair := func(a: VetPortLife.Man) -> void: VetPortLife.pair(a, life.men[-2])
	var o: Array = [
		# the boy, the old man on the bench
		func(): life.stander("per", Vector3(-5.28, 0, -62.62), 74.0, [["gest/idle_neutral", 6.0, 9.0], ["gest/weight_shift", 9.0, 9.0]]).stares = true,
		func(): life.sitter("old", Vector3(-5.36, 0, -57.15), 90.0, 0.42),
		# two before the crystal cutter's window, he behind his counter
		func(): life.stander("girl", Vector3(-4.95, 0, -72.2), -96.0, [["gest/idle_happy", 5.0, 8.0], ["life/listening", 4.0, 7.0], ["walk/chin", 6.0, 9.0]]),
		func(): pair.call(life.stander("youth", Vector3(-4.85, 0, -73.05), -62.0, TALK)),
		func(): keeper(life, "clerk", left.call(-73.4), Vector3(-1.2, 0, -2.45)),
		# the tea house: one who pours, two on the stools
		func(): keeper(life, "friend", left.call(-93.8), Vector3(-0.6, 0, -0.95)),
		func(): _lap(life.sitter("singer", Vector3(-5.12, 0, -92.32), -90.0, 0.66), 0.175),
		func(): pair.call(life.sitter("docker", Vector3(-5.12, 0, -93.44), -72.0, 0.66, [["sitting_talking", 8.0, 14.0], ["sitting_idle", 4.0, 7.0]])),
		# speeder repairs: the man himself, and one who wants his part
		func(): keeper(life, "miner4", left.call(-50.4), Vector3(1.0, 0, -0.95)),
		func(): pair.call(life.stander("miner3", Vector3(-5.0, 0, -51.3), -90.0, TALK)),
		# lamps and filters
		func(): keeper(life, "old", right.call(-50.6), Vector3(-1.2, 0, -2.45)),
		func(): life.stander("clerk", Vector3(4.72, 0, -50.7), 88.0, LOOKS),
		# the water office: somebody who writes it all down
		func(): keeper(life, "nurse", right.call(-61.0), Vector3(-1.9, 0, -2.2)),
		# droid repairs, and one who has brought his
		func(): keeper(life, "worker2", right.call(-71.4), Vector3(-0.3, 0, -0.95)),
		func(): pair.call(life.stander("youth", Vector3(5.05, 0, -71.2), 96.0, TALK)),
		# roots and greens: a mother with her child at the stand
		func(): keeper(life, "neighbour", right.call(-84.0), Vector3(-1.1, 0, -2.45)),
		func(): life.stander("woman", Vector3(4.68, 0, -83.95), 98.0, [["gest/idle_neutral", 6.0, 9.0], ["life/listening", 5.0, 8.0], ["life/talking", 4.0, 6.0]]),
		func(): pair.call(life.stander("per", Vector3(4.66, 0, -84.62), 72.0, [["gest/idle_neutral", 6.0, 9.0], ["gest/weight_shift", 9.0, 9.0], ["life/listening", 4.0, 6.0]])),
		# the tailor
		func(): keeper(life, "hooded", right.call(-100.6), Vector3(0.1, 0, -1.76)),
		# the trader on his box
		func(): life.sitter("hooded", Vector3(-5.4, 0, -86.1), 62.0, 0.40, [["sitting_idle", 12.0, 20.0], ["sitting_talking", 4.0, 6.0]]),
		# three off a shift, by the alley
		func(): life.stander("miner3", Vector3(-5.05, 0, -66.75), 170.0, TALK),
		func(): pair.call(life.stander("miner2", Vector3(-4.85, 0, -67.65), -14.0, TALK)),
		func(): VetPortLife.pair(life.stander("docker", Vector3(-5.6, 0, -67.35), 74.0, [["life/listening", 5.0, 9.0], ["life/folded", 8.0, 14.0], ["life/talking", 3.0, 5.0]]), life.men[-3]),
		# the square: lanterns, greens, the canteen
		func(): life.stander("worker4", Vector3(-9.2, 0, -117.3), 90.0, SELLS),
		func(): pair.call(life.stander("miner3", Vector3(-7.25, 0, -116.9), -88.0, TALK)),
		func(): life.stander("friend", Vector3(-7.2, 0, -117.8), -80.0, CAPED),
		func(): life.stander("sweeper", Vector3(10.53, 0, -119.88), 4.0, SELLS),
		func(): pair.call(life.stander("nurse", Vector3(10.2, 0, -117.88), 178.0, TALK)),
		func(): life.stander("old", Vector3(11.15, 0, -117.84), 192.0, CAPED),
		func(): life.sweeper("sweeper", Vector3(4.4, 0, -118.6), 150.0),
		func(): _lap(life.sitter("woman", Vector3(-3.565, 0, -114.463), 128.0, 0.42), 0.173),
		func(): _at_table(life.sitter("docker", Vector3(5.36, 0, -125.55), 90.0, 0.45, [["sitting_talking", 8.0, 14.0], ["sitting_idle", 6.0, 9.0]])),
		func(): pair.call(_at_table(life.sitter("miner4", Vector3(6.64, 0, -125.55), -90.0, 0.45))),
		func(): _at_table(life.sitter("singer", Vector3(12.04, 0, -125.55), -90.0, 0.45)),
		func(): keeper(life, "hawker", VetPortKit.put(Vector3(8.7, 0, -127.0)), Vector3(0.0, 0, -2.62)),
		func(): _at_table(_inside(life.sitter("youth", Vector3(6.06, 0, -127.95), 90.0, 0.45), 0.06)),
		func(): _at_table(_inside(life.sitter("girl", Vector3(7.3, 0, -127.95), -90.0, 0.45, [["sitting_talking", 8.0, 14.0], ["sitting_idle", 4.0, 7.0]]), 0.06)),
		# Prism Court
		func(): life.stander("old", Vector3(40.0, 0, -120.6), 20.0, TALK),
		func(): life.stander("friend", Vector3(31.7, 0, -107.35), 80.0, TALK),
		func(): pair.call(life.stander("woman", Vector3(32.55, 0, -107.3), -94.0, TALK)),
		func(): life.sitter("miner2", Vector3(42.7, 0, -107.35), 180.0, 0.42)]
	# Those who are on their way: two miners going home along both pavements,
	# a clerk and a nurse the other way, some round the square and the court,
	# and a few with something to carry.
	var round_ := [Vector3(-4.28, 0, -101.6), Vector3(-4.28, 0, -86.0), Vector3(-4.28, 0, -68.0), Vector3(-4.28, 0, -50.4), Vector3(0, 0, -48.4), Vector3(4.28, 0, -51.2), Vector3(4.24, 0, -70.0), Vector3(4.28, 0, -88.0), Vector3(4.28, 0, -101.4), Vector3(0, 0, -102.8)]
	var other := round_.duplicate()
	other.reverse()
	# (past the tea house's stools there's room for one between them and the lamp post: who comes the other way takes the road)
	var tea := other.find(round_[0])
	for e in [Vector3(-4.1, 0, -98.4), Vector3(-3.2, 0, -95.8), Vector3(-3.2, 0, -92.8), Vector3(-4.1, 0, -90.8)]:
		other.insert(tea, e)
	var far := [Vector3(-5.0, 0, -109.6), Vector3(4.6, 0, -115.4), Vector3(11.0, 0, -115.9), Vector3(17.2, 0, -112.8), Vector3(20.4, 0, -108.6), Vector3(34.0, 0, -108.5), Vector3(44.6, 0, -108.6), Vector3(50.0, 0, -111.6), Vector3(50.8, 0, -117.4), Vector3(48.6, 0, -119.7), Vector3(34.0, 0, -119.6), Vector3(18.8, 0, -119.4), Vector3(9.0, 0, -121.6), Vector3(3.8, 0, -123.8), Vector3(-6.0, 0, -119.8)]
	# (the far end of the court: along the houses across from 1140, over the road, and back)
	var end_ := [Vector3(57.0, 0, -108.4), Vector3(76.0, 0, -108.2), Vector3(95.0, 0, -108.3), Vector3(98.0, 0, -113.6), Vector3(95.0, 0, -119.5), Vector3(82.0, 0, -119.6), Vector3(73.0, 0, -117.6), Vector3(70.0, 0, -112.6), Vector3(58.0, 0, -111.6)]
	var one := [null]
	o.append_array([
		func(): one[0] = life.walker("miner", round_, "tired", 0.92, 0.10, null, 0.0, -0.18),
		func(): life.walker("miner2", round_, "heavy", 0.92, 0.0, one[0], 1.3, -0.42),
		func(): life.walker("clerk", other, "stiff", 1.28, 0.30, null, 0.0, -0.32),
		func(): life.walker("nurse", other, "stroll", 1.08, 0.80, null, 0.0, -0.32),
		func(): life.walker("girl", far, "jaunty", 1.24, 0.45),
		func(): life.walker("youth", far, "slouch", 1.05, 0.92),
		func(): life.carries(life.walker("docker", round_, "carry", 1.0, 0.62, null, 0.0, -0.2), "crate"),
		func(): life.carries(life.walker("miner4", other, "plain", 1.12, 0.52, null, 0.0, -0.3), "jug"),
		func(): life.carries(life.walker("friend", far, "easy", 1.15, 0.12), "bag"),
		func(): life.walker("worker2", end_, "stroll", 1.05, 0.15),
		func(): life.walker("woman", end_, "easy", 1.15, 0.62)])
	# and the droids
	o.append_array([
		func(): life.droids().add("gonk", [[Vector3(-2.92, 0, -82.8), 6.0], [Vector3(-2.92, 0, -85.8), 3.0], [Vector3(-2.92, 0, -88.4), 9.0]]),
		func(): life.droids().add("astromech", [[Vector3(-4.6, 0, -106.6), 5.0], [Vector3(-1.0, 0, -108.8), 2.5], [Vector3(4.0, 0, -113.2), 0.0], [Vector3(8.0, 0, -114.2), 6.0]]),
		func(): life.droids().add("mouse_droid", [[Vector3(4.95, 0, -79.8), 2.5], [Vector3(4.95, 0, -78.2), 0.0], [Vector3(4.78, 0, -75.4), 0.0], [Vector3(4.95, 0, -73.5), 4.0]]),
		func(): life.droids().wait("astromech_b", Vector3(5.1, 0, -72.2), 120.0),
		func(): life.droids().wait("pit_droid", Vector3(5.4, 0, -75.1), -80.0),
		func(): life.droids().add("astromech_b", [[Vector3(23.4, 0, -118.0), 7.0], [Vector3(29.0, 0, -112.4), 0.0], [Vector3(41.0, 0, -112.8), 3.0], [Vector3(43.9, 0, -117.0), 5.0]]),
		func(): life.droids().add("mouse_droid", [[Vector3(58.7, 0, -109.0), 3.0], [Vector3(66.0, 0, -108.9), 1.0], [Vector3(78.0, 0, -108.8), 5.0]])])
	return o


static func _inside(m: VetPortLife.Man, up: float) -> VetPortLife.Man:
	m.rig.position.y += up
	m.far = SEE_IN
	return m


## In a wide skirt, and no table before her.
static func _lap(m: VetPortLife.Man, high: float) -> VetPortLife.Man:
	VetPortAfter.on_lap(m.rig, high)
	return m


## On a stool at one of the round tables, which is before him.
static func _at_table(m: VetPortLife.Man) -> VetPortLife.Man:
	var r := m.rig
	var seat := r.position.y + 0.405 * r.size() - 0.45
	VetPortAfter.at_table(r, r.get_parent_node_3d().global_transform * (Vector3(r.position.x, seat + 0.74, r.position.z) + r.basis.orthonormalized().z * 0.62))
	return m
