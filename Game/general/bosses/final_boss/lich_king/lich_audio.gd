extends Node
## V52.2: original phase and projectile recordings; short fixed-pitch dash.
const STREAMS := {
	&"ritual_charge": preload("res://audio/audios/lich/lich_ritual_charge.wav"),
	&"ritual_repulsion": preload("res://audio/audios/lich/lich_ritual_repulsion.wav"),
	&"ritual_glide": preload("res://audio/audios/lich/lich_ritual_glide.wav"),
	&"ritual_eclipse_small": preload("res://audio/audios/lich/lich_ritual_eclipse_small.wav"),
	&"shield_form": preload("res://audio/audios/lich/lich_shield_form.wav"),
	&"ritual_eclipse_large": preload("res://audio/audios/lich/lich_ritual_eclipse_large.wav"),
	&"ritual_first_implosion": preload("res://audio/audios/lich/lich_ritual_first_implosion.wav"),
	&"ritual_first_blast": preload("res://audio/audios/lich/lich_ritual_first_blast.wav"),
	&"ritual_blast_charge": preload("res://audio/audios/lich/lich_ritual_blast_charge.wav"),
	&"ritual_blast": preload("res://audio/audios/lich/lich_ritual_blast.wav"),
	&"shield_drop": preload("res://audio/audios/lich/lich_shield_drop.wav"),
	&"exhausted": preload("res://audio/audios/lich/lich_exhausted.wav"),

	&"staff_charge": preload("res://audio/audios/lich/lich_staff_charge.wav"),
	&"staff_sweep": preload("res://audio/audios/lich/lich_staff_sweep.wav"),
	&"staff_hit": preload("res://audio/audios/lich/lich_staff_hit.wav"),
	&"bolt_charge": preload("res://audio/audios/lich/lich_bolt_charge.wav"),
	&"bolt_fire": preload("res://audio/audios/lich/lich_bolt_fire.wav"),
	&"bolt_impact": preload("res://audio/audios/lich/lich_bolt_impact.wav"),
	&"column_warn": preload("res://audio/audios/lich/lich_column_warn.wav"),
	&"column_eruption": preload("res://audio/audios/lich/lich_column_eruption.wav"),
	&"column_decay": preload("res://audio/audios/lich/lich_column_decay.wav"),
	&"teleport_out": preload("res://audio/audios/lich/lich_teleport_out.wav"),
	&"teleport_in": preload("res://audio/audios/lich/lich_teleport_in.wav"),
	&"contact": preload("res://audio/audios/lich/lich_contact.wav"),
	&"hurt": preload("res://audio/audios/lich/lich_hurt.wav"),
	&"armor_hit": preload("res://audio/audios/lich/lich_armor_hit.wav"),
	&"death": preload("res://audio/audios/lich/lich_death.wav"),
	&"stage2_ritual": preload("res://audio/audios/lich/lich_stage2_ritual.wav"),
	&"stage2_release": preload("res://audio/audios/lich/lich_stage2_release.wav"),
	&"stage3_chains": preload("res://audio/audios/lich/lich_stage3_chains_voice_v56.wav"),
	&"stage3_necro": preload("res://audio/audios/lich/lich_stage3_necro.wav"),
	&"stage3_vortex": preload("res://audio/audios/lich/lich_stage3_vortex.wav"),
	&"eclipse_birth": preload("res://audio/audios/lich/lich_eclipse_birth.wav"),
	&"eclipse_pull": preload("res://audio/audios/lich/lich_eclipse_pull.wav"),
	&"eclipse_implosion": preload("res://audio/audios/lich/lich_eclipse_implosion.wav"),
	&"sword_materialize": preload("res://audio/audios/lich/lich_sword_materialize.wav"),
	&"sword_fall": preload("res://audio/audios/lich/lich_sword_fall.wav"),
	&"sword_impact": preload("res://audio/audios/lich/lich_sword_impact.wav"),
	&"ruin_slash": preload("res://audio/audios/lich/lich_ruin_slash.wav"),
	&"ruin_hit": preload("res://audio/audios/lich/lich_ruin_hit.wav"),
	&"ruin_warn": preload("res://audio/audios/lich/lich_ruin_warn.wav"),
	&"legion_portal_open": preload("res://audio/audios/lich/lich_legion_portal_open.wav"),
	&"dash_charge": preload("res://audio/audios/lich/lich_dash_charge.wav"),
	&"dash_charge_short": preload("res://audio/audios/lich/lich_dash_charge_short.wav"),
	&"dash_cross": preload("res://audio/audios/lich/lich_dash_cross.wav"),
	&"dash_brake": preload("res://audio/audios/lich/lich_dash_brake.wav"),
	&"hand_portal": preload("res://audio/audios/lich/lich_hand_portal.wav"),
	&"hand_strike": preload("res://audio/audios/lich/lich_hand_strike.wav"),
	&"hand_fade": preload("res://audio/audios/lich/lich_hand_fade.wav"),
	&"bolt_swoop": preload("res://audio/audios/lich/lich_bolt_swoop.wav"),
	&"bolt_rise": preload("res://audio/audios/lich/lich_bolt_rise.wav"),
	&"bolt_surge": preload("res://audio/audios/lich/lich_bolt_surge.wav"),
	&"bolt_feint": preload("res://audio/audios/lich/lich_bolt_feint.wav"),
	&"bolt_intercept": preload("res://audio/audios/lich/lich_bolt_intercept.wav"),
	&"bolt_arc": preload("res://audio/audios/lich/lich_bolt_arc.wav"),
	&"legion_portal_close": preload("res://audio/audios/lich/lich_legion_portal_close.wav"),
	&"legion_minion": preload("res://audio/audios/lich/lich_legion_minion.wav"),
}
const VIGIL_GAIN_DB := {
	&"ritual_charge": -1.5,
	&"ritual_repulsion": -1.0,
	&"ritual_glide": -2.0,
	&"ritual_eclipse_small": 1.0,
	&"shield_form": -8.0,
	&"ritual_eclipse_large": 2.0,
	&"ritual_first_implosion": -8.0,
	&"ritual_first_blast": -0.5,
	&"ritual_blast_charge": -5.0,
	&"ritual_blast": 0.0,
	&"shield_drop": 4.0,
	&"exhausted": 5.0,
}
const GAIN_DB := {
	&"staff_charge": -2.0,
	&"staff_sweep": -2.0,
	&"staff_hit": -5.0,
	&"bolt_charge": -2.0,
	&"bolt_fire": -3.0,
	&"bolt_impact": -5.0,
	&"column_warn": -2.0,
	&"column_eruption": -2.0,
	&"column_decay": -7.0,
	&"teleport_out": -3.0,
	&"teleport_in": -3.0,
	&"contact": -6.0,
	&"hurt": -5.0,
	&"armor_hit": -6.0,
	&"death": -1.0,
	&"stage2_ritual": -1.0,
	&"stage2_release": -1.0,
	&"stage3_chains": -3.0,
	&"stage3_necro": -2.0,
	&"stage3_vortex": -1.0,
	&"eclipse_birth": -2.0,
	&"eclipse_pull": -6.0,
	&"eclipse_implosion": -1.0,
	&"sword_materialize": -2.0,
	&"sword_fall": -7.0,
	&"sword_impact": -4.0,
	&"ruin_slash": -2.0,
	&"ruin_hit": -4.0,
	&"ruin_warn": -1.0,
	&"legion_portal_open": -2.0,
	&"dash_charge": -2.0,
	&"dash_charge_short": -2.0,
	&"dash_cross": 2.0,
	&"dash_brake": -8.0,
	&"hand_portal": -2.0,
	&"hand_strike": -2.0,
	&"hand_fade": -6.0,
	&"bolt_swoop": -3.0,
	&"bolt_rise": -3.0,
	&"bolt_surge": -3.0,
	&"bolt_feint": -3.0,
	&"bolt_intercept": -3.0,
	&"bolt_arc": -3.0,
	&"legion_portal_close": -8.0,
	&"legion_minion": -10.0,
}
@export var volume_offset_db := 0.0
const MAX_VOICES := 6
var last_played: Dictionary = {}
var vigil_mix := false

