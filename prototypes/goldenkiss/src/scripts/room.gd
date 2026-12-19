extends "res://scripts/pixels.gd"

const FILE := "user://life_v3.dat"
var game := Life.new()
var menu := "title"
var archive := {}
var unlocked := {}
var sound := true
var active := true
var clicks := 0
var remaining := 10.0
var started := false
var scene_time := 0.0
var autosave := 0.0
var detail := -1
var album_tab := 0
var popup := ""
var return_to := ""
var recovered := false
var log_index := -1
var help_index := 0
var danger_level := 0
var score := preload("res://scripts/music.gd").new()
var blocked_at := Vector2(-100,-100)
var last_down := Vector2(-100,-100)
var lock_until := 0.0
const RED := Color("b03d44")
const STICKERS = preload("res://assets/stickers.png")

func bonus_count() -> int:
	return archive.size()-int(archive.has(11))

func warning_level() -> int:
	return 2 if absf(game.gauge)>=80 else 1 if absf(game.gauge)>=50 else 0

func _ready() -> void:
	add_child(chime)
	add_child(score)
	chime.volume_db = -15
	if FileAccess.file_exists(FILE):
		var file := FileAccess.open(FILE,FileAccess.READ)
		if file:
			var saved = file.get_var(false)
			if saved is Dictionary and saved.get("version") == 3:
				archive = saved.archive
				sound = saved.sound
				game.restore(saved.state)
				unlocked = saved.get("unlocked",{})
				for old in archive.values():
					remember(old.history,old.phase)
				remember(game.history,game.phase)
				recovered = true


# The default history already contains the baby before the race is won.
func remember(history: Array, phase: String) -> void:
	if phase in ["ready","lost"]:
		return
	for i in history.size():
		unlocked[i*10+history[i]] = true

func save() -> void:
	var file := FileAccess.open(FILE,FileAccess.WRITE)
	if file:
		file.store_var({"version":3,"sound":sound,"archive":archive,"unlocked":unlocked,"state":game.data()})
		file.close()
	autosave = 0

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		active = false
		pressed = ""
		if is_node_ready():
			save()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		active = true

func target(pos: Vector2) -> String:
	if not Rect2(0,0,512,288).has_point(pos):
		return ""
	if game.phase == "ready" and menu == "":
		if not started and buttons.has("home") and buttons.home.has_point(pos):
			return "home"
		return "dash"
	for key in buttons:
		if buttons[key].has_point(pos):
			return key
	return ""

func _process(delta:float) -> void:
	score.update(delta,game.age,game.phase,menu,warning_level(),active and sound)
	if active:
		clock += delta
		elapsed += delta
		if menu in ["","store"] or (menu == "book" and return_to == ""):
			game.tick(delta)
			autosave += delta
			if autosave > 5.0 and game.phase not in ["ready","lost","end"]:
				save()
		if menu == "":
			if game.phase == "grow":
				if warning_level()>danger_level:
					sound_fx(235 if warning_level()==1 else 147)
				danger_level = warning_level()
			scene_time += delta
			if game.phase == "ready" and started:
				remaining = maxf(0.0, remaining-delta)
				if remaining <= 0:
					game.birth(clicks,bonus_count())
					started = false
					sound_fx(880 if game.phase == "birth" else 165)
					change()
			elif game.phase == "epilogue" and scene_time > 12:
				game.advance()
				change()
	hovered = target(get_local_mouse_position())
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if hovered else Input.CURSOR_ARROW)
	queue_redraw()

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		# After a screen change, a repeated click in the old spot must not
		# pick a direction, open a book or start another run accidentally.
		if event.pressed:
			last_down = event.position
			if clock < lock_until and last_down.distance_to(blocked_at) < 18:
				lock_until = clock + 0.4
				pressed = ""
				return
		var key := target(event.position)
		if event.pressed:
			pressed = key
			if key == "dash":
				clicks += 1
				started = true
				if clicks == 30 or clicks % 5 == 1:
					sound_fx(1046 if clicks >= 30 else 392+clicks*10)
		else:
			if key != "" and pressed == key and key != "dash":
				activate(key)
			pressed = ""
	elif event.is_action_pressed("ui_cancel") and menu in ["book","help","store","confirm"]:
		activate("close")

