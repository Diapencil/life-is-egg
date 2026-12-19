extends SceneTree
const Life = preload("res://scripts/life.gd")
var visits := {}
var outcomes := {}
var checks := 0
var failed := false

func check(ok: bool, description: String) -> void:
	checks += 1
	if not ok:
		failed = true
		printerr("FAIL ",description)
		quit(1)
		assert(false,description)

func grow_game(fast: bool):
	var g := Life.new()
	g.fast = fast
	g.birth(30,1)
	check(g.eggs == 36 and g.phase == "birth","birth")
	g.advance()
	return g

func run_life(choices: Array, plans: Array, expected: int, fast:=true) -> void:
	var g = grow_game(fast)
	var n := 0
	# Some paths require saving for later. The fast run covers the free path.
	var due := 0
	while g.phase == "grow" and n<1400:
		if g.gauge>0:
			g.act(-1,1.0,1.0)
		else:
			g.act(1,1.0,1.0)
		n += 1
		if g.phase == "choice":
			var st: int = g.stage()+1
			var opt: int = choices[st-1]
			check(g.age == Life.AGES[st],"event timing")
			var fee: int = g.price(opt)
			var before: int = g.eggs
			g.recommend(opt,1.0,0)
			check(g.phase=="result" and g.eggs == before-fee,"cost once at %d, price %d, balance %d"%[g.age,fee,before])
			visits[Life.GROUPS[st][opt]] = true
			g.advance()
			if st>=5:
				check(g.phase=="routine","adult plan")
				g.choose_plan(plans[st-5])
		if g.phase=="wish":
			check(n-due>=10 and not g.seen.has(g.wish_id),"spacing")
			due = n
			var c: Dictionary = g.current_wish()
			var choice := 1 if int(c.cost)>0 else 0
			g.respond(1-choice if g.flipped else choice)
			check(g.phase=="reply","action")
			g.advance()
	check(g.phase=="epilogue" and g.ending==expected,"outcome %d"%expected)
	check(n == (80 if expected==0 else 120) if fast else n==1370,"action count")
	check(g.memoir().size()==4,"montage")
	g.advance()
	check(g.phase=="end","end")
	outcomes[Life.YEARS[g.ending]]=true

func _initialize():
	seed(42)
	var lose := Life.new()
	lose.birth(29,0)
	check(lose.phase=="lost" and lose.eggs==0,"failure")
	check_features()
	check_economy()
	check_dialogue()
	check_growth()
	var g = grow_game(true)
	g.eggs = 80
	g.next_wish = 20
	g.act(1,0,0)
	check(g.rebel==0 and g.gauge==0 and g.xp==1 and g.eggs==82,"refusal")
	g.act(1,1,1)
	check(g.rebel==6 and g.gauge==10,"repeat")
	g.act(-1,1,1)
	check(g.rebel==0 and g.gauge==0,"switch")
	check(g.buy(0) and not g.buy(0) and g.buy(3),"limits")
	g.use_item(3)
	check(g.gauge==-8 and g.bag[3]==0,"use")
	g.act(1,1,1)
	check(g.gauge==3 and g.age==1 and g.effects.has("study"),"age and buff")
	for i in 16:
		g.act(1 if i%2 else -1,1,1)
	var frozen:float = g.snapshot
	g.tick(300)
	check(g.gauge==-99 and g.snapshot==frozen,"frozen choice")
	g.recommend(0,0,0)
	check(g.phase=="object","objection")
	var clone := Life.new()
	clone.restore(g.data())
	g.reconsider(true,0)
	check(g.history[1]==0 and g.persuasion==1 and g.effects.is_empty() and g.bag.is_empty(),"persuade and clear")
	clone.reconsider(true,1)
	var money := clone.eggs
	clone.reconsider(true,0)
	check(clone.history[1]==1 and clone.persuasion==0 and clone.eggs==money and clone.eggs==g.eggs+20,"reload / no double payment")
	var a := [0,0,0,0,0,0,0,0]
	var b := [1,1,1,1,1,3,1,3]
	var c := [0,1,0,1,1,2,2,1]
	var d := [1,0,1,0,0,1,3,2]
	run_life(a,["bond","bond","bond","bond"],7)
	run_life(b,["night"],0)
	run_life(d,["solo","solo","debt","unsafe"],1,false)
	run_life(c,["rush","bond","rush","rush"],2,false)
	run_life(a,["rush","rush","solo","solo"],3,false)
	run_life(a,["rush","solo","solo","solo"],4,false)
	run_life(b,["solo","solo","solo","solo"],5)
	run_life(c,["bond","bond","solo","solo"],6,false)
	run_life(d,["bond","bond","bond","bond"],7,false)
	run_life(a,["bond","bond","bond","bond"],7,false)
	var atlas: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/export/growth.json"))
	visits["00 Baby"]=true
	check(visits.size()==23 and outcomes.size()==8,"all paths")
	var art_ids := {}
	var sheet:Image = load("res://assets/export/growth.png").get_image()
	for key in visits:
		var bounds: Array = atlas[key]
		var id := int(bounds[0])
		check(sheet.get_region(Rect2i(0,id*64,64,64)).get_used_rect()==Rect2i(bounds[1],bounds[2],bounds[3],bounds[4]),"source bounds")
		art_ids[id] = true
	check(art_ids.size()==23 and atlas.size()==23,"all final layers used")
	check(atlas["30 Construction"][0]==14,"helmet and shovel")
	if failed:
		quit(1)
		return
	print("PASS 120 events x 2, special outcomes, ",checks," checks, 23 scenes, 23 animated layers, endings ",outcomes.keys())
	quit()

