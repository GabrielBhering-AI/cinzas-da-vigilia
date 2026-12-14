extends Node2D
## V47: stronger cinematic transformation mix; local audio lifecycle, all combat times remain owned by crawller.gd.
## All voices are children of the boss: scene unload, reset and death cannot leak loops.
const STREAMS := {
	&"intro_roar": preload("res://audio/audios/crawller/crawller_intro_roar.wav"),
	&"idle_breath": preload("res://audio/audios/crawller/crawller_idle_breath.wav"),
	&"takeoff": preload("res://audio/audios/crawller/crawller_takeoff.wav"),
	&"flight_loop": preload("res://audio/audios/crawller/crawller_flight_loop.wav"),
	&"dive_charge": preload("res://audio/audios/crawller/crawller_dive_charge.wav"),
	&"dive_slash": preload("res://audio/audios/crawller/crawller_dive_slash.wav"),
	&"dive_end": preload("res://audio/audios/crawller/crawller_dive_end.wav"),
	&"land": preload("res://audio/audios/crawller/crawller_land.wav"),
	&"bolt_charge": preload("res://audio/audios/crawller/crawller_bolt_charge.wav"),
	&"bolt_fire": preload("res://audio/audios/crawller/crawller_bolt_fire.wav"),
	&"bolt_travel": preload("res://audio/audios/crawller/crawller_bolt_travel.wav"),
	&"bolt_hit": preload("res://audio/audios/crawller/crawller_bolt_hit.wav"),
	&"slam_charge": preload("res://audio/audios/crawller/crawller_slam_charge.wav"),
	&"slam_charge_phase2": preload("res://audio/audios/crawller/crawller_slam_charge_phase2.wav"),
	&"slam_impact": preload("res://audio/audios/crawller/crawller_slam_impact.wav"),
	&"wave_release": preload("res://audio/audios/crawller/crawller_wave_release.wav"),
	&"wave_release_phase2": preload("res://audio/audios/crawller/crawller_wave_release_phase2.wav"),
	&"wave_travel": preload("res://audio/audios/crawller/crawller_wave_travel.wav"),
	&"wave_full_travel": preload("res://audio/audios/crawller/crawller_wave_full_travel.wav"),
	&"teleport_out": preload("res://audio/audios/crawller/crawller_teleport_out.wav"),
	&"teleport_in": preload("res://audio/audios/crawller/crawller_teleport_in.wav"),
	&"explosion_charge": preload("res://audio/audios/crawller/crawller_explosion_charge.wav"),
	&"explosion_burst": preload("res://audio/audios/crawller/crawller_explosion_burst.wav"),
	&"contact": preload("res://audio/audios/crawller/crawller_contact.wav"),
	&"hurt": preload("res://audio/audios/crawller/crawller_hurt.wav"),
	&"armor_hit": preload("res://audio/audios/crawller/crawller_armor_hit.wav"),
	&"enrage": preload("res://audio/audios/crawller/crawller_enrage.wav"),
	&"rupture_lift": preload("res://audio/audios/crawller/crawller_rupture_lift.wav"),
	&"rupture_thunder": preload("res://audio/audios/crawller/crawller_rupture_thunder.wav"),
	&"rupture_wings": preload("res://audio/audios/crawller/crawller_rupture_wings.wav"),
	&"rupture_burst": preload("res://audio/audios/crawller/crawller_rupture_burst.wav"),
	&"rupture_descent": preload("res://audio/audios/crawller/crawller_rupture_descent.wav"),
	&"rupture_land": preload("res://audio/audios/crawller/crawller_rupture_land.wav"),
	&"corruption_loop": preload("res://audio/audios/crawller/crawller_corruption_loop.wav"),
	&"bolt_second_tell": preload("res://audio/audios/crawller/crawller_bolt_second_tell.wav"),
	&"death": preload("res://audio/audios/crawller/crawller_death.wav"),
	&"slam_charge_phase2_alt01": preload("res://audio/audios/crawller/crawller_slam_charge_phase2_alt01.wav"),
}
const GAIN := {
	&"intro_roar": -3.0,
	&"idle_breath": -7.0,
	&"takeoff": -5.0,
	&"flight_loop": -8.0,
	&"dive_charge": -4.0,
	&"dive_slash": -4.0,
	&"dive_end": -5.0,
	&"land": -6.0,
	&"bolt_charge": -4.0,
	&"bolt_fire": -3.0,
	&"bolt_travel": -12.0,
	&"bolt_hit": -5.0,
	&"slam_charge": -4.0,
	&"slam_charge_phase2": -3.0,
	&"slam_impact": -2.0,
	&"wave_release": -3.0,
	&"wave_release_phase2": -2.0,
	&"wave_travel": -8.0,
	&"wave_full_travel": -5.0,
	&"teleport_out": -4.0,
	&"teleport_in": -5.0,
	&"explosion_charge": -4.0,
	&"explosion_burst": -2.0,
	&"contact": -5.0,
	&"hurt": -6.0,
	&"armor_hit": -7.0,
	&"enrage": 0.0,
	&"rupture_lift": 1.0,
	&"rupture_thunder": 0.0,
	&"rupture_wings": -1.0,
	&"rupture_burst": 1.0,
	&"rupture_descent": 0.0,
	&"rupture_land": 1.0,
	&"corruption_loop": -10.0,
	&"bolt_second_tell": -5.0,
	&"death": -2.0,
	&"slam_charge_phase2_alt01": -3.0,
}

