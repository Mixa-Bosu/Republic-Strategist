class_name ShipToll
extends RefCounted
## Captain Toll of the Patient Bantha on the Mixoo-1's holotable
## (story/side/emberwake_carida.txt): one of the townspeople (VetFolk), small
## and blue, in the same light as Odom.

const WHO := "old"
const LOOK := 1


## Himself, not in the tree yet.
static func make(tall: float) -> TrooperRig:
	var off := Node3D.new()
	var r := VetFolk.make(off, Vector3.ZERO, 0.0, VetFolk.find(WHO), LOOK)
	off.remove_child(r)
	off.free()
	var k := tall / r._height
	var sk := r._model.get_node("Skeleton3D") as Node3D
	sk.transform = Transform3D(Basis.from_scale(Vector3.ONE * k), Vector3.ZERO) * sk.transform
	r._height = tall
	return r


static func settle(r: TrooperRig) -> void:
	for m: MeshInstance3D in r.find_children("*", "MeshInstance3D", true, false):
		ShipOdom._blue(m)
