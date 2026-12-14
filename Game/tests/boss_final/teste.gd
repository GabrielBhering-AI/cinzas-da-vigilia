extends Node
const ROOMS = ["res://levels/02_dominio_do_eclipse/09_malgar.tscn", "res://levels/02_dominio_do_eclipse/17_trono.tscn", "res://lich_king_test.tscn", "res://levels/01_terras_abandonadas/05_santuario.tscn", "res://levels/01_terras_abandonadas/08_torre.tscn", "res://levels/02_dominio_do_eclipse/22_guardiao_morph.tscn"]
const NAMES = ["Malgar, o Carrasco Carmesim", "Nihros, o Flagelo das Cinzas", "Rei Nethram, Aquele que Desafiou a Morte", "Vigia da Penumbra", "Arauto do Lamento", "Carcereiro dos Condenados"]
var busy := false
var menu: CanvasLayer
var qa := false
var failures := 0
var checks := 0
var dest := ""
func _ready() -> void:
	qa = "--validar-chefes" in OS.get_cmdline_user_args()
	dest = OS.get_environment("CAPTURAS_CHEFES")
	call_deferred("setup")
func setup() -> void:
	get_tree().current_scene = null
	reparent(get_tree().root)
	SaveManager.narrative_lab_mode = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	menu = CanvasLayer.new()
	menu.layer = 70
	add_child(menu)
	var bg := ColorRect.new()
	bg.color = Color("151018")
	menu.add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var col := VBoxContainer.new()
	bg.add_child(col)
	col.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	col.position = Vector2(54,18)
	col.size = Vector2(372,234)
	var label := Label.new()
	label.text = "TESTE DOS CHEFES • SALVAMENTO SEPARADO"
	label.add_theme_font_size_override("font_size",14)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(label)
	for i in range(NAMES.size()):
		var b := Button.new()
		b.text = "%d • %s" % [i+1,NAMES[i]]
		b.add_theme_font_size_override("font_size",11)
		b.pressed.connect(load_room.bind(i))
		col.add_child(b)
	var help := Label.new()
	help.text = "F10: retornar a esta seleção | Combates reais"
	help.add_theme_font_size_override("font_size",10)
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(help)
	menu.add_to_group("cursor_pause_menu")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if qa:
		if DisplayServer.get_name() != "headless":
			get_window().mode = Window.MODE_WINDOWED
			get_window().size = Vector2i(960,540)
		await run_qa()
	else:
		get_tree().paused = true
func _input(event: InputEvent) -> void:
	if busy or not event is InputEventKey or not event.pressed or event.echo: return
	if event.keycode == KEY_F10 and not qa:
		if get_tree().current_scene == null: return
		menu.visible = not menu.visible
		get_tree().paused = menu.visible
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if menu.visible else Input.MOUSE_MODE_HIDDEN
		get_viewport().set_input_as_handled()
func wait(s: float) -> void:
	await get_tree().create_timer(s,true,false,false).timeout
func load_room(i: int) -> bool:
	if busy: return false
	busy = true
	menu.hide()
	get_tree().paused = false
	var progress := {"dash": i != 3, "double_jump": i < 3 or i == 5, "morph_roll": i < 3, "dash_upgrade": i == 1 or i == 2, "upgrade_levels": {"health":3,"flasks":2,"healing":3}}
	var ok: bool = await SaveManager.start_new_game(ROOMS[i],progress)
	if ok:
		var p := get_tree().get_first_node_in_group("Player") as Player
		if is_instance_valid(p):
			if qa: p.respawn_grace_remaining = 10000.0
			if i == 0: p.global_position = Vector2(405,259)
			elif i == 1 or i == 2: p.global_position = Vector2(225,302)
			elif i == 3 or i == 4:
				var g := get_tree().current_scene.get_node_or_null("EnemyGuardian") as Node2D
				if is_instance_valid(g): p.global_position = g.global_position - Vector2(125,0)
			elif i == 5: p.global_position.x = 275.0
			p.velocity = Vector2.ZERO
			var cam := get_viewport().get_camera_2d()
			if is_instance_valid(cam): cam.reset_smoothing()
	busy = false
	return ok
