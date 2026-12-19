extends "res://scripts/pixels.gd"

# Independent of life_v3.dat, including new lives and album progress.
const SEEN := "user://first_play_seen.cfg"
const STICKERS := preload("res://assets/stickers.png")
var previous_mode: ProcessMode

func _ready() -> void:
	add_child(chime)
	if FileAccess.file_exists(SEEN):
		queue_free()
		return
	# Keep the title and its mouse handlers inactive until the modal closes.
	process_mode = Node.PROCESS_MODE_ALWAYS
	previous_mode = get_parent().process_mode
	get_parent().process_mode = Node.PROCESS_MODE_DISABLED

func _process(delta: float) -> void:
	clock += delta
	hovered = "ok" if buttons.has("ok") and buttons.ok.has_point(get_local_mouse_position()) else ""
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if hovered else Input.CURSOR_ARROW)
	queue_redraw()

func _input(event: InputEvent) -> void:
	get_viewport().set_input_as_handled()
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel"):
		dismiss()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var inside: bool = buttons.has("ok") and buttons.ok.has_point(event.position)
		if event.pressed:
			pressed = "ok" if inside else ""
		elif pressed == "ok" and inside:
			dismiss()
		else:
			pressed = ""

func dismiss() -> void:
	var file := FileAccess.open(SEEN, FileAccess.WRITE)
	if file:
		file.store_line("seen")
		file.close()
	get_parent().process_mode = previous_mode
	set_process_input(false)
	queue_free()

func entry(y: int, caption: String, tint: Color, first: String, second: String) -> void:
	bevel(Rect2(48,y-15,94,31), tint)
	text(caption,107,y)
	draw_string(FONT,Vector2(156,y-3),first,HORIZONTAL_ALIGNMENT_LEFT,-1,12,INK)
	draw_string(FONT,Vector2(156,y+14),second,HORIZONTAL_ALIGNMENT_LEFT,-1,12,BROWN)

func _draw() -> void:
	backdrop()
	panel(Rect2(28,11,456,260),PAPER,Color("c78355"),5)
	icon(0,142,37)
	icon(1,370,37)
	label_at("금쪽이 키우는 법",256,36,24)
	text("화면을 연타해 레이스를 통과한 뒤, 공부와 놀기로 금쪽이를 키워요.",256,63)
	entry(95,"달걀",Color("ffdc86"),"레이스와 성장 중에 모으는 게임 속 돈이에요.","상점에서 물건을 사거나 학원비를 낼 때 써요.")
	icon(2,66,95)
	entry(142,"인생도",Color("aadfff"),"공부는 오른쪽, 놀기는 왼쪽으로 움직여요.","양 끝에 닿으면 게임이 끝나요. 균형을 맞춰 주세요!")
	bevel(Rect2(53,138,27,9),INK,2)
	rect(55,140,12,5,MELON)
	rect(67,140,11,5,SKY)
	var marker := 66 + roundi(sin(clock*2.0)*8)
	rect(marker-2,135,5,15,INK)
	rect(marker-1,137,3,11,WHITE)
	entry(189,"반항도",Color("ffb393"),"높을수록 금쪽이가 지시를 더 자주 거절해요.","한 가지만 시키면 오르고, 번갈아 시키면 내려가요.")
	draw_texture_rect_region(STICKERS,Rect2(54,177,24,24),Rect2(0,0,24,24))
	for y in [118,165,212]:
		for x in range(50,462,6):
			rect(x,y,3,1,Color("eac590"))
	text("첫 화면의 [?]에서 더 알아봐요.",153,239,BROWN)
	btn("ok",274,223,187,31,"알겠어요",MINT)
