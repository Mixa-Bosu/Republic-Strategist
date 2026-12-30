class_name RidgeMen
extends RefCounted
## The men on the ridge: Rook when he was a private and still had hair, his
## sergeant, and the six in the listening holes. All of them in plain white
## armour, brown to the knees, so it's their faces and what they do that tells
## them apart (and in the dark whatever each has on his helmet).

const TALL := 1.83
const NAMES := {"rook": "Rook", "sgt": "Sergeant", "mutter": "Mutter", "dibs": "Dibs", "bump": "Bump", "snag": "Snag", "lobe": "Lobe", "fives": "Fives-Two", "new": "New man", "new4": "Trooper", "new5": "Trooper",
	"epsilon": "Epsilon", "captain": "Captain", "medic": "Medic", "sentry": "Sentry", "second": "Second sentry"}
const COLS := {"rook": "9cc8ff", "sgt": "8fd6a4", "mutter": "d8c8a8", "dibs": "ffd27a", "bump": "e8a8a0", "snag": "f0986a", "lobe": "b8c0c8", "fives": "a8e0e0", "new": "a8e0e0", "new4": "e8a8a0", "new5": "b8c0c8",
	"epsilon": "c8d890", "captain": "e8c878", "medic": "f0a0a0", "sentry": "a8c8e8", "second": "c0b8e0"}
## Which hole he's in (and which lamp that is on the set).
const HOLE := {"mutter": 0, "dibs": 0, "bump": 1, "snag": 1, "lobe": 2, "fives": 2, "new": 0, "new4": 1, "new5": 2}
const LOOKS := {
	"rook": {"hair": "hair2_reference"},
	"sgt": {"hair": "hair", "face": "fhair_stache", "marks": "sgt", "shoulder": "pauldron"},
	"mutter": {"hair": "hair4_reference", "face": "fhair1_reference", "straps": true},
	"dibs": {"hair": "clone_hair_elvis", "cross": true, "clip": true},
	"bump": {"hair": "hair5_reference", "face": "fhair2_reference", "pads": true},
	"snag": {"hair": "clone_hair_irok"},
	"lobe": {"hair": "", "face": "fhair_beard", "back": "pack"},
	"fives": {"hair": "hair"},
	"epsilon": {"hair": "hair3_reference", "face": "fhair3_reference"},
	# at command
	"captain": {"hair": "hair2_reference", "face": "fhair1_reference", "marks": "cpt", "shoulder": "pauldron", "kama": true, "holster": true},
	"medic": {"hair": "hair5_reference", "back": "pack", "marks": "medic"},
	"sentry": {"hair": "hair4_reference", "visor": true, "comms": true},
	"second": {"hair": "clone_hair_irok"},
	"hand": {"hair": "hair"},
	# of the men whose names nobody knows, one in ten and one in twenty
	"packed": {"back": "pack"},
	"glasses": {"binos": "up"},
	# the one who flew the gunship
	"pilot": {"armour": "pilot"},
}


static func look(who: String, helmet := true, gun := "") -> String:
	var b := Bodygroups.DEFAULT.duplicate()
	b.merge(LOOKS.get(who, {}), true)
	b.helmet = helmet
	b.gun = gun
	return "clone_unassigned:" + Bodygroups.encode(b)


## One of them. opts: helmet (true) · gun ("" none, or one of Guns') · at, yaw ·
## set ("hub", "loco") · libs (more clips: TrooperRig.libs) · mud 0 to 1 (0.6: up to his knees).
static func make(up: Node3D, who: String, opts := {}) -> TrooperRig:
	var gun := String(opts.get("gun", ""))
	var r := TrooperRig.create(TALL, Color.WHITE, look(who, opts.get("helmet", true), gun), gun != "")
	r.anim_set = String(opts.get("set", "hub"))
	r.libs = opts.get("libs", [])
	up.add_child(r)
	r.position = opts.get("at", Vector3.ZERO)
	r.rotation_degrees.y = opts.get("yaw", 0.0)
	var m := float(opts.get("mud", 0.6))
	if m > 0.0:
		TrooperMud.wear(r, Vector4(0.35 + 0.5 * m, 0.55 * m, 0.35 * m, 0.0), 0.7)
	return r