func sound_fx(freq:int) -> void:
	if sound:
		beep(freq)
	else:
		chime.stop()

func change() -> void:
	remember(game.history,game.phase)
	if menu=="" and game.phase in ["choice","object","result","routine","end","lost","birth","epilogue"]:
		blocked_at = last_down
		lock_until = clock + 0.45
	else:
		lock_until = 0.0
	if game.secret_unlocked() and not archive.has(12):
		archive[12] = game.data()
	if game.ending >= 0 and not archive.has(game.ending):
		archive[game.ending] = game.data()
	scene_time = 0
	buttons.clear()
	pressed = ""
	save()

func start(fast:bool) -> void:
	game = Life.new()
	game.fast = fast
	danger_level = 0
	clicks = 0
	remaining = 10
	started = false
	menu = ""
	change()

func in_progress() -> bool:
	return game.phase not in ["ready","lost","end"]

func activate(key:String) -> void:
	var phase := game.phase
	var before := menu
	var age := game.age
	var freq := 523
	var idx := key.get_slice(":",1).to_int()
	popup = ""
	match key.get_slice(":",0):
		"normal": start(false)
		"fast": start(true)
		"retry": start(game.fast)
		"new": menu = "confirm"
		"yes": menu = "modes"
		"resume": menu = ""
		"home":
			menu = "title"
			recovered = false
		"sound": sound = not sound
		"help","book","store","confirm":
			return_to = menu
			menu = key
			detail = -1
			album_tab = 0
			help_index = 0
			log_index = game.journal.size()-1
		"close":
			menu = "title" if menu == "confirm" else return_to
		"tab":
			detail = -1
			album_tab = idx
		"read":
			if (album_tab==0 and unlocked.has(idx)) or (album_tab in [1,2] and archive.has(idx)):
				detail = idx
		"log": log_index = idx
		"guide": help_index = idx
		"wish":
			if game.phase=="wish" and scene_time>=0.5:
				game.respond(idx)
		"ack":
			if game.phase=="reply" and scene_time>=0.35:
				game.advance()
		"buy":
			if game.buy(idx):
				popup = game.items()[idx][0]+" 구매 완료"
				freq = 784
		"use":
			game.use_item(idx)
			popup = game.items()[idx][0]+" 사용 완료"
		"study","play":
			game.act(1 if key=="study" else -1,randf(),randf())
			elapsed = 0
			freq = 660 if key=="study" else 494
			if age != game.age:
				freq = 988
		"pick": game.recommend(idx,randf(),randi())
		"accept","again": game.reconsider(key=="again",randf())
		"next": game.advance()
		"plan": game.choose_plan(game.plans()[idx][0])
	if phase != game.phase:
		match game.phase:
			"wish": freq = 1046 if not game.crisis else 156
			"reply": freq = 880 if game.journal.back().choice==0 else 330
			"end":
				menu = ""
				freq = 131 if game.ending>=8 else 880
			"object": freq = 247
			_: freq = 784
	if before != menu or phase != game.phase or age != game.age:
		change()
	elif key not in ["study","play"]:
		buttons.clear()
		save()
	sound_fx(freq)

func _draw() -> void:
	buttons.clear()
	match menu:
		"title","modes": title()
		"confirm": confirm()
		"store": store()
		"book": book()
		"help": help_page()
		_:
			match game.phase:
				"ready","lost": race()
				"birth","grow": room()
				"wish","reply": wish_page()
				"choice","object","result","routine": event_page()
				"epilogue": montage()
				"end": end_page()

func header(home := true) -> void:
	brand()
	if home:
		coins(game.eggs,325)
		btn("book",406,10,34,27,"",PAPER,12,6)
		btn("sound",445,10,29,27,"",PAPER,12,3 if sound else 4)
		btn("home",479,10,26,27,"")
		for x in [488,494]:
			rect(x,18,3,11,INK)
	else:
		btn("book",332,10,78,28,"도감",PAPER,12,6)
		btn("help",416,10,34,28,"?")
		btn("sound",456,10,34,28,"",PAPER,12,3 if sound else 4)

