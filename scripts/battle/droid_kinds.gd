class_name DroidKinds
extends RefCounted
## The droids above the line: commando droids, droidekas and tactical droids.
## Who they are in a fight, and which of a world's plain B1s they take the place
## of. A trooper is one of them by his `model`.
##
## Commando droid: quick, a good shot, and hard to hit on overwatch.
## Droideka: rolls or fires, never both. Its shield stops bolts until it is
##   shot down; it is off while it rolls. A blast, or a shot from the next
##   tile, goes through it. Left alone for a turn, it is whole again.
## Tactical droid: droids near it shoot better for as long as it stands.
## Commando with a vibrosword: aboard ships only (DeckDroids).
## Sharpshooter: a B1 with the long rifle. Watches a lane from far off and
##   seldom moves (DroidSharp).
## Rocket: a super battle droid with a launcher for a left hand. Marks a red
##   zone, and the rocket lands when your turn ends (DroidRocket).
## Radio: a plain B1 that one fight gives a long-range radio (DroidRadio), so it
##   is a unit's kind there and never a trooper's model.

const KINDS := {
	"commando": {"name": "Commando BX-%02d", "one": "commando droid", "rank": "corporal", "hp": 5, "aim": 5, "move": 6, "dmg": 2, "label": "BX",
		"tip": "Fast. Overwatch: harder to hit."},
	"sharp": {"name": "Sharpshooter B1-%02d", "one": "sharpshooter droid", "rank": "corporal", "hp": 4, "aim": 7, "move": 4, "dmg": 3, "label": "SNP", "range": 13, "weapon": "sniper",
		"tip": "Long range. Goes on overwatch. Weak up close."},
	"droideka": {"name": "Droideka %02d", "one": "droideka", "rank": "corporal", "hp": 5, "aim": 0, "move": 8, "dmg": 3, "label": "DDK", "shield": 4,
		"tip": "Shield blocks bolts. Weak to: detonators, point blank shots."},
	"blade": {"name": "Commando BX-%02d", "one": "commando droid with a vibrosword", "rank": "corporal", "hp": 5, "aim": 0, "move": 6, "dmg": 3, "label": "BX",
		"tip": "Vibrosword, melee only. Blocked by riot shields."},
	"radio": {"name": "B1-%03d", "one": "B1 with a long-range radio", "rank": "private", "hp": 4, "aim": 0, "move": 4, "dmg": 2, "label": "COM",
		"tip": "Calls reinforcements. Any hit cancels the call."},
	"rocket": {"name": "Rocket B2-%02d", "one": "rocket B2", "rank": "corporal", "hp": 6, "aim": 0, "move": 4, "dmg": 2, "label": "RKT",
		"tip": "2 rockets: red zone, end of your turn. Can't aim at 2 tiles or closer."},
	"tactical": {"name": "Tactical droid T-%02d", "one": "tactical droid", "rank": "lieutenant", "hp": 7, "aim": 8, "move": 4, "dmg": 2, "label": "T",
		"tip": "Better aim for nearby droids."},
}
const HP := 4                 # a plain B1's health
const SLIP := -25             # an overwatch shot at a commando droid
const ORDERS := 10            # aim, for every droid this near a tactical droid
const ORDERS_REACH := 6.0     # tiles

## What a droid squad brings, by how hard the world is held (see level_for):
## [chance of a commando, of a second one, of a droideka, of a sharpshooter, of a rocket B2].
const MIX := [
	[0.0, 0.0, 0.0, 0.0, 0.0],
	[0.45, 0.0, 0.15, 0.4, 0.0],
	[0.6, 0.2, 0.3, 0.5, 0.35],
	[0.7, 0.3, 0.4, 0.6, 0.6],
]
const LEADS := 1              # health a droid commander has on top of his rank's
const QUIET := 3              # your first fights are against plain B1s
const WARM := 10              # by now nobody underrates you


static func of(t: Dictionary) -> Dictionary:
	return KINDS.get(DroidRig.kind_for(t), {}) if t.get("droid", false) and not t.get("turret", false) else {}


## Extra health for the ones in command: OOMs, tactical droids, generals.
static func lead(t: Dictionary) -> int:
	return LEADS if t.get("droid", false) and not (t.get("turret", false) or t.get("hutt", false) or t.get("pirate", false)) \
		and int(Game.rank_info(String(t.get("rank", "private"))).hp) > 0 else 0


## His numbers, on top of a plain droid's (battle.gd _make_unit).
static func arm(u: Dictionary) -> void:
	var k := of(u.t)
	if k.is_empty():
		return
	u.kind = DroidRig.kind_for(u.t)
	u.hp += int(k.hp) - HP
	u.aim += int(k.aim)
	u.move = int(k.move)
	u.dmg = int(k.dmg)
	u.label = String(k.label)
	u.range = int(k.get("range", u.range))
	u.weapon = String(k.get("weapon", u.weapon))
	if k.has("shield"):
		u.bubble = int(k.shield)
		u.bubble_max = int(k.shield)
	if u.kind == "blade":
		u.range = 1
		u.unarmed = true         # (nothing to shoot with, and no overwatch)


# ---------------------------------------------------------------- the shield

## How much of a bolt's damage a droideka's shield takes off it. near: fired
## from the next tile, inside the bubble.
static func soak(u: Dictionary, dmg: int, near: bool) -> int:
	if u.has("bubble_max") and dmg > 0:
		u.bubble_hit = true      # (shot at while it is down counts too)
	if near or not shielded(u):
		return 0
	var n := mini(int(u.bubble), dmg)
	u.bubble = int(u.bubble) - n
	return n


static func shielded(u: Dictionary) -> bool:
	return int(u.get("bubble", 0)) > 0 and not u.get("rolling", false)


