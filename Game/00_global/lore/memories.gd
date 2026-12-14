extends CanvasLayer
## Narrative overlay, checkpoint-compatible codex and optional world inscriptions.
signal intro_finished
signal journal_closed
const VIEW = preload("res://00_global/lore/lore_view.gd")
const MARKER = preload("res://00_global/lore/lore_marker.gd")
const INTRO = [
	"Houve um tempo em que um reino prosperava sob a luz de uma chama eterna.",
	"Para protegê-la, uma ordem de cavaleiros fez um juramento.",
	"Enquanto houver chama, haverá vigília.",
	"Mas, quando a morte se aproximou do trono, o rei desafiou aquilo que jamais deveria desafiar.",
	"Sob um eclipse, a chama foi corrompida. Os mortos perderam seu descanso, e os vivos, sua esperança.",
	"A Ordem caiu. Seus nomes foram esquecidos.",
	"Agora, entre as cinzas, um cavaleiro sem memórias desperta.",
	"E uma vigília que deveria ter terminado recomeça."
]
# [room, horizontal position, approximate floor height, title, inscription]
const ENTRIES = [
	["00_tutorial/00_limiar", 188, 230, "A Chama da Vigília", "Antes que as cinzas cobrissem estas terras, uma chama iluminava o reino. Sob sua luz, os vivos encontravam abrigo e os mortos eram conduzidos ao repouso. Nenhuma coroa era digna de possuir tamanho poder."],
	["01_terras_abandonadas/01b_rua", 155, 230, "O Juramento", "Enquanto houver chama, haverá vigília. Assim juraram os primeiros cavaleiros, entregando suas vidas à proteção do reino. Seu dever era preservar a vida, jamais impedir a chegada da morte."],
	["01_terras_abandonadas/02_bosque", 150, 262, "Os Protetores", "Guardávamos os caminhos, os santuários e aqueles que não podiam empunhar uma espada. Abandonamos nossos títulos e nossas riquezas. Éramos muitos, mas diante da chama éramos um só."],
	["01_terras_abandonadas/04_patio", 145, 326, "O Medo da Morte", "O rei envelhecia, e nenhuma vitória era capaz de livrá-lo de seu maior temor. Em segredo, ordenou que os estudiosos da corte investigassem a chama. Não buscava salvar seu reino. Buscava salvar a si mesmo."],
	["01_terras_abandonadas/save_bosque", 145, 230, "A Brasa", "Naquela noite, a chama mudou de cor. Cinzas caíram de um céu onde nada ardia. Tentamos extinguir a primeira brasa corrompida, mas ela renasceu diante de nossos olhos. Algo havia despertado."],
	["01_terras_abandonadas/07_raizes", 145, 262, "A Ordem Desfeita", "O trono exigiu obediência. Alguns irmãos permaneceram leais à coroa; outros, ao verdadeiro juramento. Quando nossas espadas se voltaram umas contra as outras, a Ordem encontrou seu fim. Mas seus cavaleiros não encontraram descanso."],
	["01_terras_abandonadas/10_portao", 150, 326, "O Cavaleiro Sem Nome", "Entre os que desafiaram o trono, havia um cavaleiro que jamais abandonou seu juramento. Seu nome desapareceu dos registros, e seu corpo jamais foi encontrado. Talvez as cinzas ainda se recordem dele."],
	["02_dominio_do_eclipse/02_galerias", 190, 262, "O Ritual Proibido", "Nas profundezas do reino, o rei reuniu aqueles que ainda lhe eram leais. Seu desejo era unir a própria existência à chama. Ignorou os avisos de que a morte era parte do equilíbrio que juramos proteger."],
	["02_dominio_do_eclipse/03_cisterna", 130, 230, "O Primeiro Eclipse", "Quando a lua encobriu o sol, o ritual foi concluído. A chama perdeu sua verdadeira luz e tornou-se carmesim. Naquela noite, os mortos abriram novamente os olhos, e o reino jamais voltou a conhecer o amanhecer."],
	["02_dominio_do_eclipse/04_viaduto", 112, 262, "A Eternidade Vazia", "Nossas feridas se fechavam, mas a dor permanecia. Nossos corpos resistiam, enquanto nossas lembranças desapareciam. O rei havia conquistado a eternidade que tanto desejava. Para nós, ela se tornou uma prisão."],
	["02_dominio_do_eclipse/07_forja", 195, 262, "Os Condenados", "Os antigos guardiões ainda protegem estas terras. Já não reconhecem seus irmãos, tampouco compreendem aquilo que defendem. A chama corrompida preservou seus corpos e aprisionou suas vontades."],
	["02_dominio_do_eclipse/10_ferida", 1450, 230, "O Rei Perdido", "O homem que outrora ocupava o trono deixou de existir. A chama consumiu sua humanidade, mas preservou seu desejo de jamais morrer. Aquilo que agora reina sobre estas terras teme apenas uma coisa: o fim da própria eternidade."],
	["02_dominio_do_eclipse/14_necropole", 185, 262, "O Vínculo da Chama", "Destruir o corpo daquele que ocupa o trono não será suficiente. Sua existência está entrelaçada à chama. Quando toda a sua força estiver esgotada, ele recorrerá ao último poder que ainda lhe resta. Somente então o vínculo poderá ser desfeito."],
	["02_dominio_do_eclipse/16_limiar", 310, 262, "A Última Vigília", "Se ainda restar um cavaleiro entre estas cinzas, que ele se recorde do verdadeiro juramento. Nunca fomos chamados a proteger a chama pela eternidade, mas aqueles que viviam sob sua luz. Que nossa última vigília seja também o fim desta maldição."]
]
# [scene, title, personal remembrance, display seconds]
const REMEMBRANCES = [
	["01_terras_abandonadas/save_bosque", "Reconhecimento", "Esta chama... Seu calor me é familiar. Por que sinto que já estive aqui antes?", 7.0],
	["01_terras_abandonadas/05_santuario", "O Juramento Esquecido", "Lembro-me de ajoelhar diante desta luz. Havia outros ao meu lado. Fizemos uma promessa... mas suas palavras me escapam.", 9.0],
	["01_terras_abandonadas/08_torre", "Irmãos Perdidos", "Reconheço estas ruínas. Foi aqui que vi irmãos erguerem suas espadas uns contra os outros. Eu tentei impedi-los. Não fui capaz.", 9.0],
	["02_dominio_do_eclipse/04_viaduto", "A Traição", "O rei nos ordenou que protegêssemos o ritual. Eu recusei. Naquele dia, deixei de servir à coroa, mas jamais abandonei meu juramento.", 9.0],
	["02_dominio_do_eclipse/10_ferida", "O Fim que Não Veio", "Minha espada caiu. Meu corpo encontrou o chão. Acreditei que finalmente descansaria... Então despertei entre as cinzas.", 9.0],
	["02_dominio_do_eclipse/16_limiar", "O Verdadeiro Dever", "Agora me recordo. Nunca jurei proteger uma coroa, nem uma chama eterna. Jurei proteger aqueles que viviam sob sua luz. Resta-me cumprir minha última promessa.", 10.0]
]
var journal_category := 0
var remembrance_id := -1
var remembrance_time := 0.0
var remembrance_delay := 0.0
var remembrance_origin: Node2D
var remembrance_player: Node2D
var panel: Control
var remembrance_panel: Control
var journal_scroll := 0
var remembrance_slot := -1
var mode: String = ""
var page: int = 0
var selected: int = 0
var region: int = 0
var elapsed: float = 0.0
var closing: bool = false
const SKIP_HOLD := 1.35
var skip_progress := 0.0
var skip_hint_time := 0.0
var skip_pressed := false
var skip_armed := false
var particle_style := 20
var marker_style := 42
var discovery_pending := -1
var toast_id := -1
var toast_time := 0.0
const DISCOVERY_SOUND = preload("res://00_global/lore/memory_discovery.wav")
var marker: Node2D
var registered_scene: Node
var current_id: int = -1

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 45
	panel = VIEW.new()
	panel.manager = self
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.hide()
	remembrance_panel = VIEW.new()
	remembrance_panel.manager = self
	remembrance_panel.remembrance_only = true
	add_child(remembrance_panel)
	remembrance_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	remembrance_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	remembrance_panel.hide()
	SceneManager.load_scene_started.connect(_on_transition)
	SceneManager.load_scene_finished.connect(dismiss_intro)