func title() -> void:
	draw_texture(ROOM,Vector2.ZERO)
	header(false)
	child(0,0,256,182,3)
	for i in 4:
		sparkle([193,209,301,317][i],[142,96,112,157][i],i*2)
	speech("나, 이 집에 태어날래!",35)
	panel(Rect2(20,210,472,64),PAPER,Color("c98557"),5)
	if in_progress() and menu == "title":
		label_at("%d살" % game.age,94,230,24)
		text("저장된 인생" if recovered else "잠시 쉬는 중",94,255,BROWN)
		btn("resume",172,220,153,43,"이어하기",MINT,24)
		btn("new",335,220,144,43,"새 게임",MELON,24)
	else:
		label_at("정자 레이스",104,231,24)
		text("10초 안에 30번 클릭!",104,256,BROWN)
		btn("normal",195,219,138,45,"일반",SKY,24)
		btn("fast",342,219,138,45,"빠른 성장",MELON,24)
		if hovered in ["normal","fast"]:
			label_at("한 살에 4번  ·  10클릭당 달걀 24개" if hovered == "fast" else "한 살에 20~60번  ·  10클릭당 달걀 6개",256,196,12,PAPER,2)
		elif bonus_count() > 0:
			label_at("출생 보너스 +%d 달걀" % (bonus_count()*Life.ARCHIVE_REWARD),256,196,12,PAPER,2)

func confirm() -> void:
	backdrop()
	panel(Rect2(81,67,350,151),PAPER,Color("d49461"))
	label_at("새로 시작할까요?",256,99,24)
	text("새 레이스를 시작하면 지금의 인생은 사라집니다.",256,132)
	text("발견한 엔딩은 도감에 남아요.",256,151,BROWN)
	btn("close",104,171,146,29,"취소")
	btn("yes",262,171,146,29,"새로 시작",MELON)

func race() -> void:
	race_field(clicks,remaining)
	label_at("정자 레이스",256,26,24,GOLD,2)
	if game.phase == "lost":
		label_at("레이스 탈락!",256,79,24,WHITE,2)
		panel(Rect2(58,199,396,71),PAPER,Color("bb7853"))
		text("기록 %d회   30번을 채우지 못했어요." % clicks,256,214)
		btn("home",78,229,172,28,"첫 화면")
		btn("retry",262,229,172,28,"다시 도전",MELON)
		return
	label_at("%.1f초" % remaining,256,59,12,WHITE,1)
	panel(Rect2(44,201,424,66),PAPER,Color("bb7853"))
	var tip := "화면 아무 곳이나 클릭하면 출발!"
	if started:
		tip = "통과! 출생 달걀 %d개 확보" % Life.race_reward(clicks,bonus_count()) if clicks>=30 else "30번까지 계속 클릭하세요!"
	text(tip,256,216)
	bar(64,237,268,minf(1,clicks/30.0),MINT if clicks>=30 else MELON)
	label_at("%d / 30" % clicks,397,240,24)
	if not started:
		label_at("10초 안에 30번 이상! 클릭당 달걀 한 알",256,178,12,WHITE,1)
		btn("home",15,15,67,25,"첫 화면")

