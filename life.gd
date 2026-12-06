extends RefCounted

const SAVE_PATH := "user://geumjjogi-prototype-v1.save"
const SAVE_VERSION := 1
const COMMON_ITEMS := {
	"plan": ["공부 계획표", 20, "공부 순응 +1", true, 1],
	"promise": ["놀이 약속표", 20, "놀이 순응 -1", true, 1],
	"schedule": ["생활 시간표", 40, "자연 하락 20% 완화", true, 1],
	"snack": ["간식 타임", 10, "인생 게이지 -8", false, 3],
	"reading": ["함께 읽는 책", 10, "인생 게이지 +8", false, 3],
}
const STAGE_ITEMS := [
	{"book": ["그림책", 25, "공부 순응 +1", true, 1],
	 "puzzle": ["그림 맞추기", 10, "인생 게이지 +10", false, 2]},
	{"desk": ["유아 책상", 35, "공부 순응 +2", true, 1],
	 "ball": ["축구공 놀이", 15, "인생 게이지 -12", false, 2]},
]
const CONSUMABLES := {"snack": -8, "reading": 8, "puzzle": 10, "ball": -12}
const EVENTS := {
	5: {"title": "첫 시간표", "intro": "“옆집은 벌써 영어로 투정을 부린단다.”",
		"choices": ["영어유치원", "아동 축구 교실"], "cost": 20,
		"lines": ["영어는 늘었다. ‘싫어’를 세 나라 말로 한다.", "공은 놓쳤지만 간식 줄은 놓치지 않았다."]},
	8: {"title": "방과 후 계약", "intro": "학교가 끝난 뒤 금쪽이를 어디로 보낼까요?",
		"choices": ["대치동 학원", "태권도 학원"], "cost": 30,
		"lines": ["숙제도 하고, 쉬는 시간도 분 단위로 협상했다.", "검은 띠가 목표랬는데 출입문 비밀번호부터 외웠다."]},
}

var state: Dictionary = {}
var rng := RandomNumberGenerator.new()


func new_life(clicks: int) -> void:
	rng.randomize()
	state = {
		"version": SAVE_VERSION, "age": 0, "xp": 0, "eggs": 10 + clicks * 2,
		"gauge": 0.0, "rebellion": 0, "last": 0, "stage": 0, "items": {},
		"purchased": {}, "history": [], "event": {}, "done": false,
		"line": "“건강하게만 자라다오. 일단 책은 여기 둘게.”", "reaction": "neutral",
	}
	save()


func save() -> void:
	if state.is_empty():
		return
	state.rng = rng.state
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file != null:
		file.store_var(state)
		file.close()


func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return false
	var saved: Variant = file.get_var()
	if not saved is Dictionary or saved.get("version") != SAVE_VERSION:
		return false
	state = saved
	rng.state = state.rng
	return true


func advance_time(seconds: float) -> void:
	var rate := 0.8 if state.items.has("schedule") else 1.0
	state.gauge = clampf(state.gauge - seconds * rate, -100.0, 100.0)


func xp_needed() -> int:
	return 20 if state.age < 5 else 40


func rebellion_probability(age: int, rebellion: int) -> float:
	var base := 0.08 if age >= 5 else 0.05
	if age >= 8:
		base = 0.12
	return base + rebellion * 0.003


func command(direction: int) -> bool:
	if not state.event.is_empty() or state.done:
		return false
	if state.last != 0:
		var rebellion_change := 3 if state.last == direction else -5
		state.rebellion = clampi(state.rebellion + rebellion_change, 0, 100)
	state.last = direction
	var change := 0
	if rng.randf() < rebellion_probability(state.age, state.rebellion):
		state.reaction = "rebel"
		if rng.randf() < 0.4:
			state.line = "“지금은 싫어!” 금쪽이가 고개를 돌렸어요."
		elif state.age < 5:
			state.line = "금쪽이가 이불 속으로 쏙. 낮잠을 자요."
			change = -1
		else:
			state.line = "금쪽이가 몰래 게임기를 켰어요."
			change = -5
	else:
		state.reaction = "study" if direction == 1 else "play"
		if direction == 1:
			change = 5 + int(state.items.has("plan")) + int(state.items.has("book"))
			change += 2 * int(state.items.has("desk"))
			state.line = "금쪽이가 그림책을 펼쳤어요." if state.age < 5 else "금쪽이가 책상에 앉았어요."
		else:
			change = -5 - int(state.items.has("promise"))
			state.line = "금쪽이가 장난감을 꺼냈어요." if state.age < 5 else "금쪽이가 신나게 놀아요."
	shift_gauge(change)
	state.eggs += 1
	state.xp += 1
	if state.xp < xp_needed():
		return false
	state.xp = 0
	state.age += 1
	if EVENTS.has(state.age):
		state.event = {
			"phase": "offer", "gauge": state.gauge, "rebellion": state.rebellion,
		}
	save()
	return true