func play_cue(key: StringName, world_pos: Vector2, fit_seconds: float = 0.0) -> void:
	var stream: AudioStream = STREAMS.get(key)
	if stream == null:
		return
	# V56: the embedded Infernal Chains line is arena-wide and is not
	# attenuated by distance or the simultaneous spatial voice count.
	if key == &"stage3_chains":
		_play_chains_voice(stream)
		return
	if VIGIL_GAIN_DB.has(key):
		_play_vigil_cue(key, stream)
		return
	# Coalesce simultaneous columns and bolt impacts; allow staggered attacks.
	var now_ms := Time.get_ticks_msec()
	var cooldown_ms := 65
	if key in [&"column_warn", &"column_eruption", &"column_decay"]:
		cooldown_ms = 100
	if key in [&"sword_fall", &"sword_impact", &"legion_minion", &"legion_portal_close"]:
		cooldown_ms = 110
	if vigil_mix and key in [&"column_eruption", &"column_decay", &"sword_fall", &"sword_impact", &"bolt_impact"]:
		cooldown_ms = maxi(cooldown_ms, 140)
	if now_ms - int(last_played.get(key, -10000)) < cooldown_ms:
		return
	var voices: Array[AudioStreamPlayer2D] = []
	for child in get_children():
		if child is AudioStreamPlayer2D and child.playing and not child.is_queued_for_deletion():
			voices.append(child)
	if voices.size() >= MAX_VOICES:
		# Prefer dropping quiet aftermath over a warning or a new impact.
		if key in [&"column_decay", &"hurt", &"armor_hit", &"contact", &"sword_fall", &"legion_minion", &"legion_portal_close", &"hand_fade"]:
			return
		var oldest := voices[0]
		for voice in voices:
			if voice.get_meta("cue", &"") in [&"column_decay", &"sword_fall", &"legion_minion", &"legion_portal_close", &"hand_fade"]:
				oldest = voice
				break
		oldest.stop()
		oldest.queue_free()
		voices.erase(oldest)
	last_played[key] = now_ms
	var voice := AudioStreamPlayer2D.new()
	voice.stream = stream
	voice.bus = &"SFX"
	voice.max_distance = 1600.0
	voice.attenuation = 0.4
	if key == &"death" or String(key).begins_with("stage") or key == &"eclipse_implosion":
		voice.max_distance = 2200.0
		voice.attenuation = 0.25
	voice.volume_db = float(GAIN_DB.get(key, -8.0)) + volume_offset_db - minf(4.0, float(voices.size()) * 1.0)
	if vigil_mix and key in [&"column_decay", &"sword_fall", &"sword_impact", &"bolt_impact", &"bolt_swoop", &"bolt_rise", &"bolt_surge", &"bolt_feint", &"bolt_intercept", &"bolt_arc"]:
		voice.volume_db -= 2.0
	# V52.2: dash uses the selected short recording at fixed pitch.
	if fit_seconds > 0.0 and key != &"dash_cross":
		voice.pitch_scale = clampf(stream.get_length() / fit_seconds, 0.5, 2.0)
	voice.set_meta("cue", key)
	add_child(voice)
	voice.top_level = true
	voice.global_position = world_pos
	voice.finished.connect(voice.queue_free)
	voice.play()