func check(label: String, passed: bool) -> void:
	checks += 1
	if not passed: failures += 1
	print("CHEFES QA ","PASS " if passed else "FAIL ",label)
func capture(name_value: String) -> void:
	if dest.is_empty() or DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dest.path_join(name_value + ".png"))
func run_qa() -> void:
	if not dest.is_empty(): DirAccess.make_dir_recursive_absolute(dest)
	for i in range(3):
		var ok := await load_room(i)
		check("carregamento "+NAMES[i],ok)
		if not ok: continue
		var room := get_tree().current_scene
		var boss: Node
		for j in range(120):
			boss = room.get_node_or_null(["Malgar","Crawller","LichKing"][i])
			if is_instance_valid(boss): break
			await get_tree().process_frame
		check("instância real "+NAMES[i],is_instance_valid(boss))
		if not is_instance_valid(boss): continue
		check("nome definitivo",boss.boss_name == NAMES[i])
		# Aciona a apresentação pelo HUD real; congela IA só para capturar a interface.
		boss.active = true
		boss.hud.show()
		if i == 2:
			# O rei mantém sua animação de materialização antes do título.
			for j in range(300):
				if boss.state != "intro": break
				await wait(0.05)
			check("materialização concluída antes da entrada",boss.state != "intro")
		boss.set_physics_process(false)
		var view: Node = boss.hud.get_node_or_null("ApresentacaoChefe")
		check("interface integrada",is_instance_valid(view))
		await wait(1.1)
		check("entrada ativa",view.seen and view.elapsed > 0.0 and view.elapsed < 3.5)
		await capture("Entrada_%d"%(i+1))
		await wait(2.8)
		check("barra ativa após entrada",view.elapsed >= 3.5 and boss.hud.visible)
		boss.hp = boss.max_hp*0.5
		boss.health_bar.value = boss.hp
		await wait(0.15)
		await capture("Barra_%d"%(i+1))
		if i == 0:
			boss.phase_two_completed = true
			boss.hp = 0.0
			boss._die()
			await wait(1.8)
			check("Malgar: vitória e recompensa original",is_instance_valid(room.get_node_or_null("ApresentacaoVitoria")) and is_instance_valid(room.get_node_or_null("RecompensaDashSombrio")))
			await capture("Vitoria_Malgar")
		elif i == 1:
			boss.hp = 0.0
			boss._die()
			await wait(0.1)
			check("Nethram não revelado na morte de Nihros",room.get_node_or_null("LichKing") == null)
			for j in range(100):
				if is_instance_valid(room.get_node_or_null("ApresentacaoVitoria")): break
				await wait(0.05)
			check("vitória de Nihros antes da revelação",is_instance_valid(room.get_node_or_null("ApresentacaoVitoria")) and room.get_node_or_null("LichKing") == null)
			await wait(0.8)
			await capture("Vitoria_Nihros")
		else:
			boss._begin_false_victory()
			boss._start_ritual()
			await wait(0.2)
			check("Última Vigília: sem barra e sem vitória",not boss.hud.visible and room.get_node_or_null("ApresentacaoVitoria") == null)
			boss._die()
			await wait(0.3)
			check("sem vitória antes do fim da animação",room.get_node_or_null("ApresentacaoVitoria") == null)
			for j in range(300):
				if is_instance_valid(room.get_node_or_null("ApresentacaoVitoria")): break
				await wait(0.05)
			check("vitória após a morte definitiva",is_instance_valid(room.get_node_or_null("ApresentacaoVitoria")))
			await wait(0.8)
			await capture("Vitoria_Nethram")
	for i in range(3,6):
		var ok := await load_room(i)
		check("sala do minichefe "+NAMES[i],ok)
		await wait(3.4)
		var room := get_tree().current_scene
		check("sem apresentação especial no minichefe",room.get_node_or_null("ApresentacaoVitoria") == null)
		await capture("Minichefe_%d"%(i-2))
	print("CHEFES QA TOTAL ",checks," verificações, ",failures," falhas")
	get_tree().quit(failures)
