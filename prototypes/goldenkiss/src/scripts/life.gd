extends RefCounted
const Wishes = preload("res://scripts/wishes.gd")

# Each row holds one age. Route names are stable even if the Aseprite layers are reordered.
const AGES := [0, 5, 8, 12, 15, 19, 21, 25, 30]
const CHANCE := [0.05, 0.08, 0.12, 0.18, 0.25, 0.18, 0.18, 0.12]
const GROUPS := [
	["00 Baby"],
	["05 English kindergarten", "05 Soccer"],
	["08 Daechi academy", "08 Taekwondo"],
	["12 Tteokbokki", "12 PC cafe"],
	["15 Study date", "15 Skip class date"],
	["19 Exam prep", "19 Delivery"],
	["21 Graduate school", "21 Military service", "21 Job preparation", "21 Vocational training"],
	["25 Masters / PhD", "25 Phone salesperson", "25 Office worker", "25 Startup"],
	["30 Study abroad", "30 Employment", "30 Small business", "30 Construction"]
]
const TITLES := [
	["아기 금쪽이"], ["영어유치원", "아동 축구 교실"], ["대치동 학원", "태권도 학원"],
	["반장과 떡볶이", "동네 형과 PC방"], ["서연과 선행 데이트", "나래와 땡땡이"],
	["수능 준비", "배달 알바"], ["대학원 진학", "입대", "취업 준비", "기술 교육"],
	["석박사 준비", "휴대폰 판매", "회사 취업", "창업 준비"],
	["유학", "취직", "장사", "건설 현장 노동"]
]
const ADVICE := [
	[],
	["영어로 노래하는 유치원에 가 볼까?", "공 차는 거 좋아하지? 축구 배워 볼까?"],
	["대치동 학원, 같이 구경 가 볼래?", "태권도 배워서 띠 한번 따 볼까?"],
	["지우랑 떡볶이 먹고 와. 용돈 줄게.", "준호랑 PC방? 저녁 전엔 와야 해."],
	["서연이랑 고3 문제 푼다며? 다녀와.", "나래랑 땡땡이? 오늘만 봐준다."],
	["수능 한번 준비해 볼래? 뒷바라지할게.", "배달 알바 해 봐. 늦으면 꼭 연락하고."],
	["더 공부하고 싶으면 대학원은 어떠니?", "입대할 생각이면 지금이 어떨까?", "취업 준비할 때 내가 뭘 도와줄까?", "네 손재주로 기술을 배워 보면 어떨까?"],
	["석박사까지 해 보고 싶니? 응원할게.", "넌 설명을 잘하니 휴대폰 판매는 어때?", "마음에 든 회사가 있으면 지원해 봐.", "창업 생각 있으면 같이 알아볼까?"],
	["유학이 꿈이랬지? 다녀와도 괜찮아.", "안정된 직장을 구하고 싶다며?", "지금도 네 가게를 열고 싶니?", "현장 일이 좋다면 해 봐. 몸조심해."]
]
const PREFERENCE := [
	[],
	["나도 영어로 노래 부르고 싶어!", "난 공 차러 갈래! 골 넣을 거야!"],
	["친구랑 대치동 학원에 같이 다닐래.", "나도 태권도 도복 입어 보고 싶어!"],
	["지우랑 떡볶이 먹기로 했단 말이야.", "준호 형이 PC방에서 기다리고 있어."],
	["서연이랑 같이 있으면 공부도 잘돼.", "오늘은 수업 빠지고 나래랑 놀고 싶어."],
	["수능은 제대로 한번 준비해 보고 싶어.", "배달하면서 내 용돈은 내가 벌고 싶어."],
	["대학원에서 더 공부해 보고 싶어.", "군대부터 다녀오면 마음이 편할 것 같아.", "이젠 취업 준비에 집중하고 싶어.", "직접 손으로 만드는 기술을 배워 볼래."],
	["석박사 과정에 도전해 보려고 해.", "휴대폰 가게에서 일해 보려고.", "이번에 지원하고 싶은 회사가 있어.", "작게라도 내 사업을 시작해 보고 싶어."],
	["더 늦기 전에 유학을 다녀오려고.", "같이 일하고 싶은 회사가 생겼어.", "이번엔 내 가게 간판을 걸어 보려고.", "건설 현장에서 일할 때가 제일 뿌듯해."]
]
# Child's objection, then the parent's two responses.
const DISCUSSION := [
	[],
	["난 이게 좋아!", "한 번만 같이 가 볼까?", "그래, 그게 더 재밌겠구나!"],
	["나도 골라도 돼?", "한 번만 해 보고 정할까?", "그래, 네가 고른 데로 가자."],
	["내 생각은 달라.", "내 얘기도 잠깐 들어 볼래?", "그래, 늦으면 연락해."],
	["나도 생각이 있어.", "왜 걱정하는지 들어 줄래?", "알았어. 네 말을 믿을게."],
	["내가 정하고 싶어.", "하루만 더 생각해 볼래?", "그래, 네 선택을 믿어."],
	["내 계획도 들어 줘.", "다른 길도 한번 따져 볼까?", "생각이 깊었구나. 응원할게."],
	["내 길을 찾았어.", "걱정되는 게 하나 있는데…", "필요한 게 있으면 말해."],
	["오래 고민했어.", "마지막으로 한마디 해도 될까?", "네 결정이니 존중할게."]
]
const ORDER := [[0],[0,1],[0,1],[0,1],[0,1],[0,1],[0,1,2,3],[0,1,2,3],[0,1,3,2]]
const QUESTIONS := ["","첫 시간표","방과 후엔 어디로?","오늘 누구랑 놀까?","첫 데이트","졸업 후 계획","스물한 살의 봄","첫 명함","마지막 조언"]
const STORIES := [
	["건강하게만 자라다오. 일단 책은 여기 둘게."],
	["영어가 늘었다. 이제 싫다는 말도 영어로 한다.", "첫 골을 넣었다! 우리 골대인 건 비밀이다."],
	["오늘도 학원에 제일 먼저 갔다. 와이파이가 빠르다.", "송판 두 장을 격파했다. 리모컨은 세 번째였다."],
	["반장 지우와 떡볶이를 나눠 먹었다. 어묵은 혼자 다 먹었다.", "준호 형과 새벽까지 게임을 했다. 집에선 자는 척했다."],
	["외고를 꿈꾸는 서연이와 고3 문제집을 풀었다. 손도 잡았다.", "수업을 빼먹고 나래의 첫 타투 도안을 그렸다. 꽃 한 송이."],
	["아침 여섯 시. 아이가 먼저 일어났다. 나도 수험생이 됐다.", "첫 월급으로 치킨을 사 왔다. 배달비는 받겠단다."],
	["대학원 연구실에 들어갔다. 집보다 슬리퍼가 먼저 생겼다.", "첫 편지에 보고 싶다는 말이 가득했다. 강아지 얘기였다.", "이력서에 취미를 썼다. 면접 연습이 취미가 됐다.", "첫 수리비를 받았다. 우리 집 수도꼭지는 아직도 샌다."],
	["논문 첫 줄을 썼다. 제목만 벌써 스무 번 바꿨다.", "첫 손님은 나였다. 가족 할인은 없었다.", "사원증을 목에 걸었다. 퇴근할 때도 안 뺐다.", "가게 이름을 정했다. 상표 검색부터 다시 해야 했다."],
	["비행기 창가에서 찍은 사진을 보냈다. 구름 위로 해가 떴다.", "첫 출근길에 전화가 왔다. 넥타이 매는 법을 물었다.", "첫 손님으로 날 불렀다. 계산대 옆엔 우리 가족사진이 있었다.", "처음 지은 집 앞에서 사진을 찍었다. 모자가 잘 어울렸다."]
]
const YEARS := [20,30,40,50,60,70,80,100]
const ENDINGS := ["읽지 못한 메시지","급했던 하루","다음 주에는 꼭","내 방식대로","첫 휴가","평범해서 특별했던","이젠 내가 잔소리할게","백 살 금쪽이","돌아오지 않는 밤","수신 차단","마지막 말다툼","출생 재도전","둘만의 암호"]
const EPITAPHS := [
	"새벽 배달 뒤 연락이 끊겼다.\n‘데리러 갈게’라는 내 말은 끝내 읽히지 않았다.",
	"빚을 갚으려 서두른 마지막 출근길.\n현관에는 어제 벗어 둔 신발이 그대로 있었다.",
	"세 번의 무리한 약속 끝에 달력이 멈췄다.\n다음 주 일요일엔 우리 둘의 저녁 약속이 있었다.",
	"두 번의 큰 무리에도 자기 길을 고집했다.\n그가 남긴 낡은 수첩에서 내 사진을 찾았다.",
	"바쁘게 달리다 떠난 첫 휴가가 마지막이 됐다.\n바다 앞에서 웃던 사진을 오래 들여다봤다.",
	"일요일마다 같은 길을 걸었다.\n그가 가꾼 작은 정원에 올해도 꽃이 피었다.",
	"늙은 부모를 챙기던 아이도 노인이 됐다.\n식구들은 지금도 밥 먹었냐는 그 목소리를 기억한다.",
	"백 번째 생일에도 케이크 대신 떡볶이를 골랐다.\n가족들은 웃으며 마지막 한 접시를 나눠 먹었다.",
	"어느 날 신발 한 켤레가 사라졌다.\n금쪽이는 집을 나간 뒤 연락을 끊었다.",
	"성적 대신 내 안부를 한 번만 물어보지.\n그 문자를 끝으로 내 번호는 차단됐다.",
	"오늘도 내 말은 끝까지 못 했네.\n아이는 방문을 닫았다. 우리 대화도 거기서 멈췄다.",
	"달걀 앞에서 딱 한 걸음이 모자랐다.\n다음 레이스에 다시 지원하기로 했다.",
	"서로 다른 부탁에도 늘 답을 찾아냈다.\n이제 둘은 눈빛만 마주쳐도 웃음이 난다."
]
const XP := [20,40,40,60,60,60,50,50]
const COST := [0,20,30,40,50,60,70,80,100]
# name, price, effect, amount, purchase limit, description
const COMMON := [
	["공부 계획표",20,"study",1,1,"공부할 때 인생 +1"],
	["놀이 약속표",20,"play",1,1,"놀 때 인생 -1"],
	["생활 시간표",40,"slow",20,1,"자연 하락 20% 완화"],
	["간식 타임",10,"once",-8,3,"인생 -8"],
	["함께 읽는 책",10,"once",8,3,"인생 +8"]
]
const LOCAL := [
	[["그림책",25,"study",1,1,"공부할 때 인생 +1"],["그림 맞추기",10,"once",10,2,"인생 +10"]],
	[["유아 책상",35,"study",2,1,"공부할 때 인생 +2"],["축구공 놀이",15,"once",-12,2,"인생 -12"]],
	[["공부 타이머",45,"slow",20,1,"자연 하락 20% 완화"],["시범 초대권",15,"once",-12,2,"인생 -12"]],
	[["참고서",55,"study",2,1,"공부할 때 인생 +2"],["PC방 이용권",20,"once",-15,2,"인생 -15"]],
	[["집중 책상",70,"study",2,1,"공부할 때 인생 +2"],["데이트 준비",25,"once",15,2,"인생 +15"]],
	[["첫 용돈 기입장",45,"bonus",1,1,"순응 5회당 달걀 +3"],["교통비 지원",6,"discount",10,2,"다음 진로 비용 -10"]],
	[["업무 도구",75,"bonus",1,1,"순응 5회당 달걀 +3"],["외출 지원",20,"once",-15,2,"인생 -15"]],
	[["직업 장비",90,"bonus",1,1,"순응 5회당 달걀 +3"],["면접 준비",9,"discount",15,2,"다음 진로 비용 -15"]]
]
const SAVE_KEYS := ["phase","fast","age","xp","eggs","gauge","rebel","last","history","advice","habits","personality","snapshot","frozen_rebel","proposed","actual","answer","ending","purchases","bag","effects","discount","message","mischief","persuasion","attitude",
	"streak","fraction","next_wish","wish_id","flipped","seen","journal","special_cause","crisis"]
