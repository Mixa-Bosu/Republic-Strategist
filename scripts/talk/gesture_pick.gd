class_name GesturePick
extends RefCounted
## What a clone does with his hands while he says a line (v0.53, Casper's
## Gestures Pack): a nod for a yes, a shake for a no, open hands for a
## question, a sigh for bad news. Story busts and the crew you talk to in the
## hub both use it. About half the plain lines get nothing, so nobody flails.

const NO := ["no", "no.", "no,", "nope", "never", "not", "negative", "don't", "can't", "won't"]
const YES := ["yes", "aye", "understood", "copy", "roger", "will do", "good", "right", "sir.", "sir!", "of course", "that's the idea"]
const SAD := ["lost", "dead", "gone", "sorry", "miss", "fallen", "brothers", "never came back", "nobody's heard", "hated", "few of us"]
const ANGRY := ["droids", "clanker", "kriff", "traitor", "sabotage", "seps", "separatist", "over my dead body"]
const COCKY := ["genius", "obviously", "mostly me", "born ready", "my favourite", "best", "i may weep", "lovely"]
const PLAIN := ["gest/acknowledging", "gest/weight_shift", "gest/hands_forward", "gest/happy_hand", ""]

static var _last := ""


## The clip ("gest/...") for a line, or "" for none.
static func for_line(text: String) -> String:
	var t := text.strip_edges().to_lower()
	t = t.replace("[i]", "").replace("[/i]", "").trim_prefix("\"")
	if t == "" or t.begins_with("*"):
		return ""
	var pick := ""
	var first := t.get_slice(" ", 0)
	if t.begins_with("...") and t.length() < 40:
		pick = "gest/look_away"
	elif first in NO or t.begins_with("no ") or t.begins_with("not "):
		pick = "gest/thoughtful_shake" if t.contains("...") else ("gest/annoyed_shake" if t.contains("!") else "gest/shake")
	elif _has(t, SAD):
		pick = "gest/sigh" if randf() < 0.6 else "gest/look_away"
	elif _has(t, ANGRY) and t.contains("!"):
		pick = "gest/angry"
	elif _has(t, COCKY):
		pick = "gest/cocky"
	elif first in YES or t.begins_with("yes") or t.begins_with("good"):
		pick = "gest/hard_nod" if t.contains("!") else ("gest/long_nod" if t.length() > 90 else "gest/nod")
	elif t.ends_with("?") or t.contains("? "):
		pick = "gest/hands_forward" if randf() < 0.6 else "gest/happy_hand"
	elif t.contains("!"):
		pick = "gest/hard_nod" if randf() < 0.5 else "gest/dismissing"
	elif randf() < 0.55:
		pick = PLAIN[randi() % PLAIN.size()]
	if pick == _last and pick != "":
		pick = "gest/nod" if pick != "gest/nod" else "gest/acknowledging"
	_last = pick
	return pick


## A mood's idle for a story bust ([show id sad]): "" keeps his own.
static func mood_idle(expression: String) -> String:
	match expression:
		"sad", "grim", "tired", "mourning":
			return "gest/idle_sad"
		"happy", "smile", "grin", "proud":
			return "gest/idle_happy2"
		"hurt", "wounded", "injured":
			return "hurt/idle"
		"angry":
			return "gest/idle_neutral"
	return ""


static func _has(t: String, words: Array) -> bool:
	for w in words:
		if t.contains(String(w)):
			return true
	return false
