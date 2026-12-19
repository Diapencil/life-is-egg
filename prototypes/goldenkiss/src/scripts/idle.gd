extends RefCounted

# All coordinates are native 64 px cel coordinates. Keep the base cel immutable.
# Each row gives the two eye starts, top eyelid and the last moving torso row.
const RIG := [
	[27,33,28,38], [29,35,23,40], [29,35,23,37], [29,36,22,41],
	[29,35,22,38], [30,35,22,40], [19,24,22,31], [18,23,16,27],
	[38,43,19,42], [18,23,16,31], [33,38,25,0], [31,36,16,41],
	[20,25,17,34], [28,33,14,32], [28,33,14,26], [31,36,14,25],
	[28,33,13,34]
]
const BREATH := [2.15,2.64,2.32,3.1,2.47,2.86,3.3,3.17,1.72,3.4,2.38,3.62,3.26,3.4,3.9,3.68,3.47]
const SKIN := Color("eec39a")
const INK := Color("222034")
const PALE := Color("ffe9d4")
const PAPER := Color("cbdbfc")
var source: Image
var textures := {}
var last_pose := {}

func _init(sheet: Image) -> void:
	source = sheet

# A short half-lid on either side keeps a blink legible at low frame rates.
static func blink(time: float, seed: int) -> int:
	var t := fposmod(time, 7.7+0.13*(seed%7))
	for start in [1.35+0.17*(seed%6), 5.4+0.21*(seed%4)]:
		var delta: float = t-start
		if delta >= 0.0 and delta < 0.18:
			return 2 if delta >= 0.035 and delta < 0.145 else 1
	return 0

static func pose(id: int, time: float, route: int) -> Vector4i:
	var t := time + (route%7)*0.21
	var cycle: float = fposmod(t,BREATH[id])/BREATH[id]
	# On the inhale the shoulders lead the head by a fraction of a beat.
	var lift := 2 if cycle>0.12 and cycle<0.46 else 1 if cycle>0.055 and cycle<0.52 else 0
	var extra := 0
	if id in [6,7,9]:
		extra = blink(t+1.28,id+3)+4*int(fposmod(t+0.82,3.83)<1.33)
	var beat := fposmod(t,4.6+0.19*(route%5))
	var action := 0
	match id:
		0,2,4,5,6,7,9,12,13,15:
			action = int(beat>2.52 and beat<3.17)
		1:
			action = 1 if beat>0.7 and beat<1.35 else -1 if beat>1.75 and beat<2.3 else 0
		3,14,16:
			if beat>=1.13 and beat<1.73:
				action = 1+int((beat-1.13)*10)
		8,10:
			action = int(t*7.0)%6
		11:
			action = int(t*4.0)%9
	# Reused art gets a different gesture on each route.
	if action:
		match route:
			62: action = 10 # tighten the backpack strap
			63: action = 11 # shift the grip on the tool
			71: action = 12 if action in [2,3,5] else 13 # tap the phone
			72: action = 14 # briefcase
			73: action = 15 # check the ledger
			82: action = 16 # turn to a customer
	return Vector4i(lift,blink(t,id+route),extra,action)

func texture(id: int, time: float, route: int) -> ImageTexture:
	var key := pose(id,time,route)
	if last_pose.get(route) != key:
		var img := render(id,key)
		if textures.has(route):
			textures[route].update(img)
		else:
			textures[route] = ImageTexture.create_from_image(img)
		last_pose[route] = key
	return textures[route]

static func eyes(img: Image, left: int, right: int, y: int, lid: int, skin: Color, narrow := false) -> void:
	if lid == 0:
		return
	for x in [left,right]:
		var w := 2 if narrow and x==right else 3
		img.fill_rect(Rect2i(x,y,w,1),skin)
		if lid==2:
			img.fill_rect(Rect2i(x,y+1,w,1),INK)
		else:
			img.set_pixel(x+w-1,y+1,INK)

# Lift along a flat seam. Repeating a single row preserves the hard pixel edge
# and keeps feet, furniture and contact shadows planted.
static func lift_region(img: Image, x: int, end: int, seam: int, top := 0) -> void:
	var patch := img.get_region(Rect2i(x,top+1,end-x,seam-top))
	img.blit_rect(patch,Rect2i(Vector2i.ZERO,patch.get_size()),Vector2i(x,top))

static func glance(img: Image, rig: Array) -> void:
	for x in [rig[0],rig[1]]:
		for y in [rig[2],rig[2]+1]:
			img.set_pixel(x+1,y,img.get_pixel(x+2,y))
			img.set_pixel(x+2,y,SKIN)

static func move_patch(img: Image, box: Rect2i, offset: Vector2i) -> void:
	var patch := img.get_region(box)
	img.fill_rect(box,Color.TRANSPARENT)
	img.blit_rect(patch,Rect2i(Vector2i.ZERO,box.size),box.position+offset)

