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
	await wait(1.0)
	var ok: bool = await SaveManager.start_new_game("res://levels/"+str(Memories.REMEMBRANCES[0][0])+".tscn", {"collected":{"remembrance:01":true}})
	check("legacy memory loaded without presented flag",ok and Memories.remembrance_found(0))
	var shrine := find_shrine(tree.current_scene)
	var player := tree.get_first_node_in_group("Player") as Player
	player.global_position=shrine.global_position+Vector2(-17,-3)
	player.velocity=Vector2.ZERO
	player.respawn_grace_remaining=30.0
	await wait(2.4)
	await tap(KEY_E)
	check("legacy memory displays when shrine is activated",Memories.remembrance_id==0 and Memories.remembrance_panel.visible)
	var light := shrine.get_node("PointLight2D") as PointLight2D
	var low := light.energy
	var high := light.energy
	for i in range(28):
		await wait(0.11)
		low=minf(low,light.energy)
		high=maxf(high,light.energy)
		await capture("Animacao_%02d"%i)
	check("light pulses visibly",high-low>0.25)
	await wait(5.0)
	check("natural finish persisted",Memories.remembrance_id==-1 and bool(SaveManager.read_save_data().get("persistent_data",{}).get(Memories.remembrance_shown_key(0),false)))
	await SaveManager.load_game()
	await wait(0.4)
	await tap(KEY_E)
	check("no duplicate after reload",Memories.remembrance_id==-1)
	print("QA TOTAL PASSES ",passes," FAILURES ",failures)
	tree.quit(0 if failures==0 else 4)
