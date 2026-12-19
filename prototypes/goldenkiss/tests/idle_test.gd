extends SceneTree

const Life = preload("res://scripts/life.gd")
const Idle = preload("res://scripts/idle.gd")
const EXPECTED := [[0],[1,2],[3,4],[5,6],[7,9],[10,8],[11,12,13,14],[13,16,16,15],[15,16,13,14]]
var failures := 0
var count := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		printerr("FAIL idle ", label)
		failures += 1

func _initialize() -> void:
	var sheet: Image = load("res://assets/export/growth.png").get_image()
	var atlas: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/export/growth.json"))
	var animator := Idle.new(sheet)
	var original := sheet.get_data()
	check(sheet.get_size()==Vector2i(64*17,64),"17 cels")
	for stage in Life.GROUPS.size():
		for branch in Life.GROUPS[stage].size():
			var key: String = Life.GROUPS[stage][branch]
			var id := int(atlas[key][0])
			check(id==EXPECTED[stage][branch],key+" route")
			var ref := sheet.get_region(Rect2i(id*64,0,64,64))
			var base := ref.get_used_rect().end.y
			check(animator.render(id,Vector4i.ZERO).get_data()==ref.get_data(),key+" rest")
			var poses := {}
			var closed := false
			var separate := false
			var changed := false
			var route: int = stage*10+branch
			for step in 540:
				var state := Idle.pose(id,step/30.0,route)
				if poses.has(state):
					continue
				poses[state] = true
				closed = closed or state.y==2
				separate = separate or (state.z%4==2 and state.y==0)
				var frame := animator.render(id,state)
				check(frame.get_used_rect().end.y==base,key+" baseline")
				check(frame.get_used_rect().position.y>0,key+" top edge")
				if state.w!=0:
					var rest := state
					rest.w=0
					changed = changed or frame.get_data()!=animator.render(id,rest).get_data()
				count += 1
			check(closed and changed and poses.size()>=6,key+" blink and gesture")
			if id in [6,7,9]:
				check(separate,key+" partner timing")
			var first := animator.texture(id,0,route)
			check(first==animator.texture(id,2.83,route),key+" texture reuse")
	check(sheet.get_data()==original,"master cel untouched")
	check(animator.textures.size()==23,"one texture per route")
	print("PASS idle " if failures==0 else "FAIL idle ",count," poses, 23 routes, ",failures," failures")
	quit(int(failures>0))