func render(id: int, state: Vector4i) -> Image:
	var img := source.get_region(Rect2i(id*64,0,64,64))
	if state == Vector4i.ZERO:
		return img
	var rig: Array = RIG[id]
	eyes(img,rig[0],rig[1],rig[2],state.y,Color("e9c5a3") if id==12 else SKIN,id==3)
	var action := state.w
	match id:
		0: # A little pout.
			if action:
				img.fill_rect(Rect2i(31,31,3,2),SKIN)
				img.fill_rect(Rect2i(32,31,1,2),Color("8f563b"))
		1: # Lollipop pivots at the wrist.
			if action:
				move_patch(img,Rect2i(43,25,11,11),Vector2i(action,0))
				img.set_pixel(46+action,36,Color("45283c"))
		2: # Resting foot rolls the ball one pixel, keeping its bottom fixed.
			if action:
				move_patch(img,Rect2i(34,45,10,9),Vector2i.RIGHT)
				img.set_pixel(36,45,Color("595652"))
		3: # Window glint on the glasses.
			if action and state.y==0:
				var x := 29+(action-1)%3 if action<=3 else 36+(action-4)%3
				if x!=31 and x!=37 and x!=38:
					img.set_pixel(x,22,Color.WHITE)
		4: # Extend the fist, leaving the shoulder and belt in place.
			if action:
				var sleeve := img.get_region(Rect2i(42,27,7,10))
				img.blit_rect(sleeve,Rect2i(0,0,7,10),Vector2i(43,27))
		5:
			if action:
				move_patch(img,Rect2i(43,27,5,4),Vector2i.UP)
				img.set_pixel(45,30,Color("8f563b"))
		6:
			if action and not state.y:
				glance(img,rig)
			if state.z%4==2:
				for x in [45,49]:
					img.set_pixel(x,11,Color("e9c5a3"))
					img.set_pixel(x-1,12,INK)
			if state.z>=4:
				lift_region(img,31,57,26)
		7:
			if state.z%4==2:
				img.set_pixel(41,16,PALE)
				img.set_pixel(40,17,INK)
				img.set_pixel(41,17,INK)
			if action:
				img.set_pixel(25,39,PAPER)
				img.set_pixel(26,39,INK)
				img.set_pixel(27,40,Color("9badb7"))
			if state.z>=4:
				lift_region(img,27,43,26)
		8: # A tiny trail of exhaust behind the scooter.
			move_patch(img,Rect2i(12,49,5,6),Vector2i(-action,-action/2))
			if action>=3:
				img.set_pixel(16,54,Color("847e87"))
		9:
			eyes(img,41,45,16,state.z%4,PALE)
			if action:
				img.set_pixel(17,18,Color("d95763"))
				img.set_pixel(24,18,Color("d95763"))
			if state.z>=4:
				lift_region(img,32,54,31)
		10:
			study(img,action,state.x)
		11:
			if action in [1,2,3,4]:
				img.set_pixel(42+action%2,39-action,Color.WHITE)
		12:
			if action:
				# A small adjustment of the saluting elbow, fingertips fixed.
				var arm := img.get_region(Rect2i(32,25,6,8))
				img.fill_rect(Rect2i(32,25,6,8),Color.TRANSPARENT)
				img.blit_rect(arm,Rect2i(0,0,6,8),Vector2i(33,25))
		13:
			if action==10:
				lift_region(img,24,27,31,26)
			elif action==16 and not state.y:
				glance(img,rig)
			elif action:
				img.fill_rect(Rect2i(44,45,1,3),Color("a8dae5"))
		14:
			if action==11:
				lift_region(img,43,49,34,29)
			elif action:
				img.set_pixel(26+action,6,Color("eec39a"))
				img.set_pixel(27+action,7,Color("eec39a"))
		15:
			if action==15:
				lift_region(img,28,41,46,34)
			elif action:
				move_patch(img,Rect2i(46,28,10,7),Vector2i.UP)
		16:
			if action==14:
				lift_region(img,16,29,47,36)
				img.fill_rect(Rect2i(16,47,13,1),Color.TRANSPARENT)
				img.fill_rect(Rect2i(24,47,5,1),Color("696a6a"))
			elif action==12 or action==13:
				img.fill_rect(Rect2i(33,27,4,1),PAPER)
				if action==12:
					img.fill_rect(Rect2i(33,27,2,1),SKIN)
					img.set_pixel(35,27,Color("8f563b"))
			elif action:
				img.fill_rect(Rect2i(33,27,4,1),PAPER if action in [2,3,4] else Color("9badb7"))
	if state.x and id!=10:
		var end := 31 if id==6 else 32 if id==9 else 27 if id==7 else 64
		var top := 0
		if state.x==1 and id!=8:
			top = [35,30,30,29,29,29,29,24,0,24,0,24,24,22,21,21,21][id]
		lift_region(img,0,end,rig[3],top)
	return img

static func study(img: Image, step: int, nod: int) -> void:
	# Vary only the tips, leaving the student and the headband intact.
	for i in 3:
		var x: int = [18,28,44][i]
		var width: int = [10,16,12][i]
		var offset: int = [0,-1,0,1,0,1][(step+2*i)%6]
		if offset<0:
			lift_region(img,x,x+width,11)
		elif offset>0:
			var patch := img.get_region(Rect2i(x,1,width,11))
			img.blit_rect(patch,Rect2i(0,0,width,11),Vector2i(x,2))
	if nod==2:
		img.set_pixel(35,36,Color("f8f7eb"))
		img.set_pixel(36,36,INK)
		img.set_pixel(37,37,Color("9badb7"))