func check_features():
	for speed in [false,true]:
		var g = grow_game(speed)
		g.next_wish = 11
		for i in 10:
			g.act(1 if i%2 else -1,1,1)
		check(g.eggs==36+(24 if speed else 6),"doubled income")
		g.act(1,1,1)
		check(g.phase=="wish","pause")
		var saved: Dictionary = g.data()
		for i in 100:
			g.act(-1,1,1)
			g.tick(2.5)
		check(g.data()==saved,"modal stops time and input")
		var copy := Life.new()
		copy.restore(saved)
		check(copy.current_wish()==g.current_wish() and copy.flipped==g.flipped,"restore prompt")
		copy.respond(1)
		copy.respond(0)
		check(copy.journal.size()==1,"only one answer")
	for sign_ in [1,-1]:
		var g = grow_game(false)
		g.next_wish = 17
		for n in 14:
			g.act(sign_,1,1)
		check(g.phase=="end" and g.ending==(9 if sign_==1 else 8),"streak limit")
		check(g.strength(5)==10 and g.strength(6)==14 and g.strength(11)==20 and g.strength(16)==30,"steps")
		g=grow_game(true)
		g.gauge=sign_*98
		g.bag[3 if sign_<0 else 4]=1
		g.use_item(3 if sign_<0 else 4)
		check(g.phase=="end","shop endpoint")
	var g = grow_game(false)
	g.tick(400)
	check(g.gauge==-99 and g.phase=="grow","passive floor")
	g.act(1,1,1)
	check(g.phase=="grow" and g.gauge==-89,"return from floor")
	g.rebel=99
	g.gauge=0
	g.act(1,1,1)
	check(g.phase=="wish" and g.crisis,"crisis")
	var copy:=Life.new()
	copy.restore(g.data())
	g.respond(1 if g.flipped else 0)
	check(g.rebel==60 and g.phase=="reply","repair")
	copy.respond(0 if copy.flipped else 1)
	check(copy.phase=="end" and copy.ending==10,"revolt")
	check(Life.Wishes.cards.size()==120,"content")
	var font:Font = load("res://assets/font/Galmuri11-Bold.ttf")
	var unique := {}
	var visible := {}
	for st in 8:
		for branch in Life.GROUPS[st].size():
			var test := Life.new()
			test.history.resize(st+1)
			test.history.fill(branch%2)
			test.history[st]=branch
			test.age=Life.AGES[st]
			test.eggs=100
			test.rebel=60
			test.gauge=70
			test.personality="모범생" if st>=4 else ""
			var candidates := {}
			for k in 30:
				if st==0:
					test.age=k%5
				test.gauge=-test.gauge
				if st>=4:
					test.personality="모범생" if k%2 else "일진"
				var id := Life.Wishes.pick(test)
				if id < 0:
					continue
				check(not test.seen.has(id),"no repeats")
				var c:Dictionary = Life.Wishes.cards[id]
				check(Life.Wishes.eligible(test,c),"relevance")
				candidates[id]=true
				visible[id]=true
				test.seen[id]=k
			check(candidates.size()>=6,"variety")
	for i in Life.Wishes.cards.size():
		var row: Dictionary = Life.Wishes.cards[i]
		check(not unique.has(row.ask),"unique prompt")
		unique[row.ask]=true
		if row.rule.begins_with("f:"):
			var earlier := Life.Wishes.cards.find_custom(func(card): return card.ask.contains(row.rule.get_slice(":",1)))
			check(earlier>=0,"valid chain")
			var mem := Life.new()
			mem.journal=[{"id":earlier,"choice":int(row.rule.get_slice(":",2)),"age":0}]
			mem.history.resize(row.stage+1)
			mem.history.fill(0)
			mem.age=maxi(2,Life.AGES[row.stage]+1)
			check(Life.Wishes.eligible(mem,row),"followup")
			mem.history.append(0)
			mem.age=Life.AGES[row.stage+1]
			check(not Life.Wishes.eligible(mem,row),"expired followup")
			visible[i]=true
		for opt in 2:
			var label: String = row.replies[opt]
			if row.cost and opt==0:
				label+="  ·  달걀 %d"%row.cost
			check(font.get_string_size(label,0,-1,12).x<=270,"width "+label)
			var test := Life.new()
			test.phase="wish"
			test.eggs=40
			test.rebel=45
			test.flipped=i%2==1
			test.wish_id=i
			test.age=Life.AGES[maxi(row.stage,0)]
			test.respond(1-opt if test.flipped else opt)
			check(test.phase=="reply" and test.eggs==40-(row.cost if opt==0 else 0),"cost")
			check(test.gauge==row.life[opt] and test.rebel==45+row.anger[opt],"effect")
			check(test.journal[0].reply==Life.Wishes.for_age(i,test.age).replies[opt],"reply")
	check(visible.size()==unique.size(),"all events eligible")
	var secret:=Life.new()
	secret.age=30
	secret.ending=7
	for value in [-1,1,-1,1]:
		secret.journal.append({"id":0,"choice":0,"life":value})
	check(secret.secret_unlocked(),"secret")