func room() -> void:
	draw_texture(ROOM,Vector2.ZERO)
	var stage := game.stage()
	var branch: int = game.history.back()
	var cell: Array = atlas[Life.GROUPS[stage][branch]]
	var danger := warning_level()
	if danger:
		var shade := Color("722733") if game.gauge < 0 else Color("432968")
		shade.a = 0.12 if danger==1 else 0.25+0.035*sin(clock*5)
		rect(0,0,512,288,shade)
	child(stage,branch,256,178)
	if danger==0 and game.rebel<70:
		sparkle(239-cell[3],142,0)
		sparkle(271+cell[3],126,2)
		sparkle(277+cell[3],152,4)
	else:
		var bounce := roundi(sin(clock*6)*2)
		label_at("!!" if danger==2 else "!",273+cell[3],115+bounce,24,MELON if danger==2 else GOLD,2)
		var sx:int=240-cell[3]
		for k in 2:
			var dy := 116+k*14+int(fmod(clock*23,10))
			disk(sx-k*5,dy,3,4,INK)
			disk(sx-k*5,dy,2,3,SKY)
			rect(sx-1-k*5,dy,1,2,WHITE)
	var say := game.message
	if danger == 2 and elapsed>0.4:
		say = "집에 안 갈래..." if game.gauge<0 else "너무 숨 막혀..."
	elif danger == 1 and elapsed>1.0:
		say = "더 놀고 싶은데..." if game.gauge<0 else "좀 쉬면 안 돼?"
	if danger and game.age < 2 and elapsed > 0.4:
		say = "으아앙!" if danger == 2 else "으응…"
	elif danger == 2 and game.age >= 19 and elapsed > 0.4:
		say = "혼자 있고 싶어." if game.gauge<0 else "이젠 한계야."
	speech(say, max(16,134-2*int(cell[4])))
	header()
	if game.phase == "birth":
		panel(Rect2(20,210,472,64),PAPER,Color("c98557"),5)
		label_at("출생 성공!",145,230,24)
		text("첫 달걀 %d개  ·  도감 보너스 %d개 포함" % [game.eggs,Life.ARCHIVE_REWARD*bonus_count()],145,255,BROWN)
		btn("next",278,220,201,43,"키우기 시작",MINT,24)
		return
	# A ten-part meter shows the next whole egg even on unrewarded clicks.
	for i in 10:
		rect(332+6*i,42,5,4,INK)
		rect(333+6*i,43,3,2,GOLD if i<game.fraction else Color("dcad80"))
	if danger:
		var caption := ("가출" if game.gauge < 0 else "절연")+(" 임박!" if danger==2 else " 주의")
		panel(Rect2(13,48,94,25),MELON if danger==2 else GOLD,Color("a95f41"),2)
		text(caption,60,59,INK)
	if game.streak>=3:
		var next_power := game.step_size(game.last)
		var sign_text := "공부 +" if game.last>0 else "놀기 -"
		panel(Rect2(383,59,117,26),GOLD if game.streak < 10 else MELON,BROWN,2)
		text("%d연속  "%game.streak+sign_text+str(next_power),441,71)
	if elapsed < 0.52 and game.gain>0:
		label_at("+%d" % game.gain,277+cell[3],162-roundi(elapsed*48),12,WHITE,2)
	panel(Rect2(21,185,470,89),PAPER,Color("c98557"),4)
	text("인생 %+d" % int(game.gauge),66,199,RED if danger==2 else INK)
	var marker := 235 + roundi(game.gauge*1.13)
	bevel(Rect2(119,195,233,10),INK,2)
	rect(121,197,114,6,MELON)
	rect(235,197,115,6,SKY)
	for stop in [-90,-56,56,90]:
		rect(235+stop,196,2,6,INK.lightened(0.15))
	rect(234,196,2,8,INK)
	bevel(Rect2(marker-4,192,9,16),INK,2)
	rect(marker-2,194,5,12,WHITE)
	text(game.personality if game.personality else "성장 중",388,199,BROWN)
	btn("store",426,190,57,23,"상점",GOLD)
	for y in range(220,268,5):
		rect(177,y,2,3,Color("d9a878"))
	label_at("%d살" % game.age,65,234,24)
	text("다음 %d살" % Life.AGES[stage+1],65,257,BROWN)
	text("%d / %d" % [game.xp,game.target()],135,222)
	bar(104,232,62,float(game.xp)/game.target(),MINT)
	text("반항 %d" % game.rebel,135,249,RED if game.rebel>=70 else INK)
	bar(104,258,62,game.rebel/100.0,Color("ef675c"))
	btn("study",189,220,142,43,"공부",Color("ff7373") if game.gauge+game.step_size(1)>=100 else SKY,24,0)
	btn("play",340,220,142,43,"놀기",Color("ff7373") if game.gauge-game.step_size(-1)<=-100 else MELON,24,1)
	var tip: String = {"home":"잠시 멈춤","book":"성장 도감","sound":"소리 설정"}.get(hovered,"")
	if tip:
		label_at(tip,453,49,12,PAPER,2)

