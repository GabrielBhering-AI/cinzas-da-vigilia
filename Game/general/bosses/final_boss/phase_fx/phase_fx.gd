extends Node2D
## Reuses the exact V39 approved layers, pivots, colors and frame durations.
const ROOT := "res://general/bosses/final_boss/phase_fx/"
const TINT = preload("res://general/bosses/final_boss/phase_fx/tint.gdshader")
const FINISH = preload("res://general/bosses/final_boss/phase_fx/boss_finish.gdshader")
static var catalog: Dictionary = {}
static var scenarios: Dictionary = {}
static var textures: Dictionary = {}
var items: Array = []
var origin := Vector2.ZERO
var center := Vector2(320,304)
var floor_y := 304.0
var finish_material: ShaderMaterial

func _ready() -> void:
	if catalog.is_empty():
		catalog = JSON.parse_string(FileAccess.get_file_as_string(ROOT+"index.json"))
		scenarios = JSON.parse_string(FileAccess.get_file_as_string(ROOT+"scenarios.json"))

# Prefetch the original atlases in the background, one request at a time.
# A phase can still start immediately if a very fast run outruns this queue.
var pending_keys: Array[String] = []
var loading_key := ""

func prepare_king() -> void:
	for group in ["3","4","5"]:
		for spec in scenarios[group].fx:
			var layers: Array = spec.get("parts",["ground","behind","front","glow"]) if spec.layer else ["combined"]
			for part in layers:
				var key := String(spec.n)+"_"+String(part)
				if catalog.has(key) and not textures.has(key) and not pending_keys.has(key):
					pending_keys.append(key)
	set_process(true)

func _process(_delta: float) -> void:
	if not loading_key.is_empty():
		var path := ROOT+loading_key+".png"
		var state := ResourceLoader.load_threaded_get_status(path)
		if state == ResourceLoader.THREAD_LOAD_IN_PROGRESS: return
		if state == ResourceLoader.THREAD_LOAD_LOADED:
			textures[loading_key]=ResourceLoader.load_threaded_get(path)
		loading_key=""
	while not pending_keys.is_empty():
		var key: String = pending_keys.pop_front()
		if textures.has(key): continue
		if ResourceLoader.load_threaded_request(ROOT+key+".png","Texture2D")==OK:
			loading_key=key
			return
	set_process(false)

func _exit_tree() -> void:
	if not loading_key.is_empty():
		ResourceLoader.load_threaded_get(ROOT+loading_key+".png")
		loading_key=""

func bind_skin(sprite: CanvasItem) -> void:
	finish_material = ShaderMaterial.new()
	finish_material.shader = FINISH
	sprite.material = finish_material

func skin(design: int, strength: float, t: float) -> void:
	if finish_material == null: return
	finish_material.set_shader_parameter("design",design)
	finish_material.set_shader_parameter("strength",strength)
	finish_material.set_shader_parameter("phase_time",t)

func clear() -> void:
	for item in items:
		var n: Sprite2D = item.sprite
		n.hide()
		n.queue_free()
	items.clear()

func load_group(group: int, start: float = -1.0, end: float = INF, omit_souls: bool = false) -> void:
	clear()
	for spec in scenarios[str(group)].fx:
		if float(spec.t) < start or float(spec.t) >= end: continue
		if omit_souls and spec.n == "soul_wisps": continue
		add_spec(spec)

func load_souls(final_form: bool = false) -> void:
	clear()
	var group := "5" if final_form else "4"
	for original in scenarios[group].fx:
		if original.n != "soul_wisps": continue
		if final_form and float(original.t) < 47.0: continue
		var spec: Dictionary = original.duplicate(true)
		spec.t = 0.0
		spec.d = 1000000.0
		spec.hold = true
		add_spec(spec)
		break

func add_spec(spec: Dictionary) -> void:
	var layers: Array = spec.get("parts", ["ground","behind","front","glow"]) if spec.layer else ["combined"]
	for part in layers:
		var k: String = String(spec.n)+"_"+String(part)
		if not catalog.has(k): continue
		var data: Dictionary = catalog[k]
		var fx := Sprite2D.new()
		if not textures.has(k): textures[k] = load(ROOT+k+".png")
		fx.texture = textures[k]
		fx.hframes = int(data.cols)
		fx.vframes = int(data.rows)
		fx.centered = false
		fx.offset = -Vector2(float(data.pivot[0]),float(data.pivot[1]))
		fx.scale = Vector2(float(spec.s[0]),float(spec.s[1]))
		fx.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		fx.z_as_relative = false
		fx.z_index = int(spec.z) if part == "combined" else (-2 if part == "ground" else (0 if part == "behind" else (4 if part == "front" else 5)))
		if part == "glow":
			var m := CanvasItemMaterial.new()
			m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
			m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
			fx.material = m
			fx.self_modulate = Color(spec.c)
		else:
			var m := ShaderMaterial.new()
			m.shader = TINT
			m.set_shader_parameter("hue",Color(spec.c))
			m.set_shader_parameter("recolor",0.0 if spec.c == "ffffff" else 1.0)
			fx.material = m
		fx.hide()
		add_child(fx)
		var total := 0.0
		for msec in data.ms: total += float(msec)*.001
		items.append({"sprite":fx,"data":data,"spec":spec,"part":part,"total":total})

func tick(t: float, at_boss: Vector2) -> void:
	for item in items:
		var node: Sprite2D = item.sprite
		var spec: Dictionary = item.spec
		var data: Dictionary = item.data
		var local := t-float(spec.t)
		var dur := float(spec.d)
		node.visible = local >= 0.0 and local < dur
		if not node.visible: continue
		var v := clampf(local/dur,0,1)*float(item.total)
		if spec.loop: v = fposmod(local,float(item.total))
		var sum_ms := 0.0
		var frame := int(data.count)-1
		for i in range(int(data.count)):
			sum_ms += float(data.ms[i])*.001
			if v < sum_ms:
				frame = i
				break
		node.frame = frame
		var at := at_boss
		match String(spec.target):
			"center": at = center
			"origin": at = origin
			"floor_craw": at = Vector2(at_boss.x,floor_y)
		if item.part == "ground": at.y = floor_y
		node.global_position = at+Vector2(float(spec.x),float(spec.y))
		var alpha: float = float(spec.a)*smoothstep(0.0,.13,local)*smoothstep(0.0,.33,dur-local)
		if spec.get("hold",false): alpha = float(spec.a)*smoothstep(0.0,.35,local)
		if item.part == "glow": alpha *= .48 * Preferences.flash
		if item.part == "front": alpha *= .86 * lerpf(.55,1.0,Preferences.flash)
		node.modulate.a = alpha
