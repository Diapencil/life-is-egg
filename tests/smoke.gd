extends SceneTree


class TestLife extends "res://life.gd":
	func save() -> void:
		state.rng = rng.state


var failures := 0


func _initialize() -> void:
	var life := TestLife.new()
	life.new_life(30)
	life.rng.seed = 21
	check(life.state.eggs == 70, "race success pays 70 starting eggs")
	for i in range(11):
		life.command(1)
	check(life.state.rebellion == 30, "first command is neutral, repeats add 3")
	life.command(-1)
	check(life.state.rebellion == 25, "switching subtracts 5")
	check(life.state.eggs == 82 and life.state.xp == 12, "every command pays once")
	life.state.gauge = 2.0
	life.advance_time(5)
	check(is_equal_approx(life.state.gauge, -3.0), "active time drains the life gauge")
	check(life.buy("schedule") and life.buy("puzzle"), "purchase persistent and consumable items")
	life.advance_time(5)
	check(is_equal_approx(life.state.gauge, -7.0), "schedule reduces drain")
	check(life.use_item("puzzle") and is_equal_approx(life.state.gauge, 3.0), "puzzle is consumed")
	check(life.buy("puzzle"), "stock a consumable for branch cleanup")
	for i in range(88):
		life.command(1)
	check(life.state.age == 5 and life.state.event.phase == "offer", "age 5 locks commands at the event")
	var eggs: int = life.state.eggs
	life.command(-1)
	check(life.state.eggs == eggs, "commands during an event do not pay")
	var snapshot: float = life.state.event.gauge
	life.state.gauge = 0.0
	life.advance_time(10)
	check(is_equal_approx(life.state.gauge, -8.0) and life.state.event.gauge == snapshot,
		"event reading drains only the live gauge")
	life.state.event.merge({"phase": "reaction", "advice": 0, "proposal": 1}, true)
	life.resolve_reaction(false)
	check(life.state.eggs == eggs - 20 and life.state.history[0].actual == "아동 축구 교실",
		"child's actual choice is recorded and charged once")
	life.resolve_reaction(true)
	check(life.state.eggs == eggs - 20, "settled event cannot be charged twice")
	check(life.state.items.is_empty() and life.state.purchased.is_empty()
		and life.state.rebellion == 100 and is_equal_approx(life.state.gauge, -11.0),
		"branch clears purchases and keeps both gauges")
	check(life.shop_items().has("desk") and not life.shop_items().has("puzzle"), "age-specific stock rotates")
	life.continue_life()
	for i in range(120):
		life.command(-1)
	check(life.state.age == 8 and life.state.event.phase == "offer", "age 8 story follows 120 commands")
	life.state.eggs = 0
	life.state.event.advice = 0
	life.settle(0)
	check(life.state.history[1].cost == 0 and life.state.eggs == 0, "unaffordable path has free fallback")
	life.continue_life()
	check(life.state.done and life.state.history.size() == 2, "prototype reaches its summary")
	if failures == 0:
		print("PASS: Godot prototype smoke checks")
	quit(failures)


func check(value: bool, description: String) -> void:
	if not value:
		failures += 1
		push_error(description)
