extends Node
var failures := 0
var dest := "/mnt/data/Narrativa_V8_Capturas"
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	SaveManager.narrative_lab_mode = true
	call_deferred("run_tests")
func wait(s: float) -> void:
	await get_tree().create_timer(s,true,false,true).timeout
func check(label: String, ok: bool) -> void:
	print("QA ","PASS " if ok else "FAIL ",label)
	if not ok: failures+=1
func tap(k: Key) -> void:
	var e := InputEventKey.new()
	e.physical_keycode=k
	e.keycode=k
	e.pressed=true
	Input.parse_input_event(e)
	await wait(0.05)
	e.pressed=false
	Input.parse_input_event(e)
	await wait(0.12)
func capture(label: String) -> void:
	await RenderingServer.frame_post_draw
	check("capture "+label,get_viewport().get_texture().get_image().save_png(dest.path_join(label+".png"))==OK)
func run_tests() -> void:
	var tree := get_tree()
	tree.current_scene = null
	reparent(tree.root)
	tree.change_scene_to_file("res://tile_screen/title_screen.tscn")
	await wait(1.0)
	check("approved intro and memorial defaults",Memories.particle_style==20 and Memories.marker_style==42)
	var retained := {}
	for id in range(Memories.ENTRIES.size()):
		var entry: Array = Memories.ENTRIES[id]
		var label := "%02d %s" %[id+1,entry[3]]
		var ok: bool = await SaveManager.start_new_game("res://levels/"+str(entry[0])+".tscn",retained)
		check(label+" load",ok)
		for i in range(60):
			if is_instance_valid(Memories.marker) and Memories.current_id==id and Memories.marker.grounded: break
			await wait(0.05)
		var player := tree.get_first_node_in_group("Player") as Player
		if not is_instance_valid(player) or not is_instance_valid(Memories.marker) or Memories.current_id!=id:
			check(label+" marker available",false)
			continue
		var marker := Memories.marker
		check(label+" grounded",marker.grounded)
		check(label+" layer",player.z_index>marker.z_index)
		player.global_position=marker.global_position+Vector2(-25,-3)
		player.velocity=Vector2.ZERO
		await wait(0.3)
		check(label+" interaction range",marker.near_player())
		await capture("Vestigio_%02d"%(id+1))
		await tap(KEY_E)
		check(label+" read/unlock",Memories.mode=="reading" and Memories.found(id))
		if Memories.mode!="reading":
			continue
		check(label+" first discovery sound",Memories.discovery_pending==id)
		await capture("Leitura_%02d"%(id+1))
		await tap(KEY_E)
		check(label+" resume/toast",not tree.paused and Memories.mode=="" and Memories.toast_id==id and Memories.toast_time>0 and Memories.panel.mouse_filter==Control.MOUSE_FILTER_IGNORE)
		if id in [0,7,13]:
			await wait(0.3)
			await capture("Descoberta_%02d"%(id+1))
		await tap(KEY_E)
		check(label+" reread no new discovery",Memories.mode=="reading" and Memories.discovery_pending==-1)
		if Memories.mode=="reading": await tap(KEY_E)
		check(label+" reread no toast",Memories.toast_time==0.0)
		retained={"collected": SaveManager.persistent_data.duplicate()}
		if id==0:
			await capture("Vestigio_lido")
			player.global_position=marker.global_position+Vector2(0,-3)
			player.velocity=Vector2.ZERO
			await wait(0.2)
			await capture("Sobreposicao")
	check("all 14 memories",Memories.found_count()==14)
	await tap(KEY_J)
	check("journal opens",Memories.mode=="journal")
	if Memories.mode=="journal":
		for id in range(14):
			Memories.region=int(id/7.0)
			Memories.selected=id
			await wait(0.05)
			await capture("Diario_%02d"%(id+1))
		await tap(KEY_J)
	check("journal closes",Memories.mode=="" and not tree.paused)
	SaveManager.save_game()
	check("checkpoint saved",SaveManager.has_active_checkpoint)
	var data: Variant=JSON.parse_string(FileAccess.get_file_as_string(SaveManager.get_file_name()))
	var all_saved := data is Dictionary
	if all_saved:
		for id in range(14):
			all_saved=all_saved and bool(data.get("persistent_data",{}).get(Memories.key_for(id),false))
	check("14 memories in save file",all_saved)
	var loaded: bool = await SaveManager.load_game()
	check("checkpoint reload retains all 14",loaded and Memories.found_count()==14)
	var next_ok: bool = await SaveManager.start_new_game(SaveManager.DEFAULT_LEVEL)
	check("fresh new game clears memories",next_ok and Memories.found_count()==0)
	print("QA TOTAL FAILURES ",failures)
	tree.quit(0 if failures==0 else 4)