func key_for(id: int) -> String:
	return "memory:%02d" % (id + 1)

func found(id: int) -> bool:
	return bool(SaveManager.persistent_data.get(key_for(id), false))

func found_count() -> int:
	var total := 0
	for id in range(ENTRIES.size()):
		if found(id): total += 1
	return total

const ENDINGS = [
  [
    "Ao perder a chama, Nethram, aquele que desafiou a morte, finalmente encontrou seu fim.",
    "O corpo do rei se desfez em cinzas. Com ele, desfez-se a maldição que prendia o reino havia séculos.",
    "Nas profundezas, o rumor das armaduras cessou. Os mortos podiam, enfim, repousar.",
    "O último cavaleiro jamais recuperou seu nome, tampouco as lembranças de quem um dia fora.",
    "Não compreendia por que aquela chama lhe parecia tão familiar.",
    "Ainda assim, algo dentro dele o impedia de abandoná-la.",
    "Entre as cinzas de Nethram, a chama ainda ardia.",
    "E, mesmo sem recordar aqueles que um dia a protegeram, o cavaleiro decidiu honrar seu sacrifício."
  ],
  [
    "Ao perder a chama, Nethram, aquele que desafiou a morte, finalmente encontrou seu fim.",
    "O corpo do rei se desfez em cinzas. Com ele, desfez-se a maldição que prendia o reino havia séculos.",
    "Nas profundezas, o rumor das armaduras cessou. Os mortos podiam, enfim, repousar.",
    "O último cavaleiro jamais recuperou seu nome.",
    "Ao longo de sua jornada, reencontrou fragmentos de uma vida que julgava perdida.",
    "Algumas lembranças retornaram. Outras permaneceram sepultadas entre as cinzas.",
    "Entre as cinzas de Nethram, a chama ainda ardia. Sua luz despertava ecos de tempos esquecidos.",
    "Embora seu passado permanecesse incompleto, o cavaleiro decidiu honrar aqueles que um dia haviam guardado a chama."
  ],
  [
    "Ao perder a chama, Nethram, aquele que desafiou a morte, finalmente encontrou seu fim.",
    "O corpo do rei se desfez em cinzas. Com ele, desfez-se a maldição que prendia o reino havia séculos.",
    "Nas profundezas, o rumor das armaduras cessou. Os mortos podiam, enfim, repousar.",
    "O último cavaleiro jamais recuperou seu nome.",
    "Mas, no silêncio do salão, recordou seus irmãos, sua queda e as palavras que pronunciara de joelhos.",
    "Juro proteger todos aqueles que vivem sob a luz da chama.",
    "Entre as cinzas de Nethram, a chama ainda ardia. Em sua luz, o cavaleiro reconheceu o lugar onde seus irmãos haviam caído.",
    "Por toda a vida, eles haviam guardado a chama. Agora era a vez de a chama velar por eles."
  ]
]
func variant_id() -> int:
	var count := remembrance_count()
	return 2 if count==6 else int(count>0)