var phase := "ready"
var fast := false
var age := 0
var xp := 0
var eggs := 0
var gauge := 0.0
var rebel := 0
var last := 0
var history := [0]
var advice := [0]
var habits := {}
var personality := ""
var snapshot := 0.0
var frozen_rebel := 0
var proposed := -1
var actual := -1
var answer := ""
var ending := -1
var purchases := {}
var bag := {}
var effects := {}
var discount := 0
var message := "응애!"
var mischief := 0
var persuasion := -1
var attitude := 0
var gain := 0
var streak := 0
var fraction := 0
var next_wish := randi_range(10,14)
var wish_id := -1
var flipped := false
var seen := {}
var journal := []
var special_cause := ""
var crisis := false

func _init() -> void:
	Wishes.load_cards()

# Keep tenths across clicks, age boundaries, boosters and saves.
func earn(base: int) -> int:
	fraction += base * 6
	var whole := floori(fraction / 10.0)
	fraction %= 10
	eggs += whole
	return whole

func strength(combo: int) -> int:
	return 10 if combo <= 5 else 14 if combo <= 10 else 20 if combo <= 15 else 30

func step_size(cmd: int) -> int:
	return strength(streak+1 if cmd==last else 1) + int(effects.get("study" if cmd==1 else "play",0))