# Ritual cues retain the original stereo, fixed pitch and natural decay.
# They are arena-wide events, independent of the six spatial combat voices.
func _play_vigil_cue(key: StringName, stream: AudioStream) -> void:
	var voice := AudioStreamPlayer.new()
	voice.stream = stream
	voice.bus = &"SFX"
	voice.volume_db = float(VIGIL_GAIN_DB[key]) + volume_offset_db
	voice.set_meta("cue", key)
	add_child(voice)
	voice.finished.connect(voice.queue_free)
	voice.play()

func _play_chains_voice(stream: AudioStream) -> void:
	var voice := AudioStreamPlayer.new()
	voice.stream = stream
	voice.bus = &"SFX"
	voice.volume_db = -1.0 + volume_offset_db
	voice.set_meta("cue", &"stage3_chains")
	add_child(voice)
	voice.finished.connect(voice.queue_free)
	voice.play()

func move_cue(key: StringName, world_pos: Vector2) -> void:
	for child in get_children():
		if child is AudioStreamPlayer2D and child.get_meta("cue", &"") == key and not child.is_queued_for_deletion():
			child.global_position = world_pos

func stop_cue(key: StringName) -> void:
	for child in get_children():
		if child is AudioStreamPlayer2D and child.get_meta("cue", &"") == key and not child.is_queued_for_deletion():
			if key == &"dash_cross" and child.playing:
				if child.has_meta("dash_fading"):
					continue
				child.set_meta("dash_fading", true)
				var fade := child.create_tween()
				fade.tween_property(child, "volume_db", -60.0, 0.045)
				fade.tween_callback(child.queue_free)
			else:
				child.stop()
				child.queue_free()

func stop_all(keep_final_blast: bool = false) -> void:
	last_played.clear()
	for child in get_children():
		if child is AudioStreamPlayer2D or child is AudioStreamPlayer:
			if keep_final_blast and child.get_meta("cue", &"") == &"ritual_blast": continue
			child.stop()
			child.queue_free()