func event_page() -> void:
	backdrop()
	var choosing := game.phase in ["choice","object"]
	var stage := game.stage()+int(choosing)
	var options_for_age := game.routes() if game.phase == "choice" else []
	var idx: int = game.actual if game.phase != "choice" else options_for_age[0]
	if game.phase == "choice" and hovered.begins_with("pick:"):
		idx = hovered.get_slice(":",1).to_int()
	panel(Rect2(17,12,478,260),PAPER,Color("c78059"),5)
	bevel(Rect2(29,24,61,28),INK)
	text("%d살" % game.age,59,37,GOLD)
	label_at(Life.QUESTIONS[stage],222,36,24)
	coins(game.eggs,405,23)
	bevel(Rect2(30,66,146,162),Color("f4d49e"),6)
	bevel(Rect2(32,68,142,158),Color("ffe6b6"),6)
	child(stage,idx,103,194)
	sparkle(49,115,1)
	sparkle(155,152,2)
	text(Life.TITLES[stage][idx],103,211)
	text("인생 %+d" % int(game.gauge),66,248)
	text("반항 %d" % game.rebel,139,248)
	match game.phase:
		"choice":
			lines(game.context(),330,83,285)
			var n: int = options_for_age.size()
			text("어떤 길을 권할까요?",330,120 if n==2 else 110,BROWN)
			for j in n:
				var option: int = options_for_age[j]
				var price := game.price(option)
				var cost := "무료" if price == 0 else "%d개" % price
				var unsafe := absf(game.gauge+game.route_delta(option))>=100
				if price>game.eggs:
					cost = "%d 부족" % (price-game.eggs)
				elif unsafe:
					cost += " !"
				var y := 139+43*j if n==2 else 124+33*j
				var hue: Color = Color("ff8584") if unsafe else [SKY,MELON,MINT,GOLD][j]
				btn("pick:%d"%option,189,y,292,34 if n==2 else 26,Life.ADVICE[stage][option],hue,12,-1,price<=game.eggs,cost)
			if n==2:
				text("권유해도 금쪽이가 마음을 바꿀 수 있어요.",333,241,BROWN)
		"object":
			var words: Array = Life.DISCUSSION[stage]
			label_at(words[0],333,91,24)
			lines(Life.PREFERENCE[stage][game.actual],333,123,277)
			text("내 권유    "+Life.TITLES[stage][game.proposed],333,151,BROWN)
			btn("again",190,172,289,32,words[1],SKY,12,-1,true,"재설득")
			btn("accept",190,215,289,32,words[2],MELON,12,-1,true,"%d개" % game.price(game.actual))
		"result":
			var outcome := "금쪽이의 선택"
			if game.persuasion >= 0:
				outcome = "마음이 바뀌었어요!" if game.persuasion else "생각은 그대로예요"
			elif game.proposed != game.actual:
				outcome = "직접 고른 길"
			label_at(outcome,333,91,24)
			lines(game.answer,333,140,268)
			var sub := "달걀과 인생 게이지는 이어집니다."
			if game.personality:
				sub = "현재 성향   "+game.personality
			text(sub,333,185,BROWN)
			btn("next",190,210,289,36,"생활 계획 정하기" if game.age>=19 else "계속 키우기",MINT)
		"routine":
			text("어떤 말을 건넬까요?",333,83)
			text("생활 습관은 수명에 영향을 줘요.",333,105,BROWN)
			var options := game.plans()
			for i in options.size():
				btn("plan:%d"%i,190,122+34*i,290,27,options[i][1],[MINT,SKY,GOLD,MELON][i])

func store() -> void:
	backdrop()
	panel(Rect2(14,8,484,269),PAPER,Color("c78059"))
	label_at("달걀 상점",93,32,24)
	text("인생 %+d" % int(game.gauge),224,32)
	coins(game.eggs,313,17)
	btn("close",400,17,82,27,"돌아가기",MINT)
	var items := game.items()
	for i in items.size():
		var item: Array = items[i]
		var y := 53+28*i
		bevel(Rect2(25,y,458,25),Color("ffe6b8") if i<5 else Color("ffe195"),2)
		text(item[0],97,y+12)
		text(item[5],238,y+12,BROWN)
		var owned: int = game.purchases.get(i,0)
		var full: bool = owned >= item[4]
		var cost := ("적용 중" if item[4]==1 else "매진") if full else "구매 %d" % item[1]
		btn("buy:%d"%i,319,y,77,22,cost,SKY,12,-1,not full and game.eggs>=item[1])
		if item[4]>1:
			var qty: int = game.bag.get(i,0)
			var unsafe: bool = item[2]=="once" and absf(game.gauge+item[3])>=100
			btn("use:%d"%i,405,y,73,22,"위험!" if unsafe and qty>0 else "사용 %d"%qty,MELON if unsafe else MINT,12,-1,qty>0)
		else:
			text("지속",441,y+12,BROWN)
	text(popup if popup else "노란 줄은 나이 전용품  ·  다음 분기에서 물품과 효과가 사라져요.",256,261,BROWN)