func boundary(reason: String) -> bool:
	gauge = clampf(gauge,-100,100)
	if absf(gauge) >= 100.0:
		special_cause = reason
		ending = 8 if gauge < 0 else 9
		phase = "end"
		return true
	return false

func current_wish() -> Dictionary:
	if crisis:
		var words := ["나한테도 할 말이 있어. 끝까지 들어 줄래?", "미안해. 네 얘기부터 들을게.", "그만해. 더는 듣고 싶지 않아."]
		if age < 2:
			words = ["금쪽이가 울음을 터뜨리고 두 팔을 뻗는다.", "많이 놀랐지? 이리 와, 안아 줄게.", "울어도 안 돼. 이제 그만 뚝!"]
		elif age < 8:
			words = ["나 속상해. 내 말 좀 들어 줘!", "이리 와. 뭐가 속상했어?", "떼써도 안 돼. 그만해."]
		elif age >= 19:
			words = ["이렇게 계속 다툴 거면 당분간 연락하지 말자.", "미안하다. 어디서부터 어긋났을까?", "네 뜻이 그렇다면 더는 연락 안 할게."]
		return {"surprise":false,"stage":stage(),"rule":"crisis","icon":"heart","ask":words[0],
			"replies":[words[1],words[2]],
			"results":["울음이 잦아들 때까지 안고 있었다." if age < 2 else "말이 끝날 때까지 가만히 기다렸다.","금쪽이가 조용히 돌아섰다."],
			"life":[-signi(roundi(gauge))*12,6],"anger":[-40,0],"cost":0}
	return Wishes.for_age(wish_id,age)

