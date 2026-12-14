extends Node
## V48: one-shot arena cues, independent of Crawller music and combat audio.
## Children are released with the scene. No autoload, timers or persistent audio voices.
const STREAMS := {
	&"arena_crawller_dissolve": preload("res://audio/audios/arena_transition/arena_crawller_dissolve.wav"),
	&"arena_false_calm": preload("res://audio/audios/arena_transition/arena_false_calm.wav"),
	&"arena_awakening_rumble": preload("res://audio/audios/arena_transition/arena_awakening_rumble.wav"),
	&"arena_awakening_soft_rumble": preload("res://audio/audios/arena_transition/arena_awakening_soft_rumble.wav"),
	&"arena_ritual_transition": preload("res://audio/audios/arena_transition/arena_ritual_transition.wav"),
	&"arena_throne_eclipse": preload("res://audio/audios/arena_transition/arena_throne_eclipse.wav"),
	&"arena_throne_lotus": preload("res://audio/audios/arena_transition/arena_throne_lotus.wav"),
	&"arena_throne_mist": preload("res://audio/audios/arena_transition/arena_throne_mist.wav"),
	&"arena_spawn_rumble_tail": preload("res://audio/audios/arena_transition/arena_spawn_rumble_tail.wav"),
	&"arena_restore": preload("res://audio/audios/arena_transition/arena_restore.wav"),
	&"lich_entrance": preload("res://audio/audios/arena_transition/lich_entrance.wav"),
}
const GAIN_DB := {
	&"arena_crawller_dissolve": -12.0,
	&"arena_false_calm": -6.0,
	&"arena_awakening_rumble": 0.0,
	&"arena_awakening_soft_rumble": -6.0,
	&"arena_ritual_transition": -7.0,
	&"arena_throne_eclipse": -6.0,
	&"arena_throne_lotus": -8.0,
	&"arena_throne_mist": -7.0,
	&"arena_spawn_rumble_tail": -7.0,
	&"arena_restore": -8.0,
	&"lich_entrance": -3.0,
}

var played: Dictionary = {}

func play_cue(key: StringName) -> void:
	if played.has(key):
		return
	var stream: AudioStream = STREAMS.get(key)
	if stream == null:
		return
	played[key] = true
	var voice := AudioStreamPlayer.new()
	voice.stream = stream
	voice.bus = &"SFX"
	voice.volume_db = float(GAIN_DB.get(key, 0.0))
	add_child(voice)
	voice.finished.connect(voice.queue_free)
	voice.play()

func stop_all() -> void:
	for child in get_children():
		if child is AudioStreamPlayer:
			child.stop()
			child.queue_free()
