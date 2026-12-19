extends SceneTree
const Music = preload("res://scripts/music.gd")
var failures := 0
var checks := 0

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL music ",label)

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var before := AudioServer.bus_count
	var music := Music.new()
	root.add_child(music)
	var bus := AudioServer.get_bus_index(music.bus_name)
	check(bus>0 and AudioServer.get_bus_effect(bus,0)==music.tone,"BGM bus")
	music.update(1,0,"ready","",0,true)
	check(music.cue==-1,"silent race")
	var last := -1
	var playing: AudioStreamPlayback
	for age in 31:
		var next := 0
		for threshold in [5,12,15,21,25]:
			next += int(age>=threshold)
		music.update(0.1,age,"choice","",0,true)
		check(music.cue==next,"age %d"%age)
		var current: AudioStreamPlayer = music.tracks[next]
		check(current.playing and current.stream.loop and current.stream.get_length()>18,"loop")
		check(current.bus==music.bus_name and current.playback_type==AudioServer.PLAYBACK_TYPE_STREAM,"bus routing")
		if last==next:
			check(current.get_stream_playback()==playing,"same cue at %d"%age)
		elif last>=0:
			check(music.tracks[last].playing and music.tracks[last].volume_linear>0 and current.volume_linear>0,"overlap")
		playing=current.get_stream_playback()
		last=next
		for state in ["choice","object","result","routine","wish","reply","store","book","help"]:
			var menu: bool = state in ["store","book","help"]
			music.update(0.6,age,"grow" if menu else state,state if menu else "",1,true)
			check(current.get_stream_playback()==playing and current.playing and not current.stream_paused,"continue "+state)
			check(is_equal_approx(music.tone.cutoff_hz,Music.CLOSED_HZ) and not AudioServer.is_bus_mute(bus),"duck "+state)
		music.update(0.5,age,"grow","",2,true)
		check(music.pulse.playing and current.get_stream_playback()==playing,"warning layer")
		check(is_equal_approx(music.tone.cutoff_hz,Music.OPEN_HZ),"open")
		check(music.tracks.filter(func(t): return t.playing).size()==1,"fade complete")
		music.update(0.5,age,"grow","",0,false)
		check(AudioServer.is_bus_mute(bus) and current.stream_paused,"mute")
		music.update(0.5,age,"grow","",0,true)
		check(not current.stream_paused and current.get_stream_playback()==playing and not music.pulse.playing,"resume")
	music.update(1,0,"ready","",0,true)
	check(music.cue==-1 and not music.tracks.any(func(t): return t.playing),"reset")
	music.update(1,23,"wish","",0,true)
	check(music.cue==4 and music.tracks[4].playing,"load at age 23")
	playing = null
	music.update(1,0,"ready","",0,true)
	await create_timer(0.35).timeout
	music.free()
	check(AudioServer.bus_count==before,"cleanup")
	print("PASS music " if failures==0 else "FAIL music ",checks," checks, ",failures," failures")
	quit(int(failures>0))