func open_wish() -> void:
	crisis = rebel == 100
	wish_id = -1 if crisis else Wishes.pick(self)
	if not crisis and wish_id < 0:
		# Recheck after some growth when no unseen, affordable card fits.
		next_wish = 10
		return
	if OS.is_debug_build():
		print("wish_id=%d age=%d stage=%d branch=%d" % [wish_id,age,stage(),history.back()])
	flipped = bool(randi()%2)
	phase = "wish"

func maybe_wish() -> void:
	if phase == "grow" and (next_wish <= 0 or rebel == 100):
		open_wish()

func respond(side: int) -> void:
	if phase != "wish" or side not in [0,1]:
		return
	var c := current_wish()
	var choice := 1-side if flipped else side
	var cost: int = c.cost if choice==0 else 0
	if eggs < cost:
		return
	var old := gauge
	var prev := rebel
	gauge = clampf(gauge+c.life[choice],-100,100)
	rebel = clampi(rebel+c.anger[choice],0,100)
	eggs -= cost
	var record := {"age":age,"id":wish_id,"choice":choice,"ask":c.ask,"reply":c.replies[choice],
		"outcome":c.results[choice],"cost":cost,"life":roundi(gauge-old),"rebel":rebel-prev,
		"stage":stage(),"branch":history.back(),"icon":c.icon}
	journal.append(record)
	seen[wish_id] = journal.size()
	next_wish = randi_range(10,25)
	var lost_argument := crisis and choice==1
	crisis = false
	if boundary(record.reply):
		return
	if lost_argument:
		special_cause = record.reply
		ending = 10
		phase = "end"
		return
	phase = "reply"
	message = "내 얘기 들어 줬네!" if choice==0 else "다음엔 내 맘대로!"
	if age < 2:
		message = "헤헤!" if choice==0 else "으앙…"
	elif age >= 15:
		message = "들어 줘서 고마워." if choice==0 else "…그렇게 생각해?"

