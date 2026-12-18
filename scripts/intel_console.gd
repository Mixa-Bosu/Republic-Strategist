class_name IntelConsole
extends PanelContainer
## The intel feed as a little terminal at the bottom of the command room's
## side panel (Casper, v0.19). Oldest at the top, newest at the bottom with a
## timestamp, new lines type themselves out, and a cursor blinks at the end.

const GS := preload("res://scripts/game_state.gd")
const MONO_PATH := "res://assets/fonts/ShareTechMono.ttf"
const HEIGHT := 150.0

## Colours by what the line is about.
const BAD := ["massing", "launch", "counter", "ambush", "lost", "space_lost", "spotted", "battle", "hostile", "broke", "admiral_fled", "orbital_lost", "relief", "relief_lost", "hunker_call", "prize_failed", "prize_lost"]
const GOOD := ["captured", "captured_core", "space_won", "space_held", "freed", "general", "scouted", "new_ship", "ship_rep", "delivered", "built", "healed", "fighters", "courier", "intel_bought",
	"ship_award", "admiral_down", "admiral_taken", "wing_rank", "wing_callsign", "ship_repaired", "research_done", "module_built", "schematic_found", "prisoner_intel", "prisoner_ransom", "orbital_ready", "prize_adrift", "prize_taken", "prize_stripped", "kamino_online", "kamino_ready", "kamino_aboard"]
const C_TIME := "4f6a8a"
const C_BAD := "ff9a5a"
const C_GOOD := "9be38a"
const C_INFO := "7fd4ff"
const C_TEXT := "b9cde0"

static var _mono: Font

var _log: RichTextLabel
var _cursor: Label
var _live: Label
var _newest := -1.0
var _tw: Tween
var _blink := 0.0


static func mono() -> Font:
	if _mono == null:
		_mono = load(MONO_PATH) if ResourceLoader.exists(MONO_PATH) else UITheme.font(400)
	return _mono


func _ready() -> void:
	custom_minimum_size.y = HEIGHT
	size_flags_vertical = Control.SIZE_SHRINK_END
	var st := UITheme.box(Color(0.0, 0.012, 0.022, 0.97), Color(UITheme.LINE, 0.75), 0, 8)
	st.border_width_top = 2
	st.content_margin_top = 6
	st.content_margin_bottom = 6
	add_theme_stylebox_override("panel", st)
	set_meta("help", "The intel console: every report from your scouts, spies and fleet, newest at the bottom.")
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 3)
	add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	col.add_child(head)
	var t := UITheme.label("INTEL // COMMS LOG", 11, UITheme.BLUE)
	t.add_theme_font_override("font", UITheme.kfont())
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	_live = UITheme.label("● LIVE", 10, Color("6fd18b"))
	_live.add_theme_font_override("font", mono())
	head.add_child(_live)
	var rule := ColorRect.new()
	rule.color = Color(UITheme.LINE, 0.35)
	rule.custom_minimum_size.y = 1
	col.add_child(rule)
	_log = RichTextLabel.new()
	_log.bbcode_enabled = true
	_log.scroll_following = true
	_log.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_log.selection_enabled = false
	_log.add_theme_font_override("normal_font", mono())
	_log.add_theme_font_size_override("normal_font_size", 12)
	_log.add_theme_constant_override("line_separation", 1)
	_log.add_theme_color_override("default_color", Color(C_TEXT))
	_log.mouse_filter = Control.MOUSE_FILTER_PASS
	col.add_child(_log)
	_cursor = UITheme.label("> _", 12, Color(C_INFO))
	_cursor.add_theme_font_override("font", mono())
	col.add_child(_cursor)
	refresh()


func _process(delta: float) -> void:
	_blink += delta
	_cursor.text = "> _" if fmod(_blink, 1.0) < 0.55 else ">"
	_live.modulate.a = 0.45 + 0.55 * absf(sin(_blink * 1.6))


## Rebuild from Game.intel (newest first there, oldest first here).
func refresh() -> void:
	if _log == null:
		return
	var lines := PackedStringArray()
	var entries: Array = Game.intel.duplicate()
	entries.reverse()
	for e in entries:
		lines.append("[color=#%s][%s][/color] [color=#%s]%s[/color]" % [C_TIME, _stamp(float(e.get("at", 0.0))), _col(e), _clean(String(e.get("text", "")))])
	if lines.is_empty():
		lines.append("[color=#%s]No intel yet. Scouts, spies and your fleet report in here.[/color]" % C_TIME)
	var newest: float = float(Game.intel[0].get("at", 0.0)) if not Game.intel.is_empty() else 0.0
	var before := _log.get_total_character_count()
	var grew := _newest >= 0.0 and newest > _newest
	_newest = newest
	_log.text = "\n".join(lines)
	if _tw:
		_tw.kill()
	if grew:
		# Type the new line(s) out like a terminal.
		var total := _log.get_total_character_count()
		var from := clampi(before, 0, total)
		_log.visible_characters = from
		_tw = create_tween()
		_tw.tween_property(_log, "visible_characters", total, clampf((total - from) * 0.018, 0.2, 1.6))
		_tw.tween_callback(func(): _log.visible_characters = -1)
	else:
		_log.visible_characters = -1


## The local clock time of a report (HH:MM), or the day for older ones.
static func _stamp(at: float) -> String:
	if at <= 0.0:
		return "--:--"
	var bias: int = int(Time.get_time_zone_from_system().get("bias", 0)) * 60
	var d := Time.get_datetime_dict_from_unix_time(int(at) + bias)
	if GS._now() - at > 86400.0:
		return "%02d/%02d" % [d.day, d.month]
	return "%02d:%02d" % [d.hour, d.minute]


static func _col(e: Dictionary) -> String:
	var kind: String = e.get("kind", "")
	if kind in BAD:
		return C_BAD
	if kind in GOOD:
		return C_GOOD
	if kind != "":
		return C_INFO
	var t: String = e.get("text", "")
	if t.contains("⚔") or t.contains("massing") or t.contains("took") or t.contains("lost") or t.contains("captured"):
		return C_BAD
	return C_TEXT


## Square brackets would read as BBCode; emoji don't suit a terminal.
static func _clean(t: String) -> String:
	t = t.replace("[", "(").replace("]", ")")
	for g in ["⚔ ", "⚠ ", "🎉", "⚔", "⚠"]:
		t = t.replace(g, "")
	return t.strip_edges()
