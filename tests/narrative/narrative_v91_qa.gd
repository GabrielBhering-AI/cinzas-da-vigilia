extends Node
var failures := 0
var passes := 0
var dest := "/mnt/data/Narrativa_V91_Capturas"
var revealed := false
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not DirAccess.dir_exists_absolute(dest):
		dest = ProjectSettings.globalize_path("user://Narrativa_V91_Capturas")
		DirAccess.make_dir_recursive_absolute(dest)
	SaveManager.narrative_lab_mode = true
	SceneManager.scene_entered.connect(_on_scene_entered)
	call_deferred("run_tests")
func wait(s: float) -> void:
	await get_tree().create_timer(s,true,false,true).timeout
func check(label: String, ok: bool) -> void:
	print("QA ","PASS " if ok else "FAIL ",label)
	if not ok: failures+=1
	else: passes+=1
func tap(k: Key) -> void:
	var e := InputEventKey.new()
	e.physical_keycode=k
	e.keycode=k
	e.pressed=true
	Input.parse_input_event(e)
	await wait(0.05)
	e.pressed=false
	Input.parse_input_event(e)
	await wait(0.18)
func click(pos: Vector2) -> void:
	var e := InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT
	e.position=pos*Vector2(get_window().size)/Vector2(480,270)
	e.pressed=true
	Input.parse_input_event(e)
	await wait(0.07)
	e.pressed=false
	Input.parse_input_event(e)
	await wait(0.1)
func capture(label: String) -> void:
	await RenderingServer.frame_post_draw
	check("capture "+label,get_viewport().get_texture().get_image().save_png(dest.path_join(label+".png"))==OK)
func find_shrine(node: Node) -> Node2D:
	if node is SavePoint: return node
	for child in node.get_children():
		var result := find_shrine(child)
		if result != null: return result
	return null
func _on_scene_entered(_uid: String) -> void:
	var scene := get_tree().current_scene
	var stone := scene.get_node_or_null("NarrativeVestigio")
	revealed = is_instance_valid(stone) and stone.grounded and SceneManager.fade.visible and SceneManager.is_transitioning
