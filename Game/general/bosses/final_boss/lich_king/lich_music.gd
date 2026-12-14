extends Node
## V54: scene-local music director. Gameplay events are authoritative, no gameplay timers changed.
const TRACKS := [
	preload("res://audio/music/lich/stage1.wav"),
	preload("res://audio/music/lich/stage2.wav"),
	preload("res://audio/music/lich/stage3.wav"),
	preload("res://audio/music/lich/vigil_ritual.wav"),
	preload("res://audio/music/lich/vigil_combat.wav"),
	preload("res://audio/music/lich/ashes_of_a_king.wav"),
]
# Sample-accurate loops prepared in the original stereo PCM recordings.
const LOOP_SECONDS := [14.626757369614513, 13.229931972789116, 12.391836734693877]
const BOOST_DB := [14.0, 14.8, 15.6, 14.0, 17.0, 14.0]
const NET_CEILING_DB := [-9.0, -8.5, -8.0, -10.0, -7.5, -12.0]
const SILENT := 0.0001
var players: Array[AudioStreamPlayer] = []
var envelopes: Array[float] = [0.0, 0.0]
var from_gain: Array[float] = [0.0, 0.0]
var to_gain: Array[float] = [0.0, 0.0]
var elapsed_fade: Array[float] = [0.0, 0.0]
var fade_duration: Array[float] = [0.0, 0.0]
var track_ids: Array[int] = [-1, -1]
var streams: Array[AudioStreamWAV] = []
var current_track := -1
var active_slot := -1
var owns_music := false
var previous_stream: AudioStream
var previous_playing := false
var previous_position := 0.0
var duck_left := 0.0
var duck_duration := 0.0
var duck_amount_db := 0.0
var last_event := "idle"

func _ready() -> void:
	for i in range(TRACKS.size()):
		var stream := TRACKS[i].duplicate() as AudioStreamWAV
		if i < 3:
			stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
			stream.loop_begin = roundi(float(LOOP_SECONDS[i]) * stream.mix_rate)
			stream.loop_end = roundi(stream.get_length() * stream.mix_rate)
		else:
			stream.loop_mode = AudioStreamWAV.LOOP_DISABLED
		streams.append(stream)
	for i in range(2):
		var player := AudioStreamPlayer.new()
		player.name = "MusicA" if i == 0 else "MusicB"
		player.bus = &"Music"
		player.volume_db = -80.0
		add_child(player)
		players.append(player)

func _claim() -> void:
	if owns_music: return
	var global_player := AudioManager.music_player
	if is_instance_valid(global_player):
		previous_stream = global_player.stream
		previous_playing = global_player.playing
		previous_position = global_player.get_playback_position() if previous_playing else 0.0
		global_player.stop()
	owns_music = true

func _fade(slot: int, goal: float, seconds: float) -> void:
	if slot < 0: return
	from_gain[slot] = envelopes[slot]
	to_gain[slot] = goal
	elapsed_fade[slot] = 0.0
	fade_duration[slot] = maxf(0.001, seconds)

func _switch(track: int, fade_in: float, fade_out: float) -> void:
	if players.size() != 2: return
	if track == current_track and active_slot >= 0 and players[active_slot].playing: return
	_claim()
	var old := active_slot
	var slot := 0 if old != 0 else 1
	# Only two voices; abandon any earlier nearly-silent crossfade safely.
	players[slot].stop()
	envelopes[slot] = SILENT
	track_ids[slot] = track
	players[slot].stream = streams[track]
	players[slot].volume_db = -80.0
	players[slot].play()
	_fade(slot, 1.0, fade_in)
	if old >= 0: _fade(old, 0.0, fade_out)
	active_slot = slot
	current_track = track

func start_stage(stage: int) -> void:
	if stage < 1 or stage > 3: return
	last_event = "stage_%d" % stage
	_switch(stage - 1, 0.70 if stage == 1 else 0.50, 0.55)

func begin_transformation() -> void:
	# The approved transformation SFX come forward before the new theme enters.
	last_event = "transformation"
	if active_slot >= 0: _fade(active_slot, 0.0, 0.85)
	current_track = -1

func false_victory() -> void:
	last_event = "false_victory"
	for i in range(players.size()): _fade(i, 0.0, 0.42)
	current_track = -1
	duck_left = 0.0

func begin_vigil() -> void:
	last_event = "vigil_ritual"
	_switch(3, 0.25, 0.35)

func first_blast() -> void:
	last_event = "vigil_combat"
	_switch(4, 0.18, 0.65)
	_duck(8.0, 0.78)

func final_blast() -> void:
	last_event = "vigil_final_blast"
	# Let the strong red impact cut through while the aligned musical climax continues.
	_duck(10.0, 1.15)

func begin_elegy() -> void:
	last_event = "elegy"
	duck_left = 0.0
	_switch(5, 1.0, 0.80)

func _duck(amount: float, seconds: float) -> void:
	duck_amount_db = amount
	duck_duration = seconds
	duck_left = seconds

func _process(delta: float) -> void:
	if players.size() != 2: return
	if SceneManager.is_transitioning or SaveManager.is_loading:
		if owns_music: reset_music(false)
		return
	var duck_db := 0.0
	if duck_left > 0.0:
		duck_db = duck_amount_db * smoothstep(0.0, 1.0, duck_left / maxf(0.001, duck_duration * 0.75))
		duck_left = maxf(0.0, duck_left - delta)
	var bus_index := AudioServer.get_bus_index(&"Music")
	var bus_db := AudioServer.get_bus_volume_db(bus_index) if bus_index >= 0 else 0.0
	for i in range(2):
		if track_ids[i] < 0: continue
		if fade_duration[i] > 0.0:
			elapsed_fade[i] = minf(fade_duration[i], elapsed_fade[i] + delta)
			var f := elapsed_fade[i] / fade_duration[i]
			# Equal-power interpolation is smoother for a musical crossfade.
			envelopes[i] = sqrt(lerpf(from_gain[i] * from_gain[i], to_gain[i] * to_gain[i], f))
			if f >= 1.0:
				fade_duration[i] = 0.0
				if to_gain[i] <= 0.0:
					players[i].stop()
					track_ids[i] = -1
					continue
		if not players[i].playing:
			track_ids[i] = -1
			continue
		var track := track_ids[i]
		var boost := minf(float(BOOST_DB[track]), float(NET_CEILING_DB[track]) - bus_db)
		players[i].volume_db = boost + linear_to_db(maxf(SILENT, envelopes[i])) - duck_db

func reset_music(restore_previous: bool = true) -> void:
	for i in range(players.size()):
		players[i].stop()
		track_ids[i] = -1
		envelopes[i] = 0.0
		fade_duration[i] = 0.0
	current_track = -1
	active_slot = -1
	duck_left = 0.0
	last_event = "idle"
	if owns_music and restore_previous and previous_playing and previous_stream != null:
		var global_player := AudioManager.music_player
		if is_instance_valid(global_player) and not global_player.playing and global_player.stream == previous_stream:
			global_player.play(previous_position)
	owns_music = false
	previous_stream = null
	previous_playing = false
	previous_position = 0.0
