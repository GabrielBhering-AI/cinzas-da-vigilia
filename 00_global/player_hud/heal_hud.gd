extends Control
const FRAME_EMPTY = preload("res://00_global/player_hud/vigil_hud_empty.png")
const FRAME_FULL = preload("res://00_global/player_hud/vigil_hud_full.png")
const FLASK_FULL = preload("res://00_global/player_hud/vigil_flask_full.png")
const FLASK_EMPTY = preload("res://00_global/player_hud/vigil_flask_empty.png")
const ESSENCE_FILL = preload("res://00_global/player_hud/vigil_essence_fill.png")
const CENTER := Vector2(25.125, 25.75)
const RADIUS := 14.75
var player: Player
var displayed_hp: float = -1.0
var displayed_essence: float = 0.0
var last_refill: int = 0
var last_hit: int = 0
var transfer_time: float = 0.0
var transfer_slot: int = -1
var hit_flash: float = 0.0
var clock: float = 0.0
func _ready() -> void:
	if is_instance_valid(player):
		displayed_hp = player.hp
		last_refill = player.essence_refill_serial
		last_hit = player.essence_hit_serial
func _process(delta: float) -> void:
	if not is_instance_valid(player):
		return
	clock += delta
	displayed_hp = move_toward(displayed_hp, player.hp, 25.0 * delta)
	if player.essence_refill_serial != last_refill:
		last_refill = player.essence_refill_serial
		transfer_slot = player.heal_charges - 1
		transfer_time = 0.54
		displayed_essence = 1.0
	if player.essence_hit_serial != last_hit:
		last_hit = player.essence_hit_serial
		hit_flash = 0.20
	if SaveManager.is_loading or SceneManager.is_transitioning or player.hp <= 0.0:
		transfer_time = 0.0
	if transfer_time > 0.0:
		transfer_time = maxf(0.0, transfer_time - delta)
		displayed_essence = clampf((transfer_time - 0.10) / 0.34, 0.0, 1.0)
	else:
		displayed_essence = move_toward(displayed_essence, player.get_essence_ratio(), 2.7 * delta)
	hit_flash = maxf(0.0, hit_flash - delta)
	queue_redraw()
func _flask_pos(i: int) -> Vector2:
	return Vector2(45 + 18 * i, 33.25)
func _draw() -> void:
	if not is_instance_valid(player):
		return
	draw_texture_rect(FRAME_EMPTY, Rect2(0, 0, 177.5, 63.5), false)
	var hp_ratio := clampf(displayed_hp / maxf(1.0, player.max_hp), 0.0, 1.0)
	var w := 125.75 * hp_ratio
	if w > 0.0:
		var region := Rect2(43, 15.5, w, 15.5)
		draw_texture_rect_region(FRAME_FULL, region, Rect2(region.position * 4.0, region.size * 4.0))
	if displayed_essence > 0.001:
		var fill_frame := clampi(roundi(displayed_essence * 50.0), 0, 50)
		var source := Rect2((fill_frame % 8) * 120, floori(float(fill_frame) / 8.0) * 120, 120, 120)
		draw_texture_rect_region(ESSENCE_FILL, Rect2(10.25, 10.75, 30.0, 30.0), source)
		var fill_y := CENTER.y + RADIUS - 2.0 * RADIUS * displayed_essence
		for i in range(5):
			var bx := CENTER.x + float((i * 7) % 17 - 8)
			var by := CENTER.y + 12.0 - fposmod(clock * (2.8 + i * 0.25) + i * 3.5, 24.0)
			if by >= fill_y + 1.5 and Vector2(bx, by).distance_to(CENTER) < RADIUS - 2.0:
				draw_circle(Vector2(bx, by), 0.38, Color(1.0, 0.92, 0.66, 0.75), true, -1.0, true)
	if hit_flash > 0.0:
		draw_arc(CENTER, 15.0, 0, TAU, 32, Color(1.0, 0.66, 0.23, hit_flash * 2.0), 1.0)
	for i in range(clampi(player.max_heal_charges, 1, 3)):
		var filled := i < player.heal_charges
		if transfer_time > 0.12 and i == transfer_slot:
			filled = false
		var pos := _flask_pos(i)
		draw_texture_rect(FLASK_FULL if filled else FLASK_EMPTY, Rect2(pos, Vector2(16.75, 29.5)), false)
	if transfer_time > 0.0 and transfer_slot >= 0 and transfer_slot < player.max_heal_charges:
		var t := 1.0 - transfer_time / 0.54
		var dest := _flask_pos(transfer_slot) + Vector2(8.375, 18)
		for j in range(5):
			var q := clampf(t - j * 0.06, 0.0, 1.0)
			var point := CENTER.lerp(dest, q) + Vector2(0, -sin(q * PI) * 9.0)
			draw_circle(point, 1.5 - j * 0.16, Color(1.0, 0.77, 0.32, 1.0 - j * 0.15))
		if transfer_time <= 0.12:
			draw_arc(dest, 9.0, 0, TAU, 24, Color(1.0, 0.75, 0.3, transfer_time / 0.12), 1.0)
	if player.heal_casting:
		var y := 63.0
		draw_rect(Rect2(45, y, 18 * player.max_heal_charges - 2, 3), Color("382626"))
		draw_rect(Rect2(45, y, (18 * player.max_heal_charges - 2) * player.heal_progress, 3), Color("efba64"))