func page_length() -> float:
	if not ending_active: return clampf(3.25+str(narration[page]).length()*.061,4.6,10.5)*Preferences.duration
	return clampf(1.65+str(narration[page]).length()*0.054,5.5,8.5)*Preferences.duration

var ending_active := false
var ash_time := 0.0
var heat := 0.0
var narration: Array = INTRO

func play_intro(ending: bool = false) -> void:
	ending_active = ending
	if ending:AudioManager.narrative()
	ash_time = 0.0
	heat = 0.0
	narration = ENDINGS[variant_id()] if ending else INTRO
	clear_remembrance()
	clear_discovery()
	mode = "intro_in" if ending else "intro"
	page = 0
	elapsed = 0.0
	closing = false
	skip_progress = 0.0
	skip_hint_time = 4.0 if ending else 0.0
	skip_pressed = false
	skip_armed = true
	panel.show()
	panel.queue_redraw()
	if ending:
		panel.modulate.a = 0.0
		var veil := create_tween()
		veil.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		veil.tween_property(panel,"modulate:a",1.0,2.1).set_trans(Tween.TRANS_SINE)
		await veil.finished
		mode = "intro"
	await intro_finished

func open_journal() -> void:
	if mode != "": return
	clear_discovery()
	journal_category = 0
	mode = "journal"
	region = 0
	selected = 0
	journal_scroll = 0
	for id in range(ENTRIES.size()):
		if found(id):
			selected = id
			region = int(id / 7.0)
			break
	ensure_journal_visible()
	get_tree().paused = true
	panel.show()
	panel.queue_redraw()

