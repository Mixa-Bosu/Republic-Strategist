class_name FlightHub
extends Node
## Everything about your own fighter that main.gd has to hold (Casper, Dec 28
## and 29): the page before a flight, the workshop's page, the scene in which
## Hunker gives her to you, and the flight that is on (FlightRun). main.gd
## makes one, and asks it covers() and busy().

const GIFT := "res://story/side/wings_gift.txt"

var main: Node
var plan := FlightPlan.new()
var shop := WingShop.new()
var run: FlightRun
var _back_to := ""             ## the page the workshop was opened from


func set_up(m: Node) -> void:
	main = m
	name = "FlightHub"
	for p in [plan, shop]:
		main._ui.add_child(p)
		Sfx.screen(p)
	plan.launched.connect(_launch)
	plan.closed.connect(_plan_shut)
	plan.workshop_requested.connect(func(from: String):
		_back_to = from
		_open_shop())
	shop.closed.connect(func():
		var to := _back_to
		_back_to = ""
		if to != "":
			open_plan(to)
		else:
			main.room.look_at_fighter(false)
			main.room.refresh())
	shop.painted.connect(func(): main.room.dress_fighters())
	main.room.flight_requested.connect(open_plan)
	main.room.workshop_requested.connect(_open_shop)
	main.room.wings_requested.connect(gift)


func covers() -> bool:
	return plan.visible or shop.visible or run != null


func pages() -> bool:
	return plan.visible or shop.visible


func open_plan(from := "table") -> void:
	if run != null or not Wings.yours():
		return
	plan.open(from)
	main.room.look_at_fighter(from == "deck")


func _plan_shut() -> void:
	main.room.look_at_fighter(false)
	main.room.refresh()


func _open_shop() -> void:
	shop.open()
	main.room.look_at_fighter(true)


# ================================================================ a flight

func _launch(what: Dictionary, mate: Dictionary, from: String) -> void:
	if run != null or Wings.problem() != "":
		return
	if main._alert != null:
		main._alert.hide()
	Game.auto_pause()
	Game.queue_save()
	main.room.look_at_fighter(false, true)
	run = FlightRun.new()
	add_child(run)
	run.over.connect(_landed, CONNECT_ONE_SHOT)
	run.start(main, what, mate, from)


func _landed(card: Dictionary) -> void:
	var r := run
	run = null
	r.get_tree().create_timer(0.6).timeout.connect(r.queue_free)
	RankRules.settle()
	main._autosave_soon("Flight")
	main.room.refresh()
	if card.has("title"):
		main._show_report(card)
	elif String(card.get("toast", "")) != "":
		main.room.toast(String(card.toast))


func stop() -> void:
	plan.hide()
	shop.hide()
	if run != null:
		run.stop()
		run = null


# ================================================================ Hunker's present

func gift() -> void:
	if not Wings.offered() or main.vn.visible or run != null:
		return
	var no := Wings.flying_block()
	if no != "":
		main.room.toast(no)          # (he wants to take you up straight away)
		return
	Game.auto_pause()
	main._play_story(GIFT, func():
		Wings.given()
		main.room.dress_fighters()
		main._enter_room(false)
		main.room.stand_on_deck("catwalk")
		if String(Game.flags.get("wings_now", "")) == "yes":
			_launch({"kind": Wings.LESSON, "level": 0}, {}, "deck"))