var loops: Dictionary = {}
var loop_streams: Dictionary = {}
var last_bolt_hit_ms := -1000

func play_cue(key: StringName, world_pos: Vector2, fit_seconds: float = 0.0, pitch: float = 1.0, gain_offset: float = 0.0) -> void:
	# A volley may hit the floor on the same frame: avoid stacking identical transients.
	if key == &"bolt_hit":
		var now_ms := Time.get_ticks_msec()
		if now_ms - last_bolt_hit_ms < 55: return
		last_bolt_hit_ms = now_ms
	var stream: AudioStream = STREAMS.get(key)
	if stream == null:
		return
	var voice := AudioStreamPlayer2D.new()
	voice.stream = stream
	voice.bus = &"SFX"
	voice.max_distance = 1400.0
	voice.attenuation = 0.5
	# The phase transition is a cinematic beat: keep its weight across the arena.
	if key == &"enrage" or String(key).begins_with("rupture_"):
		voice.max_distance = 2200.0
		voice.attenuation = 0.25
	voice.volume_db = float(GAIN.get(key, -12.0)) + gain_offset
	voice.pitch_scale = clampf(stream.get_length() / fit_seconds if fit_seconds > 0.0 else pitch, 0.5, 2.0)
	add_child(voice)
	voice.top_level = true
	voice.global_position = world_pos
	voice.finished.connect(voice.queue_free)
	voice.play()

func set_loop(slot: StringName, key: StringName, world_pos: Vector2) -> void:
	if key == &"":
		stop_loop(slot)
		return
	var existing: AudioStreamPlayer2D = loops.get(slot)
	if is_instance_valid(existing) and existing.get_meta("cue") == key:
		existing.global_position = world_pos
		return
	stop_loop(slot)
	var source: AudioStreamWAV = STREAMS.get(key)
	if source == null:
		return
	if not loop_streams.has(key):
		var stream := source.duplicate() as AudioStreamWAV
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = roundi(stream.get_length() * stream.mix_rate)
		loop_streams[key] = stream
	var voice := AudioStreamPlayer2D.new()
	voice.stream = loop_streams[key]
	voice.bus = &"SFX"
	voice.max_distance = 1400.0
	voice.attenuation = 0.5
	voice.volume_db = float(GAIN.get(key, -20.0))
	voice.set_meta("cue", key)
	add_child(voice)
	voice.top_level = true
	voice.global_position = world_pos
	loops[slot] = voice
	voice.play()

func stop_loop(slot: StringName) -> void:
	var voice: AudioStreamPlayer2D = loops.get(slot)
	if is_instance_valid(voice):
		voice.stop()
		voice.queue_free()
	loops.erase(slot)

func stop_all() -> void:
	last_bolt_hit_ms = -1000
	loops.clear()
	for child in get_children():
		if child is AudioStreamPlayer2D:
			child.stop()
			child.queue_free()
