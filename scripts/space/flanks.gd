class_name Flanks
extends RefCounted
## Where a hit lands counts (Casper picked "Make flanking matter", Dec 23).
## A frigate or a capital ship is toughest from the front: guns that hit her
## side do SIDE times the damage, at her stern STERN times. She keeps her bow on
## whoever she is shooting at, and turns slowly, so one ship can hold her
## attention while another goes round. Fighters are everywhere at once: their
## hits never count as flanking.
##
## space_combat.gd keeps u.face (which way she points, an angle on the map) and
## calls in here; space_view.gd turns the models the same way and draws the arcs.

const SIDE := 1.25
const STERN := 1.5
const BOW_ARC := 1.05          # radians either side of the bow that count as the front (60 degrees)
const STERN_ARC := 2.1         # ... and beyond this it's the stern (120)
## How fast each class turns, in radians for each second of the battle. (Half a
## minute of the war is under a second on your screen.)
const TURN := {"capital": 0.005, "medium": 0.0085, "small": 0.022}
## In a fight she holds her bow a little off, so her batteries bear.
const OFF := {"capital": 0.5, "medium": 0.35, "small": 0.12}
const FRESH := 90.0            # "flanked" shows for this long after the last hit (battle time)

enum {BOW, SIDES, ASTERN}


## Does this kind of ship point somewhere at all?
static func turns(u: Dictionary) -> bool:
	return TURN.has(u.get("cls", "")) and float(u.get("speed", 0.0)) > 0.0


## Can she be flanked: a big ship, still in the fight.
static func weak(u: Dictionary) -> bool:
	return u.get("cls", "") in ["medium", "capital"] and u.has("face") and not u.get("crippled", false)


## Which part of her somebody at `from` is looking at.
static func part(u: Dictionary, from: Vector2) -> int:
	var a := absf(angle_difference(float(u.face), (from - u.pos).angle()))
	return BOW if a <= BOW_ARC else (SIDES if a < STERN_ARC else ASTERN)


static func worth(p: int) -> float:
	return [1.0, SIDE, STERN][p]


## "Side hits +25%"
static func words(p: int) -> String:
	return "" if p == BOW else "%s hits +%d%%" % ["Side" if p == SIDES else "Stern", roundi((worth(p) - 1.0) * 100.0)]


## She was hit in the side or stern a moment ago: which part (BOW = no).
static func hit_part(b: Dictionary, u: Dictionary) -> int:
	var f: Dictionary = u.get("flanked", {})
	return int(f.part) if not f.is_empty() and float(b.get("last", 0.0)) - float(f.at) < FRESH else BOW


## A shot from src lands on u: what it is worth, and she remembers who did it.
static func shot(b: Dictionary, src: Dictionary, u: Dictionary) -> float:
	if b.get("no_flank", false) or src.get("cls", "") == "fighter" or not weak(u):
		return 1.0      # (no_flank: balance sims compare with and without)
	var p := part(u, src.pos)
	if p != BOW:
		var f: Dictionary = u.get("flanked", {})
		# The worst of what is hitting her right now.
		if f.is_empty() or float(b.last) - float(f.at) >= FRESH or p >= int(f.part):
			u.flanked = {"part": p, "at": b.last, "by": src.id}
	return worth(p)


## Turns her for one step: the way she is going, or to face who she is
## shooting at. was = where she stood before the step.
static func turn(u: Dictionary, was: Vector2, target: Dictionary, dt: float) -> void:
	if not turns(u):
		return
	if not u.has("face"):
		u.face = first_face(u.pos)
	var want := float(u.face)
	var way: Vector2 = u.pos - was
	if way.length() > float(u.speed) * dt * 0.15:
		want = way.angle()
	elif not target.is_empty():
		want = (target.pos - u.pos).angle() + float(OFF[u.cls]) * (1.0 if int(u.id) % 2 == 0 else -1.0)
	var most: float = float(TURN[u.cls]) * dt
	u.face = wrapf(float(u.face) + clampf(angle_difference(float(u.face), want), -most, most), -PI, PI)


## Which way a ship points when she arrives: at the other side of the map.
static func first_face(pos: Vector2) -> float:
	return PI * 0.5 if pos.y < 1000.0 else -PI * 0.5


## The next bit of the way round behind t, for a ship whose guns reach that
## far: she circles at the edge of her range and closes in once she's astern.
static func way_round(pos: Vector2, t: Dictionary, reach: float) -> Vector2:
	var from: Vector2 = pos - t.pos
	var face := float(t.get("face", 0.0))
	var a := angle_difference(face, from.angle())
	var side := 1.0 if a >= 0.0 else -1.0
	var next := face + side * minf(PI, absf(a) + 0.6)
	return t.pos + Vector2.from_angle(next) * reach * (0.9 if absf(a) < STERN_ARC else 0.68)


## She is where she wants to be: well astern and in range.
static func behind(pos: Vector2, t: Dictionary, reach: float) -> bool:
	return pos.distance_to(t.pos) < reach * 0.85 and absf(angle_difference(float(t.get("face", 0.0)), (pos - t.pos).angle())) > PI - 0.45
