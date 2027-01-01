class_name CrewMood
extends RefCounted
## How the war is going, as the men aboard feel it: where they'd rather be, and
## what they'd rather talk about. After a win the mess hall fills up, after a
## loss they keep to themselves, and when one of them is hurt his mates drop in
## on him in the medbay.

## Rooms that draw every man more (or less) than they do on an ordinary day.
const PULL := {
	"win": {"mess": 6.0},
	"loss": {"bunk": 1.5, "mess": 1.0},
	"mourn": {"bunk": 1.5, "memorial": 3.0},
}
const VISIT := 2.5             # and the medbay, when somebody's lying there
const COMPANY := 3.0           # and the firing range, while you're there
const THINKS := 0.35           # the memorial hall, on any day, once there's a name in it


## What there is to talk about: "mourn", "win" or "loss", "hurt", "bastion".
static func tags(crew: CrewWalk) -> Array:
	if Game.mourning() != "":
		return ["mourn"]
	var out := []
	var f := Game.last_fight()
	if not f.is_empty():
		out.append("win" if f.won else "loss")
		if f.get("space", false):
			out.append("space_win" if f.won else "space_loss")
	if crew.patient() != "":
		out.append("hurt")
	if Prologue.step() == "setup":
		out.append("bastion")
	return out


static func pull(where: String, crew: CrewWalk) -> float:
	var out := VISIT if where == "med" and crew.patient() != "" else 0.0
	if where == "range" and Game.mourning() == "" and crew.room.walking and crew.room._deck == "hangar" and CrewLife.room_at(crew.room._walk.pos) == "range":
		out += COMPANY
	if where == "memorial":
		if Game.fallen.is_empty() or crew.closed(where):
			return 0.0
		out += THINKS
	for t in tags(crew):
		out += float((PULL.get(t, {}) as Dictionary).get(where, 0.0))
	return out


## His own rooms, and the ones the day draws him to.
static func rooms(his: Dictionary, crew: CrewWalk) -> Dictionary:
	var out := his
	for r in ["mess", "med", "bunk", "memorial"]:
		if r == "memorial" and his.size() < 2 and Game.mourning() == "":
			continue      # (he leaves his post for it then, and otherwise he doesn't)
		if not his.has(r) and pull(r, crew) > 0.0:
			if out == his:
				out = his.duplicate()
			out[r] = 0.0
	return out
