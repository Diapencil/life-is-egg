extends SceneTree

const Life = preload("res://scripts/life.gd")
const Idle = preload("res://scripts/idle.gd")
const EXPECTED := [[0],[1,2],[3,4],[5,6],[7,9],[10,8],[11,12,17,18],[19,20,21,22],[13,16,15,14]]
const PERIODS := [1090,1680,1170,1170,1170,1170,1760,1040,320,1430,540,940,1450,1170,1170,1270,2490,1740,1100,2250,1450,1400,1210]
var failures := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		printerr("FAIL idle ", label)
		failures += 1

func _initialize() -> void:
	var sheet: Image = load("res://assets/export/growth.png").get_image()
	var atlas: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/export/growth.json"))
	check(sheet.get_size()==Vector2i(1024,1472),"sheet size")
	var count := 0
	for stage in Life.GROUPS.size():
		for branch in Life.GROUPS[stage].size():
			var key: String = Life.GROUPS[stage][branch]
			var cell: Array = atlas[key]
			var row: int = EXPECTED[stage][branch]
			check(cell[0]==row,key+" row")
			var start := 0
			for col in cell[5].size():
				var stop := int(cell[5][col])
				var rect := Rect2i(col*64,row*64,64,64)
				check(stop>start and sheet.get_region(rect).get_used_rect().has_area(),key+" pixels")
				check(Idle.frame_rect(cell,start)==rect and Idle.frame_rect(cell,stop-1)==rect,key+" timing")
				start=stop
				count+=1
			check(start==PERIODS[row] and Idle.frame_rect(cell,start)==Idle.frame_rect(cell,0),key+" loop")
	check(count==203,"frame count")
	if failures==0:
		print("PASS 23 Aseprite loops, 203 frames")
	quit(int(failures>0))
