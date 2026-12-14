extends Node
## V54 integration regression, use F6 or run this scene in a headless Godot 4.x.
## Uses the real boss, real audio streams and existing V53.2 combat scene.
var failed := 0
var death_finished := false

func check(ok: bool, message: String) -> void:
	if ok:
		print("PASS V54: ", message)
	else:
		failed += 1
		push_error("FAIL V54: " + message)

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
	for i in range(3,6):
		check(music.streams[i].loop_mode == AudioStreamWAV.LOOP_DISABLED, "non-looping cinematic cue " + str(i))
	music.start_stage(1)
	check(music.current_track == 0 and music.owns_music, "phase 1 claims music bus")
	# Wait for a real fade-in, then seek to the end and test actual audio loop.
	await get_tree().create_timer(0.85).timeout
	var voice: AudioStreamPlayer = music.players[music.active_slot]
	check(voice.playing, "phase 1 playback")
	voice.seek(voice.stream.get_length()-0.12)
	await get_tree().create_timer(0.55).timeout
	check(voice.playing and voice.get_playback_position() < voice.stream.get_length()-1.0, "actual phase 1 loop wrap")
	boss.hp = boss.max_hp * boss.STAGE_2_THRESHOLD
	boss._enter_stage(2)
	check(music.last_event == "transformation", "phase 2 fades preceding score")
	boss.state_time = 1.25
	boss._phase_change_tick(1.0/60.0)
	check(music.current_track == 1, "phase 2 score enters at release cue")
	boss.hp = boss.max_hp * boss.STAGE_3_THRESHOLD
	boss._enter_stage(3)
	boss.state_time = 2.15
	boss._phase_change_tick(1.0/60.0)
	check(music.current_track == 2, "phase 3 score enters at vortex cue")
	boss._begin_false_victory()
	await get_tree().create_timer(0.55).timeout
	check(music.current_track == -1 and not music.players[0].playing and not music.players[1].playing, "silence during false victory")
	boss._start_ritual()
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
	boss.state_time = boss.RITUAL_BLAST_START
	boss._ritual_tick()
	boss._update_special(boss.BLAST_CHARGE+boss.BLAST_EXPAND)
	check(music.last_event == "vigil_final_blast" and music.duck_left > 0.0, "red blast ducks music on actual event")
	check(player.hp > 0.0, "safe corner remains safe")
	boss.state_time = boss.RITUAL_DURATION
	boss._ritual_tick()
	check(music.current_track == 5 and boss.state == "exhausted" and not boss.is_dead, "elegy starts only after survival")
	boss.state_time = 1.5
	boss._update_pose(1.0/60.0)
	check(boss.death_fx.visible and boss.sprite.material == boss.death_material, "visual exhaustion is active")
	boss.death_animation_finished.connect(func(): death_finished = true)
	boss.state_time = 3.0
	boss._physics_process(1.0/60.0)
	check(boss.is_dead and music.current_track == 5, "real death preserves elegy")
	await get_tree().create_timer(5.8).timeout
	check(death_finished and not boss.sprite.visible and not boss.death_fx.visible, "death animation finishes with dissolution")
	check(music.current_track == 5, "elegy continues after the animation")
	print("V54 integration failures: ", failed)
	get_tree().quit(failed)