func help_page() -> void:
	backdrop()
	panel(Rect2(26,15,460,252),PAPER,Color("bf8054"))
	label_at(["금쪽이 키우는 법","금쪽이의 마음"][help_index],256,42,24)
	var guide := [
		[["출생","10초 안에 30번 이상 누르면 클릭당 달걀 1개예요."],
		["달걀","일반 10회에 6개, 빠른 성장 10회에 24개예요."],
		["성장","공부 +10, 놀기 -10. 인생은 초당 1씩 내려가요."],
		["연속","같은 지시 6, 11, 16회부터 변화량은 14, 20, 30!"],
		["위험","인생 -100은 가출, +100은 절연으로 끝나요."],
		["상점","달걀로 산 물품과 효과는 다음 분기까지만 유지돼요."]],
		[["부탁","10~25회마다 새로운 부탁이 있으면 대화가 열려요."],
		["선택","부탁을 들으면 반항이 줄지만 인생이 치우칠 수 있어요."],
		["반항","같은 지시 +6, 바꾸면 -10. 100이 되면 마지막 대화!"],
		["진로","부모가 권해도 아이가 선택해요. 설득은 한 번뿐이에요."],
		["기록","액자에서 금쪽이와 나눈 대화와 엔딩을 볼 수 있어요."],
		["비밀","공부와 놀이 양쪽의 부탁을 두 번씩 들어 줘 보세요."]]]
	for i in 6:
		var row: Array = guide[help_index][i]
		var y := 68+i*26
		bevel(Rect2(40,y,53,20),Color("ffd689"),2)
		text(row[0],66,y+9)
		text(row[1],280,y+9)
	btn("guide:%d"%(1-help_index),105,228,142,26,"다음 장" if help_index==0 else "이전 장",SKY)
	btn("close",265,228,142,26,"알겠어요",MINT)

func book() -> void:
	backdrop()
	panel(Rect2(16,10,480,264),PAPER,Color("bf8054"))
	btn("tab:0",29,21,85,27,"성장 앨범",GOLD if album_tab == 0 else PAPER)
	btn("tab:1",120,21,86,27,"생애 %d/8"%count_ends(0,8),GOLD if album_tab==1 else PAPER)
	btn("tab:2",212,21,82,27,"특별 %d/5"%count_ends(8,13),GOLD if album_tab==2 else PAPER)
	btn("tab:3",300,21,86,27,"대화 %d"%game.journal.size(),GOLD if album_tab==3 else PAPER)
	btn("close",394,21,89,27,"돌아가기",MINT)
	if detail >= 0:
		if album_tab==0:
			var i := int(detail/10.0)
			var j := detail%10
			child(i,j,114,203)
			text("%d살" % Life.AGES[i],114,223)
			label_at(Life.TITLES[i][j],324,102,24)
			lines(Life.STORIES[i][j],324,157,270)
		else:
			var old := Life.new()
			old.restore(archive[detail])
			ending_art(detail,47,88)
			text("%d살"%(Life.YEARS[detail] if detail<8 else old.age),102,220)
			label_at(Life.ENDINGS[detail],321,90,24)
			lines(ending_story(old,detail),321,145,306)
			text(end_caption(old),321,195,BROWN)
		btn("tab:%d"%album_tab,168,229,176,27,"목록",SKY)
	elif album_tab == 0:
		var n := 0
		var x := 32
		for i in Life.GROUPS.size():
			for j in Life.ORDER[i]:
				if n%8 == 0:
					x = 32
				var w: int = [50,50,50,50,51,61,66,49][n%8] if n >= 8 and n < 16 else (56 if n>=16 else 53)
				var y := 57+int(n/8.0)*66
				var id: int = i*10+j
				var owned: bool = game.phase not in ["ready","lost"] and i<game.history.size() and game.history[i]==j
				var found := unlocked.has(id)
				btn("read:%d"%id,x,y,w,62,"",GOLD if owned else Color("ffe1af"),12,-1,found)
				if found:
					child(i,j,x+w/2,y+60,1)
				else:
					label_at("?",x+w/2,y+21,24,BROWN)
					text("%d살"%Life.AGES[i],x+w/2,y+46,BROWN)
				x += w+3
				n += 1
		text("해금 %d / %d   ·   이번 인생의 선택은 금색이에요." % [unlocked.size(),n],256,261,BROWN)
	elif album_tab == 3:
		journal_page()
	else:
		var special := album_tab==2
		for i in (5 if special else 8):
			var x := 32+i%2*228
			var y := 66+int(i/2.0)*42
			var id := i+8 if special else i
			var found := archive.has(id)
			var name:String = Life.ENDINGS[id] if found else "???"
			var label:String = ["가출","절연","반항","레이스","비밀"][i] if special else "%d살"%Life.YEARS[id]
			btn("read:%d"%id,x,y,219,34,label+"   "+name,MINT,12,2,found)
		if special:
			text("서로 다른 부탁에 귀를 기울이면 비밀 기록이 열려요.",256,215,BROWN)
		text("레이스 탈락을 제외한 기록마다 출생 달걀 +%d" % Life.ARCHIVE_REWARD,256,251,BROWN)

