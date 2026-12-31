class_name VetAboardKit
extends RefCounted
## The table by the shuttle's ramp with what goes along to Christophsis
## (story/veteran/ready.txt), as Vale has it on his list: two space respirators,
## one cutting kit, one flare.

const TOP := 0.748


static func table(place: LivePlace, at: Transform3D) -> Node3D:
	var n := Node3D.new()
	n.name = "Kit"
	place.add_child(n)
	n.transform = at
	VetProps.put(n, "table_long", Vector3.ZERO)
	var size := VetProps.box_of("table_long")
	place.boxes.append(HubWalk.box_from(at, size))
	# the two respirators, stood up side by side
	for i in 2:
		var p := VetMen.pack(n)
		if p != null:
			p.position = Vector3(-0.66 + i * 0.44, TOP, -0.08 + i * 0.05)
			p.rotation_degrees.y = [8.0, -11.0][i]
	# the cutting kit: a flat case, open, the cutter in it
	var kit := Node3D.new()
	n.add_child(kit)
	kit.position = Vector3(0.36, TOP, -0.02)
	kit.rotation_degrees.y = -6.0
	var skin := VetKit.worn(Color("4a4f45"), 0.4, 0.7, 0.7, 0.2, 0.0)
	var foam := VetKit.worn(Color("1c1e21"), 0.3, 0.3, 1.0, 0.0, 0.0)
	var brass := VetKit.worn(Color("a07a36"), 0.4, 0.5, 0.4, 0.7, 0.0)
	VetKit.box(kit, Vector3(0.46, 0.012, 0.30), Vector3(0, 0.006, 0), skin)
	for s in [-1.0, 1.0]:
		VetKit.box(kit, Vector3(0.46, 0.075, 0.010), Vector3(0, 0.037, s * 0.145), skin)
		VetKit.box(kit, Vector3(0.010, 0.075, 0.30), Vector3(s * 0.225, 0.037, 0), skin)
		VetKit.box(kit, Vector3(0.045, 0.024, 0.008), Vector3(s * 0.13, 0.060, 0.152), brass)
	VetKit.box(kit, Vector3(0.44, 0.030, 0.28), Vector3(0, 0.027, 0), foam)
	var lid := Node3D.new()
	kit.add_child(lid)
	lid.position = Vector3(0, 0.077, -0.150)
	lid.rotation_degrees.x = -106.0
	VetKit.box(lid, Vector3(0.46, 0.012, 0.30), Vector3(0, 0.012, 0.150), skin)
	VetKit.box(lid, Vector3(0.43, 0.006, 0.27), Vector3(0, 0.004, 0.150), foam)
	for s in [-1.0, 1.0]:           # its hinges
		VetKit.rod(kit, Vector3(s * 0.15 - 0.03, 0.074, -0.158), Vector3(s * 0.15 + 0.03, 0.074, -0.158), 0.009, brass)
	var cutter := VetDashMan.cutter(kit)
	cutter.transform = Transform3D(Basis(Vector3.UP, PI / 2.0 + 0.1) * Basis(Vector3.RIGHT, -PI / 2.0), Vector3(-0.08, 0.075, 0.0))
	for i in 2:
		VetKit.rod(kit, Vector3(0.06 + i * 0.055, 0.052, -0.085), Vector3(0.05 + i * 0.055, 0.052, 0.085), 0.011, brass)
	# the flare by itself at the end
	var flare := VetAboardThings.flare()
	n.add_child(flare)
	flare.position = Vector3(0.80, TOP, 0.10)
	flare.rotation_degrees.y = 22.0
	return n
