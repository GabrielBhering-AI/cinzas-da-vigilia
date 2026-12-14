extends Node
var dest := "/mnt/data/Intro_V6_Capturas"
var failures := 0
var automatic := false
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	SaveManager.narrative_lab_mode = true
	automatic = "--intro-qa" in OS.get_cmdline_user_args()
	call_deferred("start")
func wait(s: float) -> void:
	await get_tree().create_timer(s,true,false,true).timeout
func key(k: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = down
	Input.parse_input_event(e)
func check(label: String, ok: bool) -> void:
	print("QA ","PASS " if ok else "FAIL ",label)
	if not ok: failures += 1
func capture(label: String) -> void:
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	check("capture "+label,im.save_png(dest.path_join(label+".png"))==OK)
func start() -> void:
	var tree := get_tree()
	tree.current_scene = null
	reparent(tree.root)
	tree.change_scene_to_file("res://tile_screen/title_screen.tscn")
	await wait(1.4)
	if not automatic: return
	tree.current_scene.get_node("Menu/NewGame").pressed.emit()
	for i in range(100):
		if Memories.mode == "intro": break
		await wait(0.08)
	check("New Game starts intro",Memories.mode=="intro")
	if Memories.mode != "intro":
		tree.quit(3)
		return
	check("skip hidden initially",Memories.skip_hint_time==0.0)
	for style in range(16,26):
		Memories.particle_style = style
		Memories.page = 0
		Memories.elapsed = 1.0
		Memories.panel.clock = 1.0
		await wait(0.18)
		for f in range(8):
			Memories.elapsed = 1.6
			await capture("Intro_%02d_%02d"%[style-15,f])
			await wait(0.18)
	check("all ten presets active",Memories.particle_style==25)
	Memories.elapsed=1.0
	key(KEY_ESCAPE,true)
	await wait(0.12)
	key(KEY_ESCAPE,false)
	await wait(0.12)
	check("tap reveals hint without skipping",Memories.mode=="intro" and Memories.skip_hint_time>0.0 and Memories.skip_progress==0.0)
	await capture("ESC_aviso")
	key(KEY_ESCAPE,true)
	await wait(0.60)
	check("hold accumulates",Memories.skip_progress>0.0 and Memories.skip_progress<Memories.SKIP_HOLD)
	await capture("ESC_segurando")
	key(KEY_ESCAPE,false)
	await wait(0.1)
	check("release cancels",Memories.skip_progress==0.0 and Memories.mode=="intro")
	key(KEY_ESCAPE,true)
	await wait(1.5)
	key(KEY_ESCAPE,false)
	check("hold skips",Memories.mode!="intro")
	for i in range(100):
		if is_instance_valid(Memories.marker) and Memories.marker.grounded and Memories.mode=="": break
		await wait(0.10)
	check("original memorial selected",Memories.marker_style==41 and is_instance_valid(Memories.marker) and Memories.marker.grounded)
	var player := tree.get_first_node_in_group("Player") as Player
	if is_instance_valid(player) and is_instance_valid(Memories.marker):
		player.global_position=Memories.marker.global_position+Vector2(-28,-3)
		player.velocity=Vector2.ZERO
		await wait(0.3)
		await capture("Lapide_05_original")
		check("player above memorial",player.z_index>Memories.marker.z_index)
		key(KEY_E,true)
		await wait(0.08)
		key(KEY_E,false)
		await wait(0.12)
		check("memory reading",Memories.mode=="reading")
	print("QA TOTAL FAILURES ",failures)
	tree.quit(0 if failures==0 else 4)
func _input(event: InputEvent) -> void:
	if automatic or not (event is InputEventKey) or not event.pressed or event.echo: return
	if event.physical_keycode == KEY_F6:
		Memories.particle_style=16+posmod(Memories.particle_style-15,10)
		print("Fundo moderado ",Memories.particle_style-15)
	elif event.physical_keycode == KEY_F7:
		Memories.particle_style=16+posmod(Memories.particle_style-17,10)
		print("Fundo moderado ",Memories.particle_style-15)