func count_ends(first:int, last:int) -> int:
	var n := 0
	for id in range(first,last):
		n += int(archive.has(id))
	return n

func ending_story(g, id:int) -> String:
	if g.age<8 and id==10:
		return "울음이 그치면 다 잊을 줄 알았다.\n아이는 자라면서 점점 말수가 줄었다."
	if g.age<12 and id in [8,9]:
		if id==8:
			return "어릴 때부터 마음 둘 곳을 찾지 못했다.\n훗날 아이는 집을 나가 연락을 끊었다."
		return "칭찬보다 숙제가 먼저였던 어린 시절.\n어른이 된 금쪽이는 내 번호를 차단했다."
	return Life.EPITAPHS[id]

func end_caption(g) -> String:
	if g.special_cause:
		return g.special_cause
	if g.ending==11:
		return "출생 전"
	return (g.personality+"   ·   " if g.personality else "")+Life.TITLES[g.stage()][g.history.back()]

func montage() -> void:
	draw_texture(ROOM,Vector2.ZERO)
	rect(0,0,512,288,Color("492744ab"))
	var t := mini(3,int(scene_time/3))
	var i: int = [game.stage(),3,4,game.stage()][t]
	var line: String = game.memoir()[t]
	panel(Rect2(176,17,160,170),PAPER,Color("d59b71"),4)
	bevel(Rect2(186,27,140,127),Color("ffd89d"))
	child(i,game.history[i],256,149)
	text("%d살   "%Life.AGES[i]+Life.TITLES[i][game.history[i]],256,168)
	label_at(line,256,209,12,PAPER,2)
	bar(120,244,170,scene_time/12.0,GOLD)
	btn("next",313,232,100,29,"건너뛰기")

func end_page() -> void:
	backdrop()
	var e := game.ending
	panel(Rect2(19,14,474,254),PAPER,Color("bf8054"))
	var subtitle := "금쪽이의 인생   ·   %d살" % Life.YEARS[e] if e<8 else "%d살의 선택   ·   특별 엔딩"%game.age
	text(subtitle,256,37,RED if e>=8 else BROWN)
	label_at(Life.ENDINGS[e],256,65,24)
	ending_art(e,41,93)
	lines(ending_story(game,e),323,131,310)
	text(end_caption(game),323,178,BROWN)
	text("비밀 기록 달성!  ·  특별 도감에서 확인" if game.secret_unlocked() else "도감 %d / 13    다음 인생 +%d 달걀" % [archive.size(),bonus_count()*Life.ARCHIVE_REWARD],323,198,BROWN)
	btn("book",44,220,201,31,"도감 열기",SKY,12,6)
	btn("home",258,220,209,31,"다시 키우기",MELON)

func sticker(kind:String,x:int,y:int) -> void:
	if kind=="book" or kind=="ball":
		icon(0 if kind=="book" else 1,x,y)
		return
	var id := ["heart","gift","game","snack","star"].find(kind)
	draw_texture_rect_region(STICKERS,Rect2(x-12,y-12,24,24),Rect2(24*id,0,24,24))

func changes(record:Dictionary) -> String:
	var line := "인생 %+d     반항 %+d" % [record.life,record.rebel]
	if record.cost:
		line += "     달걀 -%d"%record.cost
	return line

