extends "res://scripts/cine/cine_camp.gd"
## The canyon camp on Anaxes before the first fight (story/chip/sabotage.txt),
## with the gunship already down on the sand: her nose the way the Mixoo-1's
## bow points, her port door to the camp, on the very patch the loading scene
## has her on (CineHangar.field), so its first shot is the place you've just
## stood in. The squad walk off to her door.

## Where the men wait by her door, in her own frame: how far along her from
## the middle of her door (to her nose; her ball turret is from 0.4 on), and how far out from her side.
const SIDE := 1.34
const AT_HER := {"off": [-1.25, 1.35, 180.0], "off2": [-2.45, 1.75, 165.0], "off3": [-0.35, 1.95, 200.0], "off4": [-1.7, 3.05, 185.0]}

var _bird: Node3D


func build(args: Array) -> void:
	super(args)
	_bird = CineLaat.gunship([])
	_bird.transform = Transform3D(Basis(Vector3.UP, -atan2(BOW.x, -BOW.y)), Vector3(PAD.x, pad_y() - CineHangar.DECK, PAD.y))
	add_child(_bird)
	LaatSkids.put(_bird)
	CineKit.throttle(_bird, 0.0)
	dusty(_bird, 6.0, 0.8)
	for m in AT_HER:
		var e: Array = AT_HER[m]
		var p := PAD + BOW * float(e[0]) - OUT * (SIDE + float(e[1]))
		mark(m, on(p.x, p.y), rad_to_deg(atan2(-OUT.x, -OUT.y)) + float(e[2]))
	# (Rook goes round her tail and up the canyon)
	mark("past", on(-13.6, 2.2), 260.0)
	mark("out", on(-34.0, -6.0), 260.0)