func check_economy():
	for count in [30,31,48,100]:
		check(Life.race_reward(count,0)==count and Life.race_reward(count,2)==count+12,"click bonus")
	check(Life.race_reward(29,2)==0,"no payout on loss")
	var g:=Life.new()
	g.fraction=3
	g.earn(1)
	var clone:=Life.new()
	clone.restore(g.data())
	clone.earn(1)
	check(clone.eggs==1 and clone.fraction==5,"keep tenths from previous saves")
	for st in [5,6,7]:
		for speed in [true,false]:
			var sim:=Life.new()
			sim.history.resize(st+1)
			sim.history.fill(0)
			sim.age=Life.AGES[st]
			sim.fast=speed
			sim.phase="grow"
			sim.eggs=200
			var cost:int=sim.items()[5][1]
			var actions:int=sim.target()*(Life.AGES[st+1]-sim.age)
			check(cost < actions * 0.6 * (1-Life.CHANCE[st]),"gear break even")
			check(sim.buy(5),"buy gear")
			sim.next_wish=10
			for i in 5:
				sim.act(1 if i%2 else -1,1,1)
			check(sim.eggs==200-cost+3+(12 if speed else 3),"bonus payout")
			sim.age=Life.AGES[st+1]
			if st==5:
				check(sim.price(0)==35 and sim.price(2)==70,"linked degree discount")
				sim.history[5]=1
				check(sim.price(2)==35 and sim.price(0)==70,"linked work discount")
			if st!=6:
				var old_price:=sim.price(0)
				var old_eggs:=sim.eggs
				check(sim.buy(6),"buy discount")
				sim.use_item(6)
				check(sim.eggs-sim.price(0)>old_eggs-old_price and sim.price(1)==0,"net savings")