## Its shield is knocked out at once (a stun round, anything electric).
static func pop(u: Dictionary) -> void:
	if u.has("bubble_max"):
		u.bubble = 0
		u.bubble_hit = true


## Thick plating: super battle droids, droidekas and gun turrets.
static func armoured(u: Dictionary) -> bool:
	return u.get("turret", false) or u.has("bubble_max") or (u.t.get("droid", false) and DroidRig.kind_for(u.t) in ["b2", "rocket"])


## Its side's turn begins: a shield nobody has touched since last time is
## whole again.
static func recharge(u: Dictionary) -> void:
	if not u.has("bubble_max") or u.get("drained", false):
		return
	if not u.get("bubble_hit", false):
		u.bubble = int(u.bubble_max)
	u.bubble_hit = false


# ---------------------------------------------------------------- who turns up

## How hard a world is held on the ground, 0 to 3.
static func level_for(pid: String) -> int:
	var fights := maxi(int(Game.flags.get("fights", 0)), (Game.flags.get("missions", []) as Array).size())
	if fights < QUIET:
		return 0
	var hard := 1
	if Game.planets[pid].owner == Game.CIS:
		if pid in Galaxy.cis_core_ids() or pid in Galaxy.STRONGHOLDS:
			return 3
		hard = {"loose": 0, "heavy": 2}.get(Game.defence_tier(pid), 1)
	if fights >= WARM:
		hard += 1
	if Game.difficulty == "acolyte":
		hard -= 1
	return clampi(hard, 0, 2)


## The droids on a world get their specialists: once for every squad, when a
## fight there is coming up. (Nothing is added: they stand in for B1s.)
static func call_up(pid: String) -> void:
	if not Game.planets.has(pid):
		return
	var level := level_for(pid)
	if level <= 0:
		return
	var squads := []
	for a in Game.enemies_at(pid):
		if a.faction == Game.CIS:
			squads.append_array(a.squads)
	mix(squads, level)


static func mix(squads: Array, level: int) -> void:
	var here := {"commando": 0, "droideka": 0, "tactical": 0, "sharp": 0, "rocket": 0}
	for s in squads:
		for t in s.troopers:
			var k := DroidRig.kind_for(t)
			if here.has(k):
				here[k] += 1
	var odds: Array = MIX[clampi(level, 0, 3)]
	var most := mini(3, ceili(squads.size() / 2.0))
	for s in squads:
		if not s.get("mixed", false):
			s.mixed = true
			if randf() < float(odds[0]):
				_swap(s, "commando", 1)
				if randf() < float(odds[1]):
					_swap(s, "commando", 1)
			if int(here.droideka) < most and randf() < float(odds[2]) and _swap(s, "droideka", 2):
				here.droideka += 1
			if level >= 3 and int(here.tactical) == 0 and _swap(s, "tactical", 1):
				here.tactical += 1
		# (By themselves: the squads of an older save have had the rest.)
		if not s.get("scoped", false):
			s.scoped = true
			if int(here.sharp) < most and randf() < float(odds[3]) and _swap(s, "sharp", 1):
				here.sharp += 1
		# One of a B2 with a launcher at most, in all of them.
		if not s.get("heavies", false):
			s.heavies = true
			if int(here.rocket) == 0 and DroidRocket.force != 0 and (randf() < float(odds[4]) or DroidRocket.force == 1) and (_swap(s, "rocket", 1, "b2") or _swap(s, "rocket", 2)):
				here.rocket += 1


## One of them for `n` of the squad's B1s (or its B2s). False if it hasn't that many.
static func _swap(s: Dictionary, kind: String, n: int, out_of := "b1") -> bool:
	var line: Array = s.troopers.filter(func(t): return t.get("droid", false) and DroidRig.kind_for(t) == out_of \
		and String(t.get("rank", "private")) == "private" and not t.get("hutt", false) and not t.get("pirate", false))
	if line.size() < n:
		return false
	become(line[0], kind)
	for i in range(1, n):
		s.troopers.erase(line[i])
	return true


static func become(t: Dictionary, kind: String) -> Dictionary:
	t.model = kind
	t.name = String(KINDS[kind].name) % (10 + randi() % 90)
	t.rank = String(KINDS[kind].rank)
	return t


## What to know about one kind among them that you haven't been told about yet
## ("Droideka: its shield stops bolts. ..."), or "". One at a time.
static func tip_for(troopers: Array) -> String:
	var told: Array = Game.flags.get("droid_tips", [])
	for k in ["droideka", "rocket", "sharp", "commando", "tactical"]:
		if not k in told and troopers.any(func(t): return DroidRig.kind_for(t) == k):
			var one := String(KINDS[k].one)
			var tip := String(KINDS[k].tip)
			return "%s: %s" % [one.left(1).to_upper() + one.substr(1), tip.left(1).to_lower() + tip.substr(1)]
	return ""


## You have read that and gone in.
static func told(troopers: Array) -> void:
	var known: Array = Game.flags.get("droid_tips", [])
	for k in ["droideka", "rocket", "sharp", "commando", "tactical"]:
		if not k in known and troopers.any(func(t): return DroidRig.kind_for(t) == k):
			known.append(k)
			break
	Game.flags["droid_tips"] = known


## "2 commando droids and a droideka", or "".
static func sighted(troopers: Array, counted := true) -> String:
	var bits := []
	for k in ["tactical", "commando", "sharp", "droideka", "rocket"]:
		var n := troopers.filter(func(t): return not of(t).is_empty() and DroidRig.kind_for(t) == k and not t.get("boss", false)).size()
		if n > 0:
			bits.append(("%d " % n if counted else "") + String(KINDS[k].one) + ("" if n == 1 and counted else "s"))
	return ", ".join(bits)