func shift_gauge(change: int) -> void:
	state.gauge = clampf(state.gauge + change, -100.0, 100.0)


func shop_items() -> Dictionary:
	var items := COMMON_ITEMS.duplicate()
	items.merge(STAGE_ITEMS[state.stage])
	return items


func buy(id: String) -> bool:
	var items := shop_items()
	if not items.has(id):
		return false
	var item: Array = items[id]
	var purchased: int = state.purchased.get(id, 0)
	if state.eggs < item[1] or purchased >= item[4]:
		return false
	state.eggs -= item[1]
	state.purchased[id] = purchased + 1
	state.items[id] = state.items.get(id, 0) + 1
	save()
	return true


func use_item(id: String) -> bool:
	if not CONSUMABLES.has(id) or not state.items.has(id):
		return false
	shift_gauge(CONSUMABLES[id])
	state.items[id] -= 1
	if state.items[id] == 0:
		state.items.erase(id)
	save()
	return true


func advise(choice: int) -> void:
	var event: Dictionary = state.event
	if event.get("phase") != "offer":
		return
	event.advice = choice
	var alignment: float = event.gauge * (1 if choice == 0 else -1)
	var probability := rebellion_probability(state.age, event.rebellion) - alignment * 0.001
	if rng.randf() >= clampf(probability, 0.0, 1.0):
		settle(choice)
		return
	event.proposal = 1 - choice if rng.randf() < 0.6 else -1
	event.phase = "reaction"
	save()


func resolve_reaction(persuade: bool) -> void:
	var event: Dictionary = state.event
	if event.get("phase") != "reaction":
		return
	event.persuasion = "받아들임"
	var choice: int = event.proposal
	if persuade:
		var success := rng.randf() < 0.5
		event.persuasion = "재설득 성공" if success else "재설득 실패"
		if success:
			choice = event.advice
	settle(choice)


func settle(choice: int) -> void:
	var event: Dictionary = state.event
	var definition: Dictionary = EVENTS[state.age]
	var cost: int = definition.cost
	var outcome := "집에서 쉬었어요."
	var line := "“오늘은 집이 제일 좋아.”"
	if choice >= 0 and state.eggs >= cost:
		outcome = definition.choices[choice]
		line = definition.lines[choice]
	else:
		if choice >= 0:
			outcome = "등록 보류 · 집에서 쉬기"
			line = "달걀이 부족해서 무료로 집에서 쉬었어요."
		choice = -1
		cost = 0
	var gauge_effect := 0
	if choice >= 0:
		gauge_effect = 3 if choice == 0 else -3
	shift_gauge(gauge_effect)
	event.gauge = clampf(event.gauge + gauge_effect, -100.0, 100.0)
	state.eggs -= cost
	state.history.append({
		"age": state.age, "advice": definition.choices[event.advice],
		"actual": outcome, "cost": cost, "line": line,
		"attitude": 1 if choice == event.advice else 0,
	})
	event.phase = "result"
	event.outcome = outcome
	event.line = line
	event.cost = cost
	state.items.clear()
	state.purchased.clear()
	state.stage = 1
	save()


func continue_life() -> void:
	if state.event.get("phase") != "result":
		return
	state.event = {}
	state.done = state.age == 8
	state.reaction = "neutral"
	state.line = "새 시간표를 받아 들었어요."
	save()
