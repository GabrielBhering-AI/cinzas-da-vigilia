extends Node
## V56 integration regression, use F6 or run this scene in a headless Godot 4.x.
## Uses the real boss, real audio streams and existing V53.2 combat scene.
var failed := 0
var death_finished := false

func check(ok: bool, message: String) -> void:
	if ok:
		print("PASS V56: ", message)
	else:
		failed += 1
		push_error("FAIL V56: " + message)

func _ready() -> void:
	call_deferred("run")

func run() -> void:
	var level = load("res://lich_king_test.tscn").instantiate()
	add_child(level)
	var boss = null
	var player: Player = null
	for i in range(180):
		await get_tree().process_frame
		boss = level.get_node_or_null("LichKing")
		player = get_tree().get_first_node_in_group("Player") as Player
		if is_instance_valid(boss) and is_instance_valid(player): break
	if not is_instance_valid(boss) or not is_instance_valid(player):
		check(false, "Lich / Player spawn")
		get_tree().quit(failed)
		return
	# Manual advancement of real boss hooks permits fast regression without changing game data.
	boss.set_physics_process(false)
	player.set_physics_process(false)
	player.set_process(false)
	boss.target = player
	boss.active = true
	boss._lock_player(false)
	var music = boss.battle_music
	music.reset_music()
	for i in range(3):
		var stream: AudioStreamWAV = music.streams[i]
		check(stream.loop_mode == AudioStreamWAV.LOOP_FORWARD and stream.loop_begin > 0 and stream.loop_end > stream.loop_begin, "valid sample loop phase " + str(i+1))
	for i in range(3,8):
		check(music.streams[i].loop_mode == AudioStreamWAV.LOOP_DISABLED, "non-looping cinematic cue " + str(i))
	music.start_stage(1)
	check(music.current_track == 0 and music.owns_music, "phase 1 claims music bus")
	# Wait for a real fade-in, then seek to the end and test actual audio loop.
	await get_tree().create_timer(1.2).timeout
	var voice: AudioStreamPlayer = music.players[music.active_slot]
	check(voice.playing, "phase 1 playback")
	voice.seek(voice.stream.get_length()-0.12)
	await get_tree().create_timer(0.55).timeout
	check(voice.playing and voice.get_playback_position() < voice.stream.get_length()-1.0, "actual phase 1 loop wrap")
	boss.hp = boss.max_hp * boss.STAGE_2_THRESHOLD
	boss._enter_stage(2)
	check(music.last_event == "transformation", "phase 2 begins gradual music reduction")
	await get_tree().create_timer(1.20).timeout
	check(voice.playing and music.envelopes[music.active_slot] > 0.65, "phase 1 still audible at phase 2 release")
	boss.state_time = 1.25
	boss._phase_change_tick(1.0/60.0)
	check(music.current_track == 1 and voice.playing, "phase 2 enters while phase 1 continues")
	await get_tree().create_timer(0.95).timeout
	check(voice.playing and music.players[music.active_slot].playing, "real simultaneous crossfade")
	await get_tree().create_timer(1.55).timeout
	check(not voice.playing, "old voice stops only after crossfade")
	var phase2_voice: AudioStreamPlayer = music.players[music.active_slot]
	boss.hp = boss.max_hp * boss.STAGE_3_THRESHOLD
	boss._enter_stage(3)
	await get_tree().create_timer(2.10).timeout
	check(phase2_voice.playing, "phase 2 still playing before vortex")
	boss.state_time = 2.15
	boss._phase_change_tick(1.0/60.0)
	check(music.current_track == 2 and phase2_voice.playing, "phase 3 overlaps phase 2")
	await get_tree().create_timer(2.5).timeout
	boss._begin_false_victory()
	check(is_equal_approx(boss.FALSE_VICTORY_DURATION, 5.5), "false victory now lasts 5.5 seconds")
	await get_tree().create_timer(0.65).timeout
	check(music.players[music.active_slot].playing, "false victory has a gradual fade")
	await get_tree().create_timer(0.85).timeout
	var any_playing := false
	for p in music.players:
		if p.playing: any_playing = true
	check(music.current_track == -1 and not any_playing, "brief intentional silence during false victory")
	boss.state_time = boss.FALSE_VICTORY_DURATION - 0.1
	boss._physics_process(1.0/60.0)
	check(boss.state == "false_victory" and not boss.ultimate_started, "no ritual before extended false defeat ends")
	boss.state_time = boss.FALSE_VICTORY_DURATION
	boss._physics_process(1.0/60.0)
	check(music.current_track == 3 and not boss.hud.visible, "ritual starts with excerpt and no HUD")
	boss.state = "ritual_eclipse"
	boss.state_time = boss.ECLIPSE_BLAST_TIME
	boss._ritual_eclipse_tick()
	check(music.current_track == 4 and music.duck_left > 0.0, "version D starts on white blast with ducking")
	# Abort one attempt: audio cannot continue or award victory after player death.
	player.die()
	boss._physics_process(1.0/60.0)
	check(music.current_track == -1 and not music.owns_music and not boss.ultimate_started and not boss.is_dead, "death/reset clears ritual music")
	player.reset_after_death()
	boss.target = player
	boss.active = true
	boss._start_ritual()
	boss._lock_player(false)
	boss.state = "ritual_eclipse"
	boss.state_time = boss.ECLIPSE_BLAST_TIME
	# Position safely for both blasts.
	player.global_position = Vector2(boss.combat_wall_right-15.0, boss.ground_y)
	boss._ritual_eclipse_tick()
	boss.state = "ritual"
	boss.ritual_step = boss.RITUAL_WAVES
	boss.ritual_event = boss.RITUAL_EVENTS.size()
	boss.state_time = boss.RITUAL_REPOSITION_START
	boss._ritual_tick()
	check(boss.ritual_reposition_started and not player.is_boss_transition_locked(), "safe repositioning remains intact")
	check(music.current_track == 6 and music.last_event == "vigil_breath", "half-tempo interlude follows swords")
	check(is_equal_approx(boss.RITUAL_REPOSITION_DURATION, 3.0), "3 second reposition window")
	boss.state_time = boss.RITUAL_BLAST_START - 0.01
	boss._ritual_tick()
	check(boss.special.is_empty(), "no eclipse before safe window ends")
	boss.state_time = boss.RITUAL_BLAST_START
	boss._ritual_tick()
	check(music.current_track == 7 and music.last_event == "vigil_eclipse", "original tempo climax resumes on eclipse")
	check(music.streams[7].get_length() >= 9.79, "extended eclipse decay exists")
	boss._update_special(boss.BLAST_CHARGE+boss.BLAST_EXPAND)
	check(music.last_event == "vigil_final_blast" and music.duck_left > 0.0, "red blast ducks music on actual event")
	check(player.hp > 0.0, "safe corner remains safe")
	boss.state_time = boss.RITUAL_DURATION
	boss._ritual_tick()
	check(music.current_track == 5 and boss.state == "exhausted" and not boss.is_dead, "elegy starts only after survival")
	check(is_equal_approx(music.fade_duration[music.active_slot], 2.8), "dedicated elegy fade-in")
	boss.state_time = 1.5
	boss._update_pose(1.0/60.0)
	check(boss.death_fx.visible and boss.sprite.material == boss.death_material, "visual exhaustion is active")
	boss.death_animation_finished.connect(func(): death_finished = true)
	boss.state_time = boss.EXHAUSTION_DURATION - 0.1
	boss._physics_process(1.0/60.0)
	check(not boss.is_dead and not death_finished, "exhaustion lasts seven seconds")
	boss.state_time = boss.EXHAUSTION_DURATION
	boss._physics_process(1.0/60.0)
	check(boss.is_dead and music.current_track == 5, "real death preserves elegy")
	await get_tree().create_timer(5.5).timeout
	check(not death_finished and boss.sprite.visible, "extended death is still visible after old duration")
	await get_tree().create_timer(6.0).timeout
	check(death_finished and not boss.sprite.visible and not boss.death_fx.visible, "death animation finishes with dissolution")
	check(music.current_track == 5, "elegy continues after the animation")
	print("V56 integration failures: ", failed)
	get_tree().quit(failed)