func check_dialogue():
	var font:Font=load("res://assets/font/Galmuri11-Bold.ttf")
	for st in range(1,9):
		check(Life.ADVICE[st].size()==Life.GROUPS[st].size() and Life.PREFERENCE[st].size()==Life.GROUPS[st].size(),"dialogue coverage")
		for reply in Life.PREFERENCE[st]:
			check(font.get_string_size(reply,0,-1,12).x<=277,"preference width "+reply)
		for label in Life.ADVICE[st]+Life.DISCUSSION[st].slice(1):
			check(font.get_string_size(label,0,-1,12).x<=215,"advice width "+label)
		var sim:=Life.new()
		sim.age=Life.AGES[st]
		sim.actual=1
		if sim.age>=19:
			for plan in sim.plans():
				check(font.get_string_size(plan[1],0,-1,12).x<=274,"routine width "+plan[1])
	for age in [0,2,5,10,15,19,21,25]:
		var sim:=Life.new()
		sim.age=age
		for i in range(-1,120):
			sim.crisis=i==-1
			sim.wish_id=i
			var row:=sim.current_wish()
			for opt in 2:
				var label:String=row.replies[opt]
				if row.cost and opt==0:
					label+="  ·  달걀 %d"%row.cost
				check(font.get_string_size(label,0,-1,12).x<=270,"age width "+label)

func check_growth():
	var g := Life.new()
	g.birth(30,0)
	g.advance()
	for cmd in [1,1,1,-1]:
		g.act(cmd,1,1)
	check(g.rebel==2 and g.gauge==20,"switch reduces rebellion by 10")
	for age in [21,25,30]:
		for prev in (2 if age==21 else 4):
			g=Life.new()
			g.history.resize(Life.AGES.find(age))
			g.history.fill(0)
			g.history[-1]=prev
			g.age=age
			g.phase="choice"
			var options := g.routes()
			check(options.size()==(4 if age==25 else 2),"route count")
			check(options.any(func(idx): return g.price(idx)==0),"no dead end")
			g.eggs=200
			for idx in 4:
				if not options.has(idx):
					g.recommend(idx,1,0)
					check(g.phase=="choice","no hidden choice")
			g.recommend(options[0],0,1)
			check(g.phase=="object" and g.actual in options and g.actual!=g.proposed,"valid objection")
	g=Life.new()
	g.age=21
	g.history=[0,0,0,0,0,0,0]
	g.phase="wish"
	g.wish_id=Life.Wishes.cards.find_custom(func(c): return c.rule=="f:과외:0")
	g.journal=[{"age":15,"id":Life.Wishes.cards.find_custom(func(c): return c.ask.contains("과외시켜")),"choice":0}]
	var old_id := g.wish_id
	g.restore(g.data())
	check(g.wish_id!=old_id,"stale tutoring prompt on load")
	g.phase="grow"
	for card in Life.Wishes.cards:
		g.seen[card.id]=1
	g.open_wish()
	check(g.phase=="grow" and g.next_wish>0,"empty pool resumes growth")
	var room = load("res://scripts/room.gd").new()
	room.remember([0],"ready")
	room.remember([0],"lost")
	check(room.unlocked.is_empty(),"race failure unlocks nothing")
	room.remember([0,1],"result")
	room.remember([0,0],"end")
	check(room.unlocked.size()==3 and room.unlocked.has(11) and room.unlocked.has(10),"merge album histories")
	room.chime.free()
	room.score.pulse.free()
	room.score.free()
	room.free()