func _open_memory(id: int) -> void:
	clear_discovery()
	discovery_pending = id if not found(id) else -1
	selected = id
	mode = "reading"
	SaveManager.persistent_data[key_for(id)] = true
	SaveManager.persist_progress()
	get_tree().paused = true
	panel.show()
	panel.queue_redraw()
	if discovery_pending >= 0:
		var sound := AudioStreamPlayer.new()
		sound.stream = DISCOVERY_SOUND
		sound.bus = &"UI"
		sound.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(sound)
		sound.finished.connect(sound.queue_free)
		sound.play()
	else:
		AudioManager.play_ui(AudioManager.ui_confirm)

func clear_discovery() -> void:
	discovery_pending = -1
	toast_id = -1
	toast_time = 0.0
	if mode == "" and is_instance_valid(panel):
		panel.hide()
		panel.mouse_filter = Control.MOUSE_FILTER_STOP

func _process(delta: float) -> void:
	_update_remembrance(delta)
	if ending_active and mode.begins_with("intro"):
		ash_time += delta
		var target_heat := clampf((float(page)-4.0+minf(1,elapsed/page_length()))/3.75,0,1)
		if page>=4 and mode=="intro":
			AudioManager.awaken()
			target_heat=maxf(target_heat,0.42*smoothstep(1.9,4.6,AudioManager.music_player.get_playback_position()))
		heat = move_toward(heat,maxf(heat,target_heat),delta*0.36)
		panel.queue_redraw()
	if mode == "" and toast_time > 0.0:
		if get_tree().paused or SceneManager.is_transitioning:
			clear_discovery()
		else:
			toast_time = maxf(0.0, toast_time - delta)
			if toast_time == 0.0: clear_discovery()
			else: panel.queue_redraw()
	if mode == "intro":
		elapsed += delta
		if skip_pressed and skip_armed and Input.is_physical_key_pressed(KEY_ESCAPE):
			skip_hint_time = 3.0
			skip_progress = minf(SKIP_HOLD, skip_progress + delta)
			if skip_progress >= SKIP_HOLD:
				finish_intro()
		else:
			skip_hint_time = maxf(0.0, skip_hint_time - delta)
			skip_progress = 0.0
		if elapsed >= page_length() and not closing:
			advance_intro()
		panel.queue_redraw()
	elif mode != "":
		panel.queue_redraw()
	var scene := get_tree().current_scene
	# F6/direct scene launch fallback; campaign transitions call prepare_room before reveal.
	if not SceneManager.is_transitioning and not SaveManager.is_loading and is_instance_valid(scene) and scene != registered_scene:
		prepare_room(scene)

func prepare_room(scene: Node) -> void:
	if not is_instance_valid(scene) or scene == registered_scene: return
	registered_scene = scene
	marker = null
	current_id = -1
	var permanent := scene.get_node_or_null("NarrativeVestigio") as Node2D
	if is_instance_valid(permanent):
		marker = permanent
		current_id = marker.memory_id

func remembrance_key(id: int) -> String:
	return "remembrance:%02d" % (id+1)

func remembrance_found(id: int) -> bool:
	return bool(SaveManager.persistent_data.get(remembrance_key(id),false))

func remembrance_count() -> int:
	var total := 0
	for id in range(REMEMBRANCES.size()):
		if remembrance_found(id): total += 1
	return total

func remembrance_shown_key(id: int) -> String:
	return "remembrance:shown:%02d" % (id+1)

func has_sanctuary_memory(path: String) -> bool:
	for id in range(REMEMBRANCES.size()):
		if path != "res://levels/" + str(REMEMBRANCES[id][0]) + ".tscn": continue
		if id == 4 and not SaveManager.persistent_data.get("guardian:malgar_eclipse",false): return false
		return not remembrance_found(id)
	return false