func secret_unlocked() -> bool:
	var study := 0
	var play := 0
	for entry in journal:
		if entry.choice == 0 and entry.id >= 0:
			study += int(entry.life > 0)
			play += int(entry.life < 0)
	return study >= 2 and play >= 2 and age==30 and ending in range(8)


func data() -> Dictionary:
	var result := {}
	for key in SAVE_KEYS:
		result[key] = get(key)
	return result.duplicate(true)

func restore(saved: Dictionary) -> void:
	for key in SAVE_KEYS:
		set(key, saved[key])
	# A v3 save may have paused on a recycled or out-of-stage follow-up.
	if phase == "wish" and not crisis and (seen.has(wish_id) or not Wishes.eligible(self,Wishes.cards[wish_id])):
		phase = "grow"
		open_wish()

func stage() -> int:
	return history.size() - 1

func target() -> int:
	return 4 if fast else XP[stage()]

const ARCHIVE_REWARD := 6

static func race_reward(clicks: int, collected: int) -> int:
	return clicks + ARCHIVE_REWARD * collected if clicks >= 30 else 0

func birth(clicks: int, collected: int) -> void:
	if phase != "ready":
		return
	if clicks < 30:
		phase = "lost"
		ending = 11
	else:
		eggs = race_reward(clicks, collected)
		phase = "birth"

func tick(seconds: float) -> void:
	if phase in ["grow","choice","object","result","routine"]:
		gauge = maxf(-99.0, gauge - seconds * (1.0 - minf(0.5, effects.get("slow",0) * 0.01)))

