extends Node

# Loop playback and the overlay filter have independent lifetimes.
const AGES := [0,5,12,15,21,25]
const CUES := [
	preload("res://assets/music/age_00.ogg"),
	preload("res://assets/music/age_05.ogg"),
	preload("res://assets/music/age_12.ogg"),
	preload("res://assets/music/age_15.ogg"),
	preload("res://assets/music/age_21.ogg"),
	preload("res://assets/music/age_25.ogg")
]
const FADE_SECONDS := 1.25
const LEVEL_DB := -15.5
const CLOSED_HZ := 1150.0
const OPEN_HZ := 15000.0
var tracks: Array[AudioStreamPlayer] = []
var pulse := AudioStreamPlayer.new()
var tone := AudioEffectLowPassFilter.new()
var bus_name: StringName
var cue := -1
var previous := -1
var blend := 1.0
var veil := 0.0

func _ready() -> void:
	var bus := AudioServer.bus_count
	bus_name = "Music_%d" % get_instance_id()
	AudioServer.add_bus()
	AudioServer.set_bus_name(bus,bus_name)
	AudioServer.set_bus_volume_db(bus,LEVEL_DB)
	tone.cutoff_hz = OPEN_HZ
	tone.resonance = 0.35
	AudioServer.add_bus_effect(bus,tone)
	for stream in CUES:
		var player := AudioStreamPlayer.new()
		_setup(player,stream)
		tracks.append(player)
	_setup(pulse,_heartbeat())

func _setup(player: AudioStreamPlayer, stream: AudioStream) -> void:
	# On the web, samples bypass Godot's effect bus. Mix these as streams.
	player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	player.bus = bus_name
	player.stream = stream
	player.volume_linear = 0
	add_child(player)

func _exit_tree() -> void:
	var bus := AudioServer.get_bus_index(bus_name)
	if bus > 0:
		AudioServer.remove_bus(bus)

# Add a quiet double beat at the gauge limits without replacing the age cue.
func _heartbeat() -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.mix_rate = 16000
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = 14400
	var samples := PackedByteArray()
	samples.resize(wav.loop_end*2)
	for i in 6400:
		var t := i/16000.0
		var second := t >= 0.18
		if second:
			t -= 0.18
		var thump := sin(TAU*(83*t+1.6*(1-exp(-40*t))))*minf(1,t*180)*exp(-32*t)
		samples.encode_s16(i*2,roundi(thump*(8200 if second else 13300)))
	wav.data = samples
	return wav

static func index_for_age(age: int) -> int:
	return AGES.bsearch(age,false)-1

func _switch_to(next: int) -> void:
	if previous >= 0:
		tracks[previous].stop()
	previous = cue
	cue = next
	blend = 0.0 if previous >= 0 else 1.0
	tracks[cue].volume_linear = blend
	tracks[cue].play()

func update(dt: float, age: int, phase: String, menu: String, warning: int, audible: bool) -> void:
	var bus := AudioServer.get_bus_index(bus_name)
	if phase in ["ready","lost"]:
		if cue >= 0:
			for track in tracks:
				track.stop()
			pulse.stop()
			cue = -1
			previous = -1
			veil = 0.0
		return

	var paused := not audible or menu in ["title","confirm","modes"]
	AudioServer.set_bus_mute(bus,paused)
	for player in tracks:
		if player.stream_paused != paused:
			player.stream_paused = paused
	pulse.stream_paused = paused
	if paused:
		return

	var next := index_for_age(age)
	if cue != next:
		_switch_to(next)
	if previous >= 0:
		blend = minf(1.0,blend+dt/FADE_SECONDS)
		tracks[previous].volume_linear = cos(blend*PI/2)
		tracks[cue].volume_linear = sin(blend*PI/2)
		if blend >= 1.0:
			tracks[previous].stop()
			previous = -1

	var overlay := menu != "" or phase in ["wish","reply","choice","object","result","routine","end"]
	veil = move_toward(veil,1.0 if overlay else 0.0,dt/(0.24 if overlay else 0.34))
	var amount := smoothstep(0.0,1.0,veil)
	tone.cutoff_hz = exp(lerpf(log(OPEN_HZ),log(CLOSED_HZ),amount))
	AudioServer.set_bus_volume_db(bus,LEVEL_DB-2.0*amount)

	var urgency := warning if phase not in ["end","epilogue"] else 0
	if urgency > 0 and not pulse.playing:
		pulse.play()
	pulse.pitch_scale = 1.3 if urgency==2 else 1.0
	pulse.volume_linear = move_toward(pulse.volume_linear,[0.0,0.55,1.0][urgency],dt*3.0)
	if pulse.playing and pulse.volume_linear == 0:
		pulse.stop()
