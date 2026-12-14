extends Node
## V47: music only. All timing is driven by the Crawller combat events.
const STAGE_ONE = preload("res://audio/music/crawller_stage1.ogg")
const STAGE_TWO = preload("res://audio/music/crawller_stage2.ogg")
const LOOP_ONE := 0.45453514739229023
const LOOP_TWO := 0.3846258503401361
const SILENT_DB := -60.0

var player: AudioStreamPlayer
var stage_one: AudioStreamOggVorbis
var stage_two: AudioStreamOggVorbis
var fade: Tween
var current_stage := 0
var owns_music := false
var previous_stream: AudioStream
var previous_position := 0.0
var previous_playing := false
var mix_offset_db := 12.0
var envelope := 1.0

func _ready() -> void:
	stage_one = STAGE_ONE.duplicate() as AudioStreamOggVorbis
	stage_two = STAGE_TWO.duplicate() as AudioStreamOggVorbis
	stage_one.loop = true
	stage_two.loop = true
	stage_one.loop_offset = LOOP_ONE
	stage_two.loop_offset = LOOP_TWO
	player = AudioStreamPlayer.new()
	player.name = "BattleMusicPlayer"
	player.bus = &"Music"
	add_child(player)
	set_process(false)

func _process(_delta: float) -> void:
	# Keep the existing Music slider/mute and avoid positive net gain at high settings.
	_apply_gain()

func _apply_gain() -> void:
	if not is_instance_valid(player): return
	var bus_index := AudioServer.get_bus_index(&"Music")
	var bus_db := AudioServer.get_bus_volume_db(bus_index) if bus_index >= 0 else 0.0
	var boost := minf(mix_offset_db, -6.0 - bus_db)
	player.volume_db = boost + linear_to_db(maxf(envelope, 0.001))

func _set_envelope(value: float) -> void:
	envelope = value
	_apply_gain()

func _cancel_fade() -> void:
	if fade != null and fade.is_valid(): fade.kill()
	fade = null

func _claim_music() -> void:
	if owns_music: return
	var global_player: AudioStreamPlayer = AudioManager.music_player
	if is_instance_valid(global_player):
		previous_stream = global_player.stream
		previous_playing = global_player.playing
		previous_position = global_player.get_playback_position() if previous_playing else 0.0
		AudioManager.claim_battle(self)
		global_player.stop()
	owns_music = true

func play_stage(stage: int) -> void:
	if current_stage == stage and player.playing: return
	_claim_music()
	_cancel_fade()
	player.stop()
	current_stage = stage
	player.stream = stage_one if stage == 1 else stage_two
	_set_envelope(0.001)
	player.play()
	set_process(true)
	fade = create_tween()
	fade.tween_method(_set_envelope, 0.001, 1.0, 0.45 if stage == 1 else 0.12)

func begin_rupture() -> void:
	_claim_music()
	_fade_out(1.35)

func finish_battle() -> void:
	# Continue through the death animation, then fade into the existing false-victory pause.
	# 1.20 s death animation + 4.50 s arena pause = 5.70 s before the first tremor.
	# Fade finishes at 3.80 s after the lethal hit, leaving about 1.90 s of silence.
	_fade_out(3.80)

func _fade_out(seconds: float) -> void:
	_cancel_fade()
	current_stage = 0
	if not player.playing: return
	fade = create_tween()
	fade.tween_method(_set_envelope, envelope, 0.001, seconds)
	fade.tween_callback(_stop_player)

func _stop_player() -> void:
	if is_instance_valid(player): player.stop()
	current_stage = 0
	set_process(false)

func reset_music(restore_previous: bool = true) -> void:
	_cancel_fade()
	_stop_player()
	if owns_music and restore_previous and previous_playing and previous_stream != null:
		var global_player: AudioStreamPlayer = AudioManager.music_player
		if is_instance_valid(global_player) and not global_player.playing and global_player.stream == previous_stream:
			AudioManager.boss_owner=null
			AudioManager.score(AudioManager.region,1.2,previous_position)
	owns_music = false
	previous_stream = null
	previous_playing = false
	previous_position = 0.0
