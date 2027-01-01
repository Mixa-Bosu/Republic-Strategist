class_name RoomSound
extends Node3D
## What you hear in the ship's rooms, under everything else: every room has a
## background of its own, and what stands in it makes its own small noise where
## it stands. The rooms fade into each other as you walk through a door.

## The room (CommandRoom._room_at) and its background: [sound, dB]. The files
## all stand at the same loudness, so the numbers compare the rooms.
const ROOMS := {
	"war": ["room_war", -12.0], "hall": ["room_hall", -12.0], "lockers": ["room_hall", -14.0], "bunks": ["room_hall", -14.0],
	"medbay": ["room_hall", -15.0], "mess": ["room_mess", -13.0], "cockpit": ["room_cockpit", -11.0],
	"hangar": ["room_hangar", -10.0], "reactor": ["room_reactor", -6.0], "range": ["room_hangar", -17.0], "brig": ["room_hall", -13.0],
	"memorial": ["room_hall", -19.0],
}
const FADE := 1.3              # seconds from one room to the next

var _beds := {}                # file -> {p: its player, k: how much of it, 0 to 1}


## Once a frame, with the room you are in ("" = none of them: a call's scene).
func hear(room: String, delta: float) -> void:
	var here: Array = ROOMS.get(room, [])
	var file := ""
	if not here.is_empty():
		file = String(Sfx.source(here[0])[0])
		if not _beds.has(file):
			var p := Sfx.loop(here[0], self, -80.0)
			if p == null:
				file = ""
			else:
				p.seek(randf() * p.stream.get_length())
				_beds[file] = {"p": p, "k": 0.0, "db": 0.0}
	for f in _beds:
		var b: Dictionary = _beds[f]
		b.k = move_toward(float(b.k), 1.0 if f == file else 0.0, delta / FADE)
		if f == file:
			b.db = move_toward(float(b.db), float(here[1]), delta * 6.0) if b.k > 0.1 else float(here[1])
		var p: AudioStreamPlayer = b.p
		p.volume_db = Sfx.VOLUME.get(f, 0.0) + float(b.db) + linear_to_db(maxf(0.0001, sin(float(b.k) * PI / 2.0)))
		p.stream_paused = b.k <= 0.0 or not is_visible_in_tree()


## A loop where something stands in the room (or on a node of its own). Two of
## the same are never in step.
static func spot(sound: String, on: Node3D, at := Vector3.ZERO, unit := 1.2, reach := 8.0, volume_db := 0.0) -> AudioStreamPlayer3D:
	var p := Sfx.loop_at(sound, on, volume_db, unit, reach)
	if p != null:
		p.position = at
		if p.is_inside_tree():
			p.seek(randf() * p.stream.get_length())
	return p