func act(cmd: int, roll: float, kind: float) -> void:
	if phase != "grow":
		return
	if last:
		rebel = clampi(rebel + (6 if last == cmd else -10),0,100)
	var step := step_size(cmd)
	streak = streak+1 if last==cmd else 1
	last = cmd
	var base := 4 if fast else 1
	if roll < CHANCE[stage()] + rebel * 0.003:
		if kind < 0.4:
			message = "으앙!" if age < 2 else "싫어! 안 할래!" if age < 15 else "지금은 좀 그래."
		else:
			mischief += 1
			message = "쿨쿨... 자는 척!" if age < 8 else "몰래 게임 중!" if age < 19 else "잠깐 딴생각했네."
			gauge -= 1 if age < 8 else 5
	else:
		base += effects.get("bonus",0)
		gauge += cmd * step
		var talk := ["그림책 더 읽어 줘!","이건 나도 알아!","한 장만 더!"] if cmd == 1 else ["까르르!","재밌다!","한 번 더!"]
		if age < 2:
			talk = ["아우?", "옹알옹알", "빠빠!"] if cmd == 1 else ["꺄르르!", "까꿍!", "헤헤!"]
		elif age >= 8:
			talk = ["이번엔 만점!","복습 끝!","밑줄 쫙!"] if cmd == 1 else ["딱 한 판만!","간식 먹자!","오늘은 내 세상!"]
		if age >= 19:
			talk = ["이제 감이 잡혀.", "하나 더 배웠어.", "천천히 해 볼게."] if cmd == 1 else ["산책 좀 다녀올게.", "같이 커피 마실래?", "주말이 최고야!"]
		elif age >= 15:
			talk = ["오, 이게 풀리네.", "한 페이지만 더.", "오답 정리 끝!"] if cmd == 1 else ["친구 만나고 올게.", "노래 한 곡만!", "오늘은 좀 쉬자."]
		message = talk[xp % 3]
	gain = earn(base)
	next_wish -= 1
	if boundary(("공부" if cmd == 1 else "놀기")+" %d회 연속 지시" % streak):
		return
	xp += 1
	if xp == target():
		xp = 0
		age += 1
		message = "첫돌!" if age == 1 else "%d살이 됐어!" % age
		if age == 20 and habits.get(19) == "night":
			finish(0)
		elif age == AGES[stage()+1]:
			snapshot = gauge
			frozen_rebel = rebel
			phase = "choice"
			proposed = -1
			actual = -1
			persuasion = -1
		elif age == 23 and history[6] == 1:
			message = "전역했어! 충성!"

	maybe_wish()

func items() -> Array:
	var stock: Array = COMMON + LOCAL[stage()]
	if fast and stage() >= 5:
		# The equipment expires after only 8, 16 or 20 commands in fast mode.
		stock[5] = stock[5].duplicate()
		stock[5][1] = [3,6,8][stage()-5]
	return stock

func buy(id: int) -> bool:
	if phase != "grow" or id < 0 or id >= items().size():
		return false
	var it: Array = items()[id]
	if eggs < it[1] or purchases.get(id,0) >= it[4]:
		return false
	eggs -= it[1]
	purchases[id] = purchases.get(id,0) + 1
	if it[4] == 1:
		effects[it[2]] = effects.get(it[2],0) + it[3]
	else:
		bag[id] = bag.get(id,0) + 1
	return true

func use_item(id: int) -> void:
	if phase != "grow" or bag.get(id,0) == 0:
		return
	var it: Array = items()[id]
	bag[id] -= 1
	if it[2] == "discount":
		discount += it[3]
	else:
		gauge += it[3]
		boundary(it[0]+" 사용")

func context() -> String:
	match age:
		5: return "옆집 아이는 벌써 영어로 투정을 부린단다."
		8: return "영어 노래를 부르며 학교에 갔다." if history[1] == 0 else "축구 가방을 메고 첫 등교를 했다."
		12: return "숙제를 같이 하던 반장 지우가 문자를 보냈다." if history[2] == 0 else "도장에서 만난 준호 형이 PC방에 가자고 한다."
		15: return "외고 지망생 서연이와 고3 선행 공부? 타투 지망생 나래와 땡땡이?"
		19: return ("서연이와 수능 스터디를 꾸렸다." if history[4] == 0 else "나래가 같이 일하자고 한다.") + (" 준호 형이 알바를 소개했다." if history[3] == 1 else " 지우도 수능을 준비한다.")
		21: return "수능 성적표를 접어 두고 다음 계획을 세웠다." if history[5] == 0 else "배달하며 모은 돈으로 뭘 배워 볼까?"
		25: return ["연구실 선배가 논문 주제를 건넸다.","군에서 배운 통신 기술을 써먹을 때다.","면접에서 만난 동기가 회사에 자리가 났단다.","직접 고친 기계로 첫 주문을 받았다."][history[6]]
		30: return ["지도교수가 해외 연구실을 소개했다.","단골손님이 내 가게를 열어 보란다.","동료가 이직을 제안했다.","작게 시작한 장사에 제법 손님이 붙었다."][history[7]]
	return ""

