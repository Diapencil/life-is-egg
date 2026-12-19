extends Node2D

const Life = preload("res://scripts/life.gd")
const ROOM = preload("res://assets/room.png")
const FONT = preload("res://assets/font/Galmuri11-Bold.ttf")
const SHEET = preload("res://assets/export/growth.png")
const ICONS = preload("res://assets/icons.png")
const INK := Color("513039")
const PAPER := Color("fff6dc")
const GOLD := Color("ffcb51")
const Idle = preload("res://scripts/idle.gd")
var idle := Idle.new(SHEET.get_image())
const SKY := Color("91d4ff")
const MELON := Color("ffa384")
const MINT := Color("9bdfb0")
const BROWN := Color("8e5844")
const WHITE := Color("fffdf0")
var atlas: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/export/growth.json"))
var hovered := ""
var pressed := ""
var clock := 0.0
var chime := AudioStreamPlayer.new()
var buttons := {}
var elapsed := 1.0

func beep(frequency: int) -> void:
	var wave := AudioStreamWAV.new()
	wave.mix_rate = 22050
	wave.format = AudioStreamWAV.FORMAT_8_BITS
	var data := PackedByteArray()
	for i in 3200:
		var pitch: float = frequency if i < 1600 else frequency * 1.5
		data.append(int(sin(TAU * i * pitch / 22050) * 100 * (1.0 - i / 3200.0)) & 255)
	wave.data = data
	chime.stream = wave
	chime.play()

func rect(x, y, w, h, color) -> void:
	draw_rect(Rect2(x, y, w, h), color)

func bevel(box: Rect2, color: Color, cut := 4) -> void:
	var x := box.position.x
	var y := box.position.y
	var w := box.size.x
	var h := box.size.y
	rect(x + cut, y, w - 2 * cut, h, color)
	rect(x, y + cut, w, h - 2 * cut, color)
	if cut > 2:
		rect(x + 2, y + 2, w - 4, h - 4, color)

func panel(box: Rect2, face: Color, shadow: Color, depth := 3) -> void:
	bevel(Rect2(box.position, box.size + Vector2(0, depth)), INK, 6)
	bevel(Rect2(box.position + Vector2(2, 2), box.size + Vector2(-4, depth - 4)), shadow)
	bevel(box.grow(-2), face)
	rect(box.position.x + 6, box.position.y + 2, box.size.x - 12, 2, face.lightened(0.48))

