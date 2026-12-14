extends Node
## F6 in the lab: real title/first level, test-only switches, isolated from normal play.
var automatic := false
var failures := 0
var dest := "/mnt/data/Narrativa_V4_Capturas"
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	SaveManager.narrative_lab_mode = true
	Memories.marker_style = 42
	automatic = "--memorial-qa" in OS.get_cmdline_user_args()
	call_deferred("_start")
func _start() -> void:
	# Reparent before changing scenes: the lab is never loaded by the campaign.
	var tree := get_tree()
	tree.current_scene = null
	reparent(tree.root)
	tree.change_scene_to_file("res://tile_screen/title_screen.tscn")
	await wait(1.5)
	if automatic:
		await run_tests()
	else:
		print("LAB: F6 alterna partículas, F8 próximo monumento, F9 anterior; inicie New Game normalmente.")
func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds,true,false,true).timeout
func key(k: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = down
	Input.parse_input_event(e)
func tap(k: Key) -> void:
	key(k,true)
	await wait(0.08)
	key(k,false)
	await wait(0.12)
func check(label: String, passed: bool) -> void:
	print("QA ", "PASS " if passed else "FAIL ",label)
	if not passed: failures+=1
func capture(label: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var code := img.save_png(dest.path_join(label+".png"))
	check("capture "+label,code==OK)
func run_tests() -> void:
	await test_room("res://levels/00_tutorial/00_limiar.tscn", 0, "Limiar")
	await test_room("res://levels/01_terras_abandonadas/04_patio.tscn", 3, "Patio")
	await test_room("res://levels/02_dominio_do_eclipse/02_galerias.tscn", 7, "Galerias")
	print("QA TOTAL FAILURES ", failures)
	get_tree().quit(0 if failures==0 else 4)
func test_room(path: String, id: int, label: String) -> void:
	var ok: bool = await SaveManager.start_new_game(path)
	check(label + " scene transition",ok)
	for i in range(80):
		if is_instance_valid(Memories.marker) and Memories.current_id==id and Memories.marker.grounded: break
		await wait(0.1)
	var player := get_tree().get_first_node_in_group("Player") as Player
	if not is_instance_valid(player) or not is_instance_valid(Memories.marker) or Memories.current_id!=id:
		check(label+" marker available",false)
		return
	var marker := Memories.marker
	check(label+" marker grounded",marker.grounded)
	check(label+" layer behind player",marker.z_index<player.z_index)
	# Keep actual player beside monument, within interaction reach, at the same position for all styles.
	player.global_position=marker.global_position+Vector2(-34,-3)
	player.velocity=Vector2.ZERO
	await wait(0.65)
	for style in range(21,41):
		Memories.marker_style=style
		await wait(0.06)
		await capture("%s_%02d"%[label,style])
	# Validate gameplay with a new monument (not merely a preview scene).
	player.global_position=marker.global_position+Vector2(0,-3)
	player.velocity=Vector2.ZERO
	await wait(0.18)
	check(label+" overlap and interaction proximity",marker.near_player())
	await capture(label+"_Sobreposicao")
	await tap(KEY_E)
	check(label+" memory unlock",Memories.mode=="reading" and Memories.found(id))
	if Memories.mode=="reading": await tap(KEY_E)
	check(label+" return to game",Memories.mode=="" and not get_tree().paused)
func _input(event: InputEvent) -> void:
	if automatic or not (event is InputEventKey) or not event.pressed or event.echo: return
	match event.physical_keycode:
		KEY_F6:
			Memories.particle_style=Memories.particle_style%25+1
			print("Partículas: ",Memories.particle_style)
		KEY_F8:
			Memories.marker_style=Memories.marker_style%42+1
			print("Lápide: ",Memories.marker_style)

		KEY_F9:
			Memories.marker_style=posmod(Memories.marker_style-2,42)+1
			print("Monumento: ",Memories.marker_style)