func route_delta(idx:int) -> int:
	if age < 12:
		return 0
	if age <= 15:
		return 8 if idx==0 else -8
	return 6 if idx in [0,2] else -6

# Use the child's actual path, including a choice made against the parent's advice.
func routes() -> Array:
	if age == 21:
		return [0,1] if history[5] == 0 else [2,3]
	if age == 30:
		return [0,1] if history[7] in [0,2] else [2,3]
	return ORDER[stage()+1]

func price(idx: int) -> int:
	# Each pair must have a free route even with an empty wallet.
	if idx == 1 or (age in [21,30] and idx == 3):
		return 0
	var cost: int = COST[stage()+1]
	# Prior training and contacts open cheaper routes.
	var linked := false
	match age:
		19: linked = idx == history[4]
		21: linked = idx == (0 if history[5] == 0 else 2)
		25: linked = idx == history[6]
		30: linked = idx == history[7]
	if linked:
		cost = int(cost / 2.0)
	return maxi(0, cost - discount)

func recommend(idx: int, roll: float, alternative: int) -> void:
	if phase != "choice" or idx not in routes() or price(idx) > eggs:
		return
	proposed = idx
	actual = idx
	var bias := snapshot * (0.001 if idx == 0 else -0.001)
	var odds: float = CHANCE[stage()] + 0.003 * frozen_rebel - bias
	if roll < odds:
		var other := routes().duplicate()
		other.erase(idx)
		other = other.filter(func(i): return price(i) <= eggs)
		if not other.is_empty():
			actual = other[alternative % other.size()]
			phase = "object"
			return
	resolve()

func reconsider(try_again: bool, roll: float) -> void:
	if phase != "object":
		return
	if try_again:
		persuasion = int(roll < 0.5 + snapshot * (0.001 if proposed == 0 else -0.001))
		if persuasion == 1:
			actual = proposed
	resolve()

func resolve() -> void:
	var paid := price(actual)
	eggs -= paid
	history.append(actual)
	advice.append(proposed)
	purchases.clear()
	bag.clear()
	effects.clear()
	discount = 0
	var delta := route_delta(actual)
	if age in [5,8]:
		if mischief == 0:
			attitude += 1
		elif mischief >= 3:
			attitude -= 1
	elif age in [12,15]:
		attitude += signi(delta)
	mischief = 0
	gauge += delta
	if boundary(TITLES[stage()][actual]+" 선택"):
		return
	snapshot = clampf(snapshot + delta,-100,100)
	if age == 15:
		var score := snapshot * 0.5 + attitude * 12.5
		personality = "모범생" if score > 0 or (score == 0 and actual == 0) else "일진"
	elif age in [19,25]:
		if snapshot >= 40 and actual == 0:
			personality = "모범생"
		elif snapshot <= -40 and actual == 1:
			personality = "일진"
	answer = STORIES[stage()][actual]
	if age == 19 and actual == 0 and history[2] == 0:
		answer = "대치동 시절 풀던 문제집을 꺼냈다. 답지에만 손때가 탔다."
	if age == 19 and actual == 1 and history[3] == 1:
		answer = "준호 형이 소개한 가게에서 배달을 시작했다. 첫 손님은 나였다."
	if age == 25 and actual == 0 and history[6] != 0:
		answer = "일과 학업을 병행한다. 석박사 과정 전에 학위부터 마치기로 했다."
	if age == 25 and actual == 2 and history[6] == 1:
		answer = "군에서 통신 장비를 고쳐 본 덕에 기술팀에 들어갔다."
	if age == 30 and actual == 0 and history[7] != 0:
		answer = "해외 직업 연수를 떠났다. 공항에서 손을 놓기가 참 어려웠다."
	if age == 30 and actual == 2 and history[4] == 1:
		answer = "나래가 가게 간판을 그렸다. 열다섯에 함께 그린 그 꽃이었다."
	message = TITLES[stage()][actual] + "!"
	phase = "result"