func recover_at_sanctuary(origin: Node2D, player: Node2D) -> void:
	if mode != "" or SceneManager.is_transitioning or SaveManager.is_loading: return
	var path: String = SceneManager.get_current_scene_path()
	for id in range(REMEMBRANCES.size()):
		if path != "res://levels/" + str(REMEMBRANCES[id][0]) + ".tscn": continue
		if bool(SaveManager.persistent_data.get(remembrance_shown_key(id),false)) or remembrance_id == id: return
		if id == 4 and not bool(SaveManager.persistent_data.get("guardian:malgar_eclipse", false)): return
		SaveManager.persistent_data[remembrance_key(id)] = true
		clear_discovery()
		clear_remembrance()
		remembrance_id = id
		remembrance_delay = 0.0
		remembrance_time = float(REMEMBRANCES[id][3])*Preferences.duration
		remembrance_origin = origin
		remembrance_player = player
		remembrance_slot = SaveManager.current_slot
		remembrance_panel.show()
		remembrance_panel.queue_redraw()
		var sound := AudioStreamPlayer.new()
		sound.stream = DISCOVERY_SOUND
		sound.bus = &"UI"
		sound.pitch_scale = 0.82
		sound.volume_db = -3.0
		add_child(sound)
		sound.finished.connect(sound.queue_free)
		sound.play()
		return

func clear_remembrance() -> void:
	remembrance_id = -1
	remembrance_delay = 0.0
	remembrance_time = 0.0
	remembrance_origin = null
	remembrance_player = null
	remembrance_slot = -1
	if is_instance_valid(remembrance_panel): remembrance_panel.hide()

func _finish_remembrance() -> void:
	var key := remembrance_shown_key(remembrance_id)
	SaveManager.persistent_data[key] = true
	# Update only the saved presentation flag, never the player's checkpoint position.
	if SaveManager.has_active_checkpoint and SaveManager.current_slot == remembrance_slot and not SaveManager.is_loading:
		SaveManager.persist_progress()
	clear_remembrance()

func _update_remembrance(delta: float) -> void:
	if remembrance_id < 0: return
	if SaveManager.current_slot != remembrance_slot or SaveManager.is_loading:
		clear_remembrance()
		return
	if mode != "" or get_tree().paused or SceneManager.is_transitioning:
		remembrance_panel.hide()
		return
	var player := get_tree().get_first_node_in_group("Player") as Player
	if not is_instance_valid(player) or player.hp <= 0:
		clear_remembrance()
		return
	remembrance_player = player
	remembrance_time = maxf(0.0,remembrance_time-delta)
	if remembrance_time <= 0.0:
		_finish_remembrance()
		return
	remembrance_panel.show()
	remembrance_panel.queue_redraw()

func change_category(value: int) -> void:
	journal_category = clampi(value,0,1)
	selected = 0
	journal_scroll = 0

func ensure_journal_visible() -> void:
	if journal_category == 1:
		journal_scroll = 0
		return
	if selected < journal_scroll: journal_scroll = selected
	if selected >= journal_scroll+7: journal_scroll = selected-6
	journal_scroll = clampi(journal_scroll,0,ENTRIES.size()-7)

func journal_move(direction: int) -> void:
	var total := ENTRIES.size() if journal_category == 0 else REMEMBRANCES.size()
	selected = clampi(selected+direction,0,total-1)
	ensure_journal_visible()

func advance_intro() -> void:
	if closing: return
	if page < narration.size() - 1:
		page += 1
		elapsed = 0.0
	else:
		finish_intro()

func finish_intro() -> void:
	if closing or mode != "intro": return
	closing = true
	if ending_active and AudioManager.cue==-1:
		var king=AudioManager.boss_owner
		if is_instance_valid(king) and king.get("current_track")==5:
			var voice=king.players[king.active_slot]
			AudioManager.score(6,.18,voice.get_playback_position())
			king.fade_elegy()
	mode = "intro_wait"
	panel.queue_redraw()
	intro_finished.emit()

func dismiss_intro() -> void:
	if mode != "intro_wait": return
	mode = "intro_fade"
	var fade := create_tween()
	fade.tween_property(panel, "modulate:a", 0.0, 2.35 if ending_active else 0.45).set_trans(Tween.TRANS_SINE)
	await fade.finished
	panel.hide()
	ending_active = false
	panel.modulate.a = 1.0
	mode = ""
	closing = false

