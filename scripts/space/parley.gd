class_name Parley
extends RefCounted
## What you say to a droid admiral counts (Casper picked "Let your answer sway
## admirals", Dec 23). Every answer in Threats is one of these kinds, and so is
## cutting the channel. Its mark on the battle is b.answer = {kind, at, by}.
## Said nothing (Esc), or your captains fought it alone: no mark.
## Nobody tells the player what an answer does (Casper, Dec 23: "Don't say what
## it does haha dont spoil it"): no hints, numbers or report lines, only Hunker
## hoping it worked (Threats.AFTER).
##
## space_combat.gd asks in here what it changes; ThreatCall sets it.

const CHEER := 1.1             # your crews shoot this much harder
const STEADY := 0.9            # ... or take this much of the damage
const DOUBT := 2400.0          # its flagship does nothing for this long (battle time: a minute at Normal)
const RUSH := 1.6              # a flagship that comes for you comes this much faster
const RAGE := 1.15             # ... and shoots this much harder
const LOOSE := 0.4             # ... and its escorts soak up only this much of what they did

const KINDS := ["cheer", "steady", "bait", "doubt"]


static func kind(b: Dictionary) -> String:
	return String(b.get("answer", {}).get("kind", ""))


## Does it still count? (Only a droid in doubt gets over it.)
static func on(b: Dictionary, k: String) -> bool:
	return kind(b) == k and (k != "doubt" or float(b.last) - float(b.answer.at) < DOUBT)


## You have answered (or hung up).
static func give(b: Dictionary, k: String, flag: Dictionary) -> void:
	if not KINDS.has(k) or b.has("answer"):
		return
	b.answer = {"kind": k, "at": b.last, "by": String(b.get("admiral", ""))}
	if k == "bait" and not flag.is_empty():
		flag.speed = float(flag.speed) * RUSH


## Its flagship is busy checking what you said: no guns, no orders.
static func busy(b: Dictionary, u: Dictionary) -> bool:
	return b.has("answer") and u.has("admiral") and on(b, "doubt")


## Cinder had to look behind it.
static func looks_back(b: Dictionary) -> bool:
	return String(b.get("answer", {}).get("by", "")) == "cinder"


## It has left its place behind the others and comes for you.
static func drawn(b: Dictionary, u: Dictionary) -> bool:
	return b.has("answer") and u.has("admiral") and on(b, "bait")


## What a shot of u's is worth on top.
static func worth(b: Dictionary, u: Dictionary) -> float:
	if not b.has("answer"):
		return 1.0
	if u.side == Game.REPUBLIC:
		return CHEER if on(b, "cheer") else 1.0
	return STEADY if on(b, "steady") else RAGE if drawn(b, u) else 1.0
