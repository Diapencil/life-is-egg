extends Control

const Life := preload("res://life.gd")
const Room := preload("res://room.gd")
const KOREAN_FONT := preload("res://fonts/NanumGothic-Regular.ttf")
const INK := Color("#eae7f4")
const DIM := Color("#b3b0ca")
const MINT := Color("#99d8bf")
const ROSE := Color("#ffc2ad")
const RACE_TIME := 10.0
const RACE_TARGET := 30

var game := Life.new()
var screen := "title"
var shop_open := false
var race_remaining := RACE_TIME
var race_clicks := 0
var save_timer := 0.0
var app_focused := true
var previous_browser_focus := true
var header: Label
var life_text: Label
var rebellion_text: Label
var life_bar: ProgressBar
var rebellion_bar: ProgressBar
var room: Control
var talk: Label
var section: VBoxContainer
var tools_row: HBoxContainer
var race_button: Button


func _ready() -> void:
	game.load_game()
	var theme_style := Theme.new()
	theme_style.default_font = KOREAN_FONT
	theme_style.default_font_size = 16
	theme_style.set_color("font_color", "Label", INK)
	theme_style.set_color("font_color", "Button", INK)
	theme_style.set_color("font_disabled_color", "Button", DIM.darkened(0.15))
	theme_style.set_stylebox("normal", "Button", box(Color("#383451"), Color("#645c79"), 8, 9))
	theme_style.set_stylebox("hover", "Button", box(Color("#514566"), MINT, 8, 9))
	theme_style.set_stylebox("pressed", "Button", box(Color("#2b554d"), MINT, 8, 9))
	theme_style.set_stylebox("disabled", "Button", box(Color("#25243a"), Color("#444059"), 8, 9))
	theme_style.set_stylebox("focus", "Button", box(Color.TRANSPARENT, ROSE, 8, 9))
	theme_style.set_stylebox("background", "ProgressBar", box(Color("#17182a"), Color("#3c3b53"), 4))
	theme_style.set_stylebox("fill", "ProgressBar", box(MINT, MINT, 4))
	theme = theme_style
	var outer := MarginContainer.new()
	add_child(outer)
	outer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "top", "right", "bottom"]:
		outer.add_theme_constant_override("margin_" + side, 22)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 9)
	outer.add_child(layout)
	var top := HBoxContainer.new()
	layout.add_child(top)
	var title := label("금쪽이 키우기", 29, MINT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	header = label("", 16, ROSE)
	header.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top.add_child(header)
	room = Room.new()
	room.clip_contents = true
	room.custom_minimum_size.y = 185
	layout.add_child(room)
	talk = label("", 19, INK)
	talk.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layout.add_child(talk)
	var meters := HBoxContainer.new()
	meters.add_theme_constant_override("separation", 16)
	layout.add_child(meters)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meters.add_child(left)
	life_text = label("", 15, MINT)
	left.add_child(life_text)
	life_bar = meter(-100, 100)
	left.add_child(life_bar)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meters.add_child(right)
	rebellion_text = label("", 15, ROSE)
	right.add_child(rebellion_text)
	rebellion_bar = meter(0, 100)
	rebellion_bar.add_theme_stylebox_override("fill", box(ROSE, ROSE, 4))
	right.add_child(rebellion_bar)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", box(Color("#211e34"), Color("#48435d"), 12, 12))
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(panel)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	section = VBoxContainer.new()
	section.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	section.add_theme_constant_override("separation", 5)
	scroll.add_child(section)
	tools_row = HBoxContainer.new()
	tools_row.alignment = BoxContainer.ALIGNMENT_END
	layout.add_child(tools_row)
	refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		app_focused = false
		if is_node_ready():
			game.save()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		app_focused = true


func _process(delta: float) -> void:
	var browser_focus := true
	if OS.has_feature("web"):
		browser_focus = bool(JavaScriptBridge.eval("!document.hidden && document.hasFocus()"))
	var active := app_focused and browser_focus and previous_browser_focus
	previous_browser_focus = browser_focus
	if not active:
		return
	if screen == "race":
		race_remaining = maxf(0, race_remaining - delta)
		update_race()
		if race_remaining == 0:
			if race_clicks >= RACE_TARGET:
				game.new_life(race_clicks)
				screen = "life"
			else:
				screen = "failed"
			refresh()
	elif screen == "life" and not game.state.done:
		game.advance_time(delta)
		update_meters()
		save_timer += delta
		if save_timer >= 5.0:
			save_timer = 0.0
			game.save()


func refresh() -> void:
	clear(section)
	clear(tools_row)
	var selected_life := screen == "life"
	life_text.get_parent().get_parent().visible = selected_life
	room.racing = not selected_life
	room.age = game.state.get("age", 0)
	room.reaction = game.state.get("reaction", "neutral")
	room.queue_redraw()
	header.text = "0–8살 웹 프로토타입"
	match screen:
		"title", "failed":
			talk.text = "우리 집에 올 금쪽이를 뽑습니다."
			section.add_child(label("출생 오디션" if screen == "title" else "이번에는 아쉽게도…", 24, MINT))
			section.add_child(label("10초 동안 30번 이상 클릭하세요. 성공하면 클릭 수만큼 시작 달걀이 늘어요.", 16, DIM))
			if screen == "failed":
				section.add_child(label("이번 결과  %d / %d" % [race_clicks, RACE_TARGET], 16, ROSE))
			elif not game.state.is_empty():
				add_button(section, "%d살부터 이어하기" % game.state.age, resume)
			add_button(section, "레이스 시작" if screen == "title" else "다시 도전", start_race)
		"race":
			talk.text = "제한 시간 동안 최대한 많이 클릭하세요!"
			race_button = add_button(section, "", race_click)
			race_button.custom_minimum_size.y = 85
			race_button.grab_focus()
			update_race()
		"life":
			update_life()
			add_button(tools_row, "저장하고 제목 화면", return_to_title)
			if game.state.done:
				show_summary()
			elif not game.state.event.is_empty():
				show_event()
			elif shop_open:
				show_shop()
			else:
				show_commands()


func show_commands() -> void:
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	section.add_child(buttons)
	for direction in [1, -1]:
		var button := add_button(buttons, "공부" if direction == 1 else "놀기", command.bind(direction))
		button.custom_minimum_size.y = 58
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	section.add_child(label("같은 지시를 반복하면 반항이 올라가고, 다른 지시로 바꾸면 내려가요.", 15, DIM))
	section.add_child(label("인생 게이지는 화면에 머무는 동안 내려가요. 상점과 사건에서도 시간이 흘러요.", 15, DIM))
	add_button(tools_row, "상점과 소지품", toggle_shop)
	if not game.state.history.is_empty():
		var previous: Dictionary = game.state.history.back()
		section.add_child(label("지난 기록  ·  %d살  %s" % [previous.age, previous.actual], 16, MINT))


func show_shop() -> void:
	section.add_child(label("상점과 소지품", 22, MINT))
	section.add_child(label("다음 분기에 지속 효과와 미사용품이 사라져요. 인생 게이지와 달걀은 이어져요.", 15, DIM))
	var items: Dictionary = game.shop_items()
	for id in items:
		var item: Array = items[id]
		var bought: int = game.state.purchased.get(id, 0)
		var count: int = game.state.items.get(id, 0)
		var row := HBoxContainer.new()
		section.add_child(row)
		var description := label("%s  ·  %s  ·  %s  ·  %s  ·  보유 %d" % [
			item[0], "공통" if Life.COMMON_ITEMS.has(id) else "나이 전용",
			"지속" if item[3] else "일회", item[2], count], 15, INK)
		description.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(description)
		var purchase := add_button(row, "%d 달걀  (%d/%d)" % [item[1], bought, item[4]], buy.bind(id))
		purchase.disabled = bought >= item[4] or game.state.eggs < item[1]
		if not item[3]:
			add_button(row, "사용", use_item.bind(id)).disabled = count == 0
	add_button(tools_row, "육성으로 돌아가기", toggle_shop)


func show_event() -> void:
	var event: Dictionary = game.state.event
	var definition: Dictionary = Life.EVENTS[game.state.age]
	section.add_child(label("%d살  ·  %s" % [game.state.age, definition.title], 23, MINT))
	match event.phase:
		"offer":
			section.add_child(label(definition.intro, 18, INK))
			if game.state.age == 8:
				var previous: Dictionary = game.state.history.back()
				if previous.actual == "영어유치원":
					section.add_child(label("금쪽이가 유치원에서 보던 영어책을 가방에 챙겨요.", 15, DIM))
				elif previous.actual == "아동 축구 교실":
					section.add_child(label("금쪽이가 축구 교실에서 배운 준비 운동을 보여줘요.", 15, DIM))
			section.add_child(label("등록비는 아이가 실제로 등록한 경우에만 차감돼요.", 15, DIM))
			for index in range(definition.choices.size()):
				add_button(section, "%s 권하기  ·  %d 달걀" % [definition.choices[index], definition.cost], advise.bind(index))
		"reaction":
			var proposal: String = "집에서 쉬기" if event.proposal < 0 else definition.choices[event.proposal]
			section.add_child(label("부모의 권유  ·  " + definition.choices[event.advice], 16, DIM))
			section.add_child(label("“나는 %s 하고 싶어.”" % proposal, 20, ROSE))
			add_button(section, "아이의 선택 받아들이기", resolve_event.bind(false))
			add_button(section, "한 번 더 설득하기", resolve_event.bind(true))
		"result":
			section.add_child(label("부모의 권유  ·  " + definition.choices[event.advice], 16, DIM))
			section.add_child(label("실제 결과  ·  %s  ·  %d 달걀 사용" % [event.outcome, event.cost], 18, ROSE))
			var persuasion: String = event.get("persuasion", "")
			section.add_child(label(event.line if persuasion.is_empty() else persuasion + "  ·  " + event.line, 16, INK))
			section.add_child(label("지난 구간의 지속 효과와 미사용품을 정리했어요.", 15, DIM))
			add_button(section, "8살까지의 기록 보기" if game.state.age == 8 else "계속 키우기", finish_event)


func show_summary() -> void:
	talk.text = "금쪽이가 8살이 되었어요!"
	section.add_child(label("우리 집 금쪽이 성장 기록", 24, MINT))
	for entry in game.state.history:
		section.add_child(label("%d살  ·  권유 %s  →  실제 %s" % [entry.age, entry.advice, entry.actual], 17, INK))
		section.add_child(label(entry.line, 15, DIM))
	add_button(section, "새 인생 시작", start_race)


func start_race() -> void:
	race_remaining = RACE_TIME
	race_clicks = 0
	shop_open = false
	screen = "race"
	refresh()


func race_click() -> void:
	race_clicks += 1
	update_race()


func update_race() -> void:
	header.text = "남은 시간  %04.1f초" % race_remaining
	race_button.text = "전진  ·  %d / %d 클릭" % [race_clicks, RACE_TARGET]
	room.runner = minf(float(race_clicks) / RACE_TARGET, 1.0)
	room.queue_redraw()


func resume() -> void:
	screen = "life"
	refresh()


func return_to_title() -> void:
	game.save()
	shop_open = false
	screen = "title"
	refresh()


func toggle_shop() -> void:
	shop_open = not shop_open
	refresh()


func command(direction: int) -> void:
	var changed_age: bool = game.command(direction)
	if changed_age and not game.state.event.is_empty():
		refresh()
	else:
		update_life()


func buy(id: String) -> void:
	if game.buy(id):
		refresh()


func use_item(id: String) -> void:
	if game.use_item(id):
		refresh()


func advise(index: int) -> void:
	game.advise(index)
	refresh()


func resolve_event(persuade: bool) -> void:
	game.resolve_reaction(persuade)
	refresh()


func finish_event() -> void:
	game.continue_life()
	refresh()


func update_life() -> void:
	var state: Dictionary = game.state
	header.text = "%d살  ·  다음 나이 %d/%d XP  ·  달걀 %d" % [state.age, state.xp, game.xp_needed(), state.eggs]
	if state.age == 8:
		header.text = "8살  ·  달걀 %d" % state.eggs
	talk.text = state.line
	talk.add_theme_color_override("font_color", ROSE if state.reaction == "rebel" else INK)
	room.age = state.age
	room.reaction = state.reaction
	room.queue_redraw()
	update_meters()


func update_meters() -> void:
	var state: Dictionary = game.state
	life_text.text = "인생 게이지  %+d  ·  놀기 ↔ 공부" % roundi(state.gauge)
	rebellion_text.text = "반항  %d / 100" % state.rebellion
	life_bar.value = state.gauge
	rebellion_bar.value = state.rebellion


func clear(parent: Node) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()


func label(value: String, font_size: int, color: Color) -> Label:
	var widget := Label.new()
	widget.text = value
	widget.add_theme_font_size_override("font_size", font_size)
	widget.add_theme_color_override("font_color", color)
	return widget


func meter(minimum: float, maximum: float) -> ProgressBar:
	var widget := ProgressBar.new()
	widget.min_value = minimum
	widget.max_value = maximum
	widget.show_percentage = false
	widget.custom_minimum_size.y = 9
	return widget


func add_button(parent: Node, value: String, action: Callable) -> Button:
	var widget := Button.new()
	widget.text = value
	widget.pressed.connect(action)
	parent.add_child(widget)
	return widget


func box(fill: Color, border: Color, radius: int, margin: int = 0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		style.set_content_margin(side, margin)
	return style