func close_overlay() -> void:
	var old := mode
	mode = ""
	panel.hide()
	if old == "reading":
		if not SceneManager.is_transitioning:
			get_tree().paused = false
			if discovery_pending >= 0:
				toast_id = discovery_pending
				toast_time = 3.8
				panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
				panel.show()
			discovery_pending = -1
	elif old == "journal":
		if not SceneManager.is_transitioning: get_tree().paused = false
		journal_closed.emit()

func change_region(value: int) -> void:
	region = clampi(value, 0, 1)
	selected = region * 7
	ensure_journal_visible()

func _on_transition() -> void:
	if SaveManager.is_loading: clear_remembrance()
	elif is_instance_valid(remembrance_panel): remembrance_panel.hide()
	clear_discovery()
	if mode in ["reading", "journal"]:
		mode = ""
		panel.hide()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and mode == "intro":
		skip_pressed = false
		skip_progress = 0.0

func _input(event: InputEvent) -> void:
	if Preferences.visible:return
	if mode.begins_with("intro"):
		if event is InputEventKey:
			var k: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
			if ending_active and mode == "intro" and (k in [KEY_ENTER,KEY_SPACE] or event.is_action_pressed("action")) and event.pressed and not event.echo and elapsed >= 0.4:
				advance_intro()
			if mode == "intro" and k == KEY_ESCAPE and not event.echo:
				if event.pressed:
					skip_pressed = true
					skip_hint_time = 3.0
				else:
					skip_pressed = false
					skip_progress = 0.0
					skip_armed = true
		get_viewport().set_input_as_handled()
		return
	if mode != "":
		if event is InputEventKey and event.pressed and not event.echo:
			var key: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
			get_viewport().set_input_as_handled()
			if mode == "reading":
				if key in [KEY_ENTER, KEY_SPACE, KEY_ESCAPE] or event.is_action_pressed("action"): close_overlay()
			elif mode == "journal":
				if key in [KEY_ESCAPE, KEY_BACKSPACE] or event.is_action_pressed("journal"): close_overlay()
				elif event.is_action_pressed("inventory"):
					close_overlay()
					PlayerStatus._open()
				elif event.is_action_pressed("map"):
					close_overlay()
					WorldMap._open()
				elif key == KEY_UP: journal_move(-1)
				elif key == KEY_DOWN: journal_move(1)
				elif key == KEY_TAB: change_category(1-journal_category)
				elif key == KEY_PAGEUP: journal_move(-7)
				elif key == KEY_PAGEDOWN: journal_move(7)
		elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			get_viewport().set_input_as_handled()
			var pos: Vector2 = event.position * Vector2(480,270) / panel.size
			if mode == "reading" and Rect2(145,210,190,40).has_point(pos): close_overlay()
			elif mode == "journal":
				if Rect2(364,238,95,22).has_point(pos): close_overlay()
				elif Rect2(29,14,83,19).has_point(pos):
					close_overlay()
					PlayerStatus._open()
				elif Rect2(115,14,52,19).has_point(pos):
					close_overlay()
					WorldMap._open()
				elif Rect2(22,39,436,22).has_point(pos): change_category(0 if pos.x < 240 else 1)
				elif Rect2(22,76,210,154).has_point(pos):
					var row := clampi(int((pos.y-76)/22),0,6)
					var id := journal_scroll+row if journal_category == 0 else row
					if id < (ENTRIES.size() if journal_category == 0 else REMEMBRANCES.size()): selected = id
				elif journal_category == 0 and Rect2(208,63,12,12).has_point(pos): journal_move(-7)
				elif journal_category == 0 and Rect2(220,63,12,12).has_point(pos): journal_move(7)
		elif mode == "journal" and event is InputEventMouseButton and event.pressed:
			if event.button_index == MOUSE_BUTTON_WHEEL_UP: journal_move(-1)
			elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN: journal_move(1)
			get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and (event.is_action_pressed("journal")):
		if WorldMap.owns_pause:
			WorldMap._close(false)
		elif PlayerStatus.opened:
			PlayerStatus._close(false)
		elif not WorldMap.can_open():
			return
		get_viewport().set_input_as_handled()
		open_journal()
		return
	if event.is_action_pressed("action") and not event.is_echo() and is_instance_valid(marker) and marker.near_player() and WorldMap.can_open():
		get_viewport().set_input_as_handled()
		_open_memory(current_id)
