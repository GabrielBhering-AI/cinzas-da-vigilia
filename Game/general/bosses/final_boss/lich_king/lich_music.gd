extends Node
## V55: overlapping musical phrases and event-driven Last Vigil cues.
## The three approved loop recordings and the elegy are unchanged.
const TRACKS := [
	preload("res://audio/music/lich/stage1.wav"),
	preload("res://audio/music/lich/stage2.wav"),
	preload("res://audio/music/lich/stage3.wav"),
	preload("res://audio/music/lich/vigil_ritual.wav"),
	preload("res://audio/music/lich/vigil_combat.wav"),
	preload("res://audio/music/lich/ashes_of_a_king.wav"),
	preload("res://audio/music/lich/vigil_breath.wav"),
	preload("res://audio/music/lich/vigil_eclipse.wav"),
]
const LOOP_SECONDS := [14.626757369614513, 13.229931972789116, 12.391836734693877]
const BOOST_DB := [14.0, 14.8, 15.6, 14.0, 17.0, 14.0, 17.0, 17.0]
const NET_CEILING_DB := [-9.0, -8.5, -8.0, -10.0, -7.5, -12.0, -8.0, -7.5]
const SILENT := 0.0001
const VOICE_COUNT := 4
const PHASE_CROSSFADE := 2.35
const FALSE_VICTORY_FADE := 1.35
var players: Array[AudioStreamPlayer] = []
var envelopes: Array[float] = []
var from_gain: Array[float] = []
var to_gain: Array[float] = []
var elapsed_fade: Array[float] = []
var fade_duration: Array[float] = []
var track_ids: Array[int] = []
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
	for i in range(VOICE_COUNT):
		var player := AudioStreamPlayer.new()
		player.name = "LichMusicVoice%d" % i
		player.bus = &"Music"
		player.volume_db = -80.0
		add_child(player)
		players.append(player)
		envelopes.append(0.0)
		from_gain.append(0.0)
		to_gain.append(0.0)
		elapsed_fade.append(0.0)
		fade_duration.append(0.0)
		track_ids.append(-1)

func _claim() -> void:
	if owns_music: return
	var global_player: AudioStreamPlayer = AudioManager.music_player
	if is_instance_valid(global_player):
		previous_stream = global_player.stream
		previous_playing = global_player.playing
		previous_position = global_player.get_playback_position() if previous_playing else 0.0
		# The Crawller/arena controller has already handled its own ending.
		AudioManager.claim_battle(self)
		global_player.stop()
	owns_music = true

func _fade(slot: int, goal: float, seconds: float) -> void:
	if slot < 0 or slot >= players.size() or track_ids[slot] < 0: return
	from_gain[slot] = envelopes[slot]
	to_gain[slot] = goal
	elapsed_fade[slot] = 0.0
	fade_duration[slot] = maxf(0.001, seconds)

func _free_voice() -> int:
	for i in range(players.size()):
		if track_ids[i] < 0 or not players[i].playing:
			return i
	# Normally unreachable: stage changes last longer than a crossfade.
	# If events are artificially advanced, recycle the quietest *old* voice.
	var quietest := -1
	for i in range(players.size()):
		if i == active_slot: continue
		if quietest < 0 or envelopes[i] < envelopes[quietest]: quietest = i
	return quietest

func _switch(track: int, fade_in: float, fade_out: float) -> void:
	if players.size() != VOICE_COUNT or track < 0 or track >= streams.size(): return
	if track == current_track and active_slot >= 0 and players[active_slot].playing: return
	_claim()
	var slot := _free_voice()
	if slot < 0: return
	# Start the incoming voice before requesting fades. Never stop the foreground
	# theme in order to make space for a new one.
	players[slot].stop()
	envelopes[slot] = SILENT
	track_ids[slot] = track
	players[slot].stream = streams[track]
	players[slot].volume_db = -80.0
	players[slot].play()
	_fade(slot, 1.0, fade_in)
	for i in range(players.size()):
		if i != slot and track_ids[i] >= 0 and players[i].playing:
			_fade(i, 0.0, fade_out)
	active_slot = slot
	current_track = track