func wish_page() -> void:
	# The room stays visible, but never registers controls underneath the modal.
	backdrop()
	var answered := game.phase=="reply"
	var row:Dictionary = game.journal.back() if answered else game.current_wish()
	var crisis:bool = game.crisis if not answered else row.id==-1
	var header_color := MELON if crisis else (MINT if answered else GOLD)
	var slide := roundi(8*pow(1-minf(1,scene_time*6),2))
	draw_set_transform(Vector2(0,slide))
	panel(Rect2(27,23,458,234),PAPER,Color("bd7850"),5)
	bevel(Rect2(41,37,139,29),header_color,4)
	sticker(row.icon,57,51)
	text("마지막 대화" if crisis else ("금쪽이의 대답" if answered else ("돌발 사건" if row.surprise else "금쪽이의 부탁")),122,51)
	text("%d살"%game.age,211,50,BROWN)
	text("인생 %+d"%int(game.gauge),277,50,RED if absf(game.gauge)>=80 else INK)
	text("반항 %d"%game.rebel,354,50,RED if game.rebel>=70 else INK)
	icon(2,411,51)
	text(str(game.eggs),446,50)
	bevel(Rect2(41,76,136,152),Color("f3c892"))
	bevel(Rect2(43,78,132,148),Color("ffe5b3"))
	disk(109,208,55,8,Color("e6a570"))
	disk(109,206,54,8,Color("fff1be"))
	child(game.stage(),game.history.back(),109,204,3 if game.stage()==0 else 2)
	sparkle(57,105,3)
	sparkle(158,125,0)
	if not answered:
		bevel(Rect2(186,76,282,55),Color("f0d5a8"))
		bevel(Rect2(187,77,280,53),WHITE)
		for i in 8:
			rect(186-i,95+i,1,15-2*i,WHITE)
		lines(row.ask,327,103,262)
		for side in 2:
			var choice := 1-side if game.flipped else side
			var label:String = row.replies[choice]
			if choice==0 and row.cost>0:
				label += "  ·  달걀 %d"%row.cost
			var unsafe:bool = absf(game.gauge+row.life[choice]) >= 100 or (crisis and choice==1)
			var key := "wish:%d"%side
			btn(key,186,140+side*40,282,33,label,Color("ff8584") if unsafe else (SKY if side==0 else MELON))
			if scene_time < 0.5:
				buttons.erase(key)
			if hovered==key and unsafe:
				text("이 선택으로 인생이 끝나요!",327,233,RED)
		if scene_time<0.5:
			bar(222,229,216,scene_time/0.5,header_color)
		elif hovered not in ["wish:0","wish:1"]:
			text("어떻게 대답할까요?",327,234,BROWN)
	else:
		lines("“"+row.reply+"”",327,94,268,BROWN)
		for x in range(198,455,6):
			rect(x,111,3,1,Color("d8ac82"))
		lines(row.outcome,327,140,260)
		bevel(Rect2(188,168,278,27),Color("ffe4ae"))
		text(changes(row),327,181)
		btn("ack",245,207,164,31,"계속 키우기",MINT)
		if scene_time < 0.35:
			buttons.erase("ack")
	draw_set_transform(Vector2.ZERO)

func journal_page() -> void:
	if game.journal.is_empty():
		child(0,0,256,163)
		text("금쪽이가 부탁을 꺼내면 이곳에 대화가 남아요.",256,196,BROWN)
		return
	var entry:Dictionary = game.journal[log_index]
	bevel(Rect2(35,67,133,147),Color("ffe5b3"))
	child(entry.stage,entry.branch,102,196,3 if entry.stage==0 else 2)
	sticker(entry.icon,196,79)
	text("%d살의 대화"%entry.age,272,78,BROWN)
	lines(entry.ask,323,109,288)
	lines("“"+entry.reply+"”",323,143,286,BROWN)
	lines(entry.outcome,323,175,282)
	text(changes(entry),323,207)
	btn("log:%d"%(log_index-1),45,229,127,27,"이전",SKY,12,-1,log_index>0)
	text("%d / %d"%[log_index+1,game.journal.size()],256,242)
	btn("log:%d"%(log_index+1),341,229,127,27,"다음",SKY,12,-1,log_index+1<game.journal.size())