func label_at(s: String, x: int, y: int, size := 12, color := INK, stroke := 0) -> void:
	var w := FONT.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var at := Vector2(round(x - w / 2), y + size / 2)
	if stroke:
		draw_string_outline(FONT, at + Vector2(0, 2), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, stroke, INK)
		draw_string_outline(FONT, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, stroke, INK)
	draw_string(FONT, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

func icon(id: int, x: int, y: int) -> void:
	draw_texture_rect_region(ICONS, Rect2(x - 16, y - 16, 32, 32), Rect2(id * 32, 0, 32, 32))

func sparkle(x: int, y: int, k: int) -> void:
	var size := 3 + roundi(1.4 * sin(4 * clock + k))
	for i in range(-size, size + 1):
		var w := maxi(0, size - 2 * absi(i))
		rect(x - w, y + i, 2 * w + 1, 1, Color("f7ad36"))
	rect(x - 1, y - 1, 3, 3, Color("fffde2"))

func text(s: String, x: int, y: int, color := INK) -> void:
	label_at(s,x,y,12,color)

func lines(s: String, x: int, y: int, width: int, color := INK) -> void:
	var arr := []
	for p in s.split("\n"):
		var row := ""
		for word in p.split(" "):
			var nxt := word if row == "" else row+" "+word
			if FONT.get_string_size(nxt,0,-1,12).x > width:
				arr.append(row)
				row = word
			else:
				row = nxt
		arr.append(row)
	for i in arr.size():
		text(arr[i],x,y + i*16 - (arr.size()-1)*8,color)

func btn(key: String, x:int,y:int,w:int,h:int,s:String, color := PAPER, size := 12, pic := -1, enabled := true, badge := "") -> void:
	var box := Rect2(x,y,w,h)
	if enabled:
		buttons[key] = box
	else:
		color = Color("d8c6ac")
	var down := key == pressed and key == hovered
	if down:
		box.position.y += 2
	elif hovered == key:
		box.position.y -= 1
		color = color.lightened(0.16)
	var edge := color.lerp(INK,0.36)
	panel(box,color,edge,1 if down else 3)
	var c := box.get_center()
	if badge:
		bevel(Rect2(box.end.x-65,c.y-9,59,17),PAPER,2)
		text(badge,box.end.x-36,c.y-1,INK if enabled else BROWN)
		c.x -= 32
	var offset := 0
	if pic >= 0:
		if s != "":
			offset = 15
		icon(pic, c.x if s == "" else c.x - int(FONT.get_string_size(s,0,-1,size).x/2)-3, c.y)
	label_at(s,c.x+offset,c.y-1,size,INK if enabled else BROWN)

func disk(x:int,y:int,rx:int,ry:int,color:Color) -> void:
	for i in range(-ry,ry+1):
		var w := roundi(rx*sqrt(1.0 - i*i/pow(ry+0.3,2)))
		rect(x-w,y+i,w*2+1,1,color)

func star(x:int,y:int,k:int) -> void:
	for i in range(-k,k+1):
		var w := maxi(0,k-2*absi(i))
		rect(x-w,y+i,2*w+1,1,WHITE)

func child(stage:int, branch:int, x:int, base:int, zoom := 2, hop := false) -> void:
	var cell: Array = atlas[Life.GROUPS[stage][branch]]
	var id := int(cell[0])
	var lift := roundi(5*sin(PI*minf(elapsed*4,1))) if hop else 0
	var pos := Vector2(x - roundi((cell[1]+cell[3]*0.5)*zoom),base-(cell[2]+cell[4])*zoom-lift)
	disk(x,base,roundi(cell[3]*zoom*0.48)+4,zoom+1,Color("a053404d"))
	var box := Rect2(pos,Vector2.ONE*64*zoom)
	draw_texture_rect(idle.texture(id,clock,stage*10+branch),box,false)

func brand() -> void:
	label_at("금쪽이",53,21,24,GOLD,2)
	label_at("키우기",132,21,24,PAPER,2)

func speech(msg:String, y:int) -> void:
	var w := maxi(98,ceili(FONT.get_string_size(msg,0,-1,12).x/2)*2 + 24)
	var center := mini(256,319-w/2) if y<44 else 256
	var bubble := Rect2(center - w/2,y,w,28)
	bevel(bubble,INK,6)
	bevel(bubble.grow(-2),WHITE)
	for i in 7:
		rect(249+i,y+28+i,14-2*i,1,INK)
		if i<5:
			rect(251+i,y+26+i,10-2*i,2,WHITE)
	text(msg,center,y+13)

func bar(x:int,y:int,w:int,val:float,tint:Color) -> void:
	bevel(Rect2(x,y,w,8),INK,2)
	rect(x+2,y+2,w-4,4,Color("e5c59e"))
	rect(x+2,y+2,roundi(val*(w-4)),4,tint)

func coins(n:int, x:int=338, y:int=10) -> void:
	panel(Rect2(x,y,75,27),PAPER,Color("d09764"))
	icon(2,x+15,y+13)
	text(str(n),x+46,y+12)

func backdrop() -> void:
	draw_texture(ROOM,Vector2.ZERO)
	rect(0,0,512,288,Color("40203873"))

func comet(x:int,y:int,t:float,large:bool,clr:Color) -> void:
	var r := 2 if large else 1
	for i in 15:
		rect(x-(4+i)*r,y+roundi(sin(i*0.53+t)*i*r*0.23),r+1,r,clr)
	disk(x,y,6*r,5*r,Color("533464"))
	disk(x,y,6*r-1,5*r-1,clr)
	rect(x+r,y-r,r,2*r,INK)
	rect(x+3*r,y-r,r,2*r,INK)
	if large:
		rect(x-7,y+2,5,2,MELON)
		for i in 3:
			rect(x-6+i*5,y-15,3,6,GOLD)
		rect(x-6,y-11,13,4,GOLD)
		rect(x-2,y-10,4,2,MELON)

func race_field(count:int, secs:float) -> void:
	for k in 24:
		rect(0,k*12,512,12,Color("463362").lerp(Color("a26286"),k/24.0))
	for k in 70:
		var x := posmod(k*127-int(clock*(3+k%6)),512)
		var y := posmod(k*k*73+k*17,288)
		if k%7==0:
			star(x,y,2)
		else:
			rect(x,y,1+k%2,1+k%2,Color("ffb6af80"))
	var t := clock*5
	for i in 5:
		var x := 18+i*47 + int((10-secs)*22) - 14*i
		comet(x,92+i*19+int(3*sin(t*0.6+i)),t+i,false,Color("e8c2d2"))
	var radius := 36+roundi(sin(clock*3)*2)
	for pair in [[radius+7,"ffc3a629"],[radius+2,"fbb39765"],[radius,"fff3ca"],[radius-3,"fcac80"],[radius-6,"f99178"],[radius-12,"ffbf88"]]:
		disk(446,132,pair[0],pair[0],Color(pair[1]))
	disk(438,126,13,13,GOLD)
	disk(434,121,4,4,PAPER)
	star(424,111,4)
	for i in 12:
		var a := i*TAU/12+t*0.08
		disk(446+roundi(cos(a)*(radius+6)),132+roundi(sin(a)*(radius+6)),2,2,Color("ffdec1"))
	var lead := mini(400,52+int(348*count/30.0))
	comet(lead,133+roundi(3*sin(clock*4)),t*2,true,WHITE)
	if count >= 30:
		for k in 6:
			star(lead+roundi(24*cos(t+k)),132+roundi(24*sin(t+k)),3)

const END_ART := preload("res://assets/endings.png")

func ending_art(idx:int, x:int, y:int) -> void:
	panel(Rect2(x-4,y-4,120,120),WHITE,Color("c88860"))
	draw_texture_rect_region(END_ART,Rect2(x,y,112,112),Rect2(56*idx,0,56,56))
	rect(x+38,y-8,36,12,Color("f8d996ca"))