func run_tests() -> void:
	var tree := get_tree()
	tree.current_scene = null
	reparent(tree.root)
	tree.change_scene_to_file("res://tile_screen/title_screen.tscn")
	await wait(2.0)
	check("title cursor",Input.mouse_mode==Input.MOUSE_MODE_VISIBLE)
	check("approved intro and memorial defaults",Memories.particle_style==20 and Memories.marker_style==42)
	var retained := {}
	await SaveManager.start_new_game(SaveManager.DEFAULT_LEVEL)
	var first := find_shrine(tree.current_scene)
	var p := tree.get_first_node_in_group("Player") as Player
	p.global_position=first.global_position+Vector2(-8,-3)
	p.respawn_grace_remaining=30
	await wait(0.3)
	await tap(KEY_E)
	check("first shrine no memory",SaveManager.has_active_checkpoint and Memories.remembrance_count()==0 and Memories.remembrance_id==-1)
	await capture("Primeiro_Save_Sem_Lembranca")
	for id in range(Memories.REMEMBRANCES.size()):
		var entry: Array=Memories.REMEMBRANCES[id]
		if id==4: retained.collected["guardian:malgar_eclipse"]=true
		var ok: bool=await SaveManager.start_new_game("res://levels/"+str(entry[0])+".tscn",retained)
		check("shrine %02d load"%(id+1),ok)
		var shrine := find_shrine(tree.current_scene)
		check("shrine %02d exists"%(id+1),is_instance_valid(shrine))
		if not is_instance_valid(shrine): continue
		var player := tree.get_first_node_in_group("Player") as Player
		player.global_position=shrine.global_position+Vector2(-8,-3)
		player.velocity=Vector2.ZERO
		player.respawn_grace_remaining=30.0
		player.hp=1
		await wait(0.25)
		await tap(KEY_E)
		check("shrine %02d activated"%(id+1),Memories.remembrance_found(id) and Memories.remembrance_id==id)
		check("shrine %02d healed and saved"%(id+1),player.hp==player.max_hp and SaveManager.has_active_checkpoint)
		var data: Variant=JSON.parse_string(FileAccess.get_file_as_string(SaveManager.get_file_name()))
		check("shrine %02d persisted"%(id+1),data is Dictionary and bool(data.get("persistent_data",{}).get(Memories.remembrance_key(id),false)))
		await wait(0.8)
		if id==0:
			await tap(KEY_J)
			check("menu suspends presentation without cancellation",Memories.mode=="journal" and not Memories.remembrance_panel.visible and Memories.remembrance_id==0)
			await capture("Diario_Vestigios")
			await tap(KEY_PAGEDOWN)
			check("scroll list",Memories.selected==7 and Memories.journal_scroll==1)
			await click(Vector2(227,68))
			check("page arrow",Memories.selected==13 and Memories.journal_scroll==7)
			await capture("Diario_Vestigios_Eclipse")
			await click(Vector2(350,50))
			check("personal tab",Memories.journal_category==1)
			await capture("Diario_Lembrancas")
			await tap(KEY_J)
			check("memory resumes",Memories.remembrance_panel.visible and Memories.remembrance_id==0)
			await capture("Lembranca_Retomada")
		check("shrine %02d overlay nonblocking"%(id+1),Memories.remembrance_panel.visible and Memories.mode=="" and not tree.paused and Memories.remembrance_panel.mouse_filter==Control.MOUSE_FILTER_IGNORE)
		await capture("Lembranca_%02d"%(id+1))
		if id==0:
			await wait(7.5)
			check("full natural duration",Memories.remembrance_id==-1)
		else:
			if Memories.remembrance_id>=0: Memories._finish_remembrance()
		await tap(KEY_E)
		check("shrine %02d no replay"%(id+1),Memories.remembrance_id==-1)
		retained={"collected":SaveManager.persistent_data.duplicate()}
	check("all six remembrances",Memories.remembrance_count()==6)
	check("gameplay cursor hidden",Input.mouse_mode==Input.MOUSE_MODE_HIDDEN)
	await tap(KEY_J)
	check("journal cursor visible",Memories.mode=="journal" and Input.mouse_mode==Input.MOUSE_MODE_VISIBLE)
	await capture("Diario_Vestigios")
	await click(Vector2(350,50))
	check("mouse selects category",Memories.journal_category==1)
	await click(Vector2(80,192))
	check("mouse selects remembrance",Memories.selected==5)
	await capture("Diario_Lembrancas")
	await tap(KEY_I)
	check("inventory cursor visible",PlayerStatus.opened and Input.mouse_mode==Input.MOUSE_MODE_VISIBLE)
	await capture("Inventario")
	await tap(KEY_M)
	check("map cursor visible",WorldMap.owns_pause and Input.mouse_mode==Input.MOUSE_MODE_VISIBLE)
	await capture("Mapa")
	await tap(KEY_M)
	check("return hides cursor",not tree.paused and Input.mouse_mode==Input.MOUSE_MODE_HIDDEN)
	await tap(KEY_ESCAPE)
	check("pause cursor visible",tree.paused and Input.mouse_mode==Input.MOUSE_MODE_VISIBLE)
	await tap(KEY_ESCAPE)
	check("unpause cursor hidden",not tree.paused and Input.mouse_mode==Input.MOUSE_MODE_HIDDEN)
	SaveManager.save_game()
	var loaded: bool=await SaveManager.load_game()
	check("reload keeps six remembrances",loaded and Memories.remembrance_count()==6)
	var next_ok: bool=await SaveManager.start_new_game(SaveManager.DEFAULT_LEVEL)
	check("fresh new game clears both categories",next_ok and Memories.remembrance_count()==0 and Memories.found_count()==0)
	var ok: bool=await SaveManager.start_new_game("res://levels/02_dominio_do_eclipse/06_desfiladeiro.tscn")
	check("roll instruction removed",ok and tree.current_scene.get_node_or_null("InstrucaoRoll")==null)
	await capture("Desfiladeiro_Sem_Legendas")
	print("QA TOTAL PASSES ",passes," FAILURES ",failures)
	tree.quit(0 if failures==0 else 4)