func start_stage(stage: int) -> void:
	if stage < 1 or stage > 3: return
	last_event = "stage_%d" % stage
	var fade_time := 1.1 if stage == 1 else PHASE_CROSSFADE
	_switch(stage - 1, fade_time, PHASE_CROSSFADE)

func begin_transformation() -> void:
	# Leave the preceding phrase audible underneath the transformation SFX.
	# The actual release/vortex event starts the crossfade to the next phase.
	last_event = "transformation"
	if active_slot >= 0: _fade(active_slot, 0.72, 1.15)

func false_victory() -> void:
	# Intentional short silence, but now reached with a musical fade rather
	# than the previous abrupt .42s cutoff.
	last_event = "false_victory"
	for i in range(players.size()): _fade(i, 0.0, FALSE_VICTORY_FADE)
	current_track = -1
	duck_left = 0.0

func begin_vigil() -> void:
	last_event = "vigil_ritual"
	_switch(3, 0.75, 0.75)

func first_blast() -> void:
	last_event = "vigil_combat"
	_switch(4, 0.85, 1.10)
	_duck(8.0, 0.78)

func begin_reposition() -> void:
	# A real half-tempo, pitch-preserving excerpt of the approved Version D.
	# Its outgoing/incoming tails overlap at the end of the sword volley.
	last_event = "vigil_breath"
	_switch(6, 0.52, 0.60)

func begin_final_eclipse() -> void:
	# Restore the original tempo and full orchestration at the exact eclipse cue.
	# The next strong orchestral accent is 3 seconds into this recording.
	last_event = "vigil_eclipse"
	_switch(7, 0.40, 0.58)

func final_blast() -> void:
	last_event = "vigil_final_blast"
	_duck(10.0, 1.15)

func begin_elegy() -> void:
	last_event = "elegy"
	duck_left = 0.0
	# V56: the dedicated eclipse recording keeps its original climax, then
	# decays into a dark cathedral tail. Let the tail resolve under the elegy.
	# No other transition or loop is changed.
	_switch(5, 2.8, 4.6)

func _duck(amount: float, seconds: float) -> void:
	duck_amount_db = amount
	duck_duration = seconds
	duck_left = seconds

func _process(delta: float) -> void:
	if players.size() != VOICE_COUNT: return
	if SceneManager.is_transitioning or SaveManager.is_loading:
		if owns_music: reset_music(false)
		return
	var duck_db := 0.0
	if duck_left > 0.0:
		# Small attack ramp, then natural release; no instantaneous gain step.
		var attack := smoothstep(0.0, 0.07, duck_duration - duck_left)
		var release := smoothstep(0.0, 1.0, duck_left / maxf(0.001, duck_duration * 0.75))
		duck_db = duck_amount_db * attack * release
		duck_left = maxf(0.0, duck_left - delta)
	var bus_index := AudioServer.get_bus_index(&"Music")
	var bus_db := AudioServer.get_bus_volume_db(bus_index) if bus_index >= 0 else 0.0
	for i in range(players.size()):
		if track_ids[i] < 0: continue
		if fade_duration[i] > 0.0:
			elapsed_fade[i] = minf(fade_duration[i], elapsed_fade[i] + delta)
			var f := smoothstep(0.0, 1.0, elapsed_fade[i] / fade_duration[i])
			# Smooth equal-power fade, including a soft landing at both endpoints.
			envelopes[i] = sqrt(lerpf(from_gain[i] * from_gain[i], to_gain[i] * to_gain[i], f))
			if elapsed_fade[i] >= fade_duration[i]:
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
		from_gain[i] = 0.0
		to_gain[i] = 0.0
		fade_duration[i] = 0.0
		elapsed_fade[i] = 0.0
	current_track = -1
	active_slot = -1
	duck_left = 0.0
	last_event = "idle"
	if owns_music and restore_previous and previous_playing and previous_stream != null:
		var global_player: AudioStreamPlayer = AudioManager.music_player
		if is_instance_valid(global_player) and not global_player.playing and global_player.stream == previous_stream:
			AudioManager.boss_owner=null
			AudioManager.score(AudioManager.region,1.2,previous_position)
	owns_music = false
	previous_stream = null
	previous_playing = false
	previous_position = 0.0

func fade_elegy():
	if current_track==5:_fade(active_slot,0.,2.6)