func advance() -> void:
	match phase:
		"birth","reply": phase = "grow"
		"result": phase = "routine" if age >= 19 else "grow"
		"epilogue": phase = "end"
	maybe_wish()

const PLAN_LINES := {
	19: ["주말엔 집에서 같이 밥 먹자.", "네가 정한 속도로 해 봐.", "밤을 새워서라도 끝내 보자.  (무리)"],
	21: ["일요일은 비워 둘게. 같이 밥 먹자.", "네가 알아서 해 보겠다면 기다릴게.", "지금은 잠 좀 줄여도 되지 않을까?  (무리)"],
	25: ["주말에 올래? 네가 좋아하는 거 해 줄게.", "이제 네 생활에 맞춰 지내렴.", "조금 더 무리하면 자리 잡겠지.  (무리)"],
	30: ["이번 주말엔 내가 갈까? 같이 밥 먹게.", "우리 걱정 말고 네 생활부터 챙겨.", "며칠만 밤새우면 끝나겠지.  (무리)"]
}

func plans() -> Array:
	var lines: Array = PLAN_LINES[age]
	var options := [["bond",lines[0]],["solo",lines[1]],["rush",lines[2]]]
	if age == 19 and actual == 1:
		options.append(["night","새벽 배달 끝나고 혼자 올 수 있지?  (위험)"])
	if age == 25:
		options.append(["debt","대출을 좀 더 받아 보면 어떨까?  (빚)"])
	if age == 30:
		options.append(["unsafe","마감이 먼저긴 하지…  (안전 절차 생략)"])
	return options

func choose_plan(plan: String) -> void:
	if phase != "routine" or not plans().any(func(row): return row[0] == plan):
		return
	habits[age] = plan
	if age < 30:
		phase = "grow"
		message = {"bond":"그럼 주말에 봐!", "solo":"내가 해 볼게!", "rush":"밤새면 되지!", "night":"혼자 갈게...", "debt":"꼭 갚을게!"}[plan]
		maybe_wish()
		return
	if habits[25] == "debt" and habits[30] == "unsafe":
		finish(1)
	elif habits[19] == "rush" and habits[25] == "rush" and habits[30] == "rush":
		finish(2)
	else:
		var risks := 0
		var bonds := 0
		for value in habits.values():
			risks += int(value not in ["bond","solo"])
			bonds += int(value == "bond")
		finish(3 if risks >= 2 else 4 if risks == 1 else 5 if bonds < 2 else 6 if bonds < 4 else 7)

func finish(idx: int) -> void:
	ending = idx
	phase = "epilogue"

func memoir() -> Array:
	var friend := "지우가 떡볶이집에서 찍은 사진을 보냈다." if history[3] == 0 else "준호 형은 아직도 가끔 같이 게임을 하자고 했다."
	var partner := "서연이는 해외에서 해마다 편지를 보냈다." if history[4] == 0 else "나래의 작업실에는 둘이 그렸던 꽃이 남았다."
	var work := "마지막 배달을 마치고 집에 오던 밤이었다."
	if age == 30:
		work = ["낯선 나라에서 새벽마다 집에 전화를 걸었다.","회사 책상에 가족사진을 한 장 올려 두었다.","단골들이 가게 앞에 긴 줄을 만들었다.","자기 손으로 세운 건물들을 하나씩 세어 봤다."][actual]
	return [work, friend, partner, "부모가 떠난 뒤로도 우리 집 앨범은 두꺼워졌다." if ending >= 6 else "사진을 한 장씩 넘기며 아이의 이름을 불러 본다."]
