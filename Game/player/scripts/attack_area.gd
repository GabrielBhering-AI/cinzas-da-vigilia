@icon( "res://general/icons/attack_area.svg" )
class_name AttackArea extends Area2D

@export var damage : float = 1
var activation_id: int = 0
var essence_targets: Dictionary = {}
# Training props use the full visible sword arc, independently of enemy damage.
var _training_targets: Dictionary = {}
var _training_shape := RectangleShape2D.new()
# Nontransparent bounds of the eight 128x128 weapon_smears.png frames,
# in centered Sprite2D local coordinates (before horizontal mirroring).
const TRAINING_ARC_RECTS: Array[Rect2] = [
	Rect2(-49, -10, 84, 23), Rect2(-14, -23, 56, 31),
	Rect2(-28, -25, 71, 29), Rect2(0, -25, 43, 29),
	Rect2(-49, -24, 84, 23), Rect2(-14, -20, 56, 31),
	Rect2(-28, -15, 71, 29), Rect2(0, -15, 43, 29)
]

func _ready() -> void:
	body_entered.connect( _on_body_entered )
	area_entered.connect( _on_body_entered )
	visible = false
	monitorable = false
	monitoring = false
	pass



func _on_body_entered(body: Node2D) -> void:
	if body is DamageArea:
		var damage_area := body as DamageArea
		# Player sword handles training props separately, once per combo strike.
		if damage_area.is_in_group("TrainingDummyDamage") and get_parent() is Player:
			return
		if not _can_hit_damage_area(damage_area):
			return
		damage_area.take_damage(self)
		pass
	pass



func _can_hit_damage_area(damage_area: DamageArea) -> bool:
	if damage_area == null or not is_instance_valid(damage_area):
		return false
	var owner := get_parent()
	var target_owner := damage_area.get_parent()
	var query := PhysicsRayQueryParameters2D.create(global_position, damage_area.global_position)
	query.collide_with_areas = false
	query.collide_with_bodies = true
	query.exclude = [self]
	if is_instance_valid(owner):
		query.exclude.append(owner)
	if is_instance_valid(target_owner):
		query.exclude.append(target_owner)
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return true
	var collider := hit.get("collider") as Node
	if collider == null:
		return true
	if is_instance_valid(owner) and (collider == owner or owner.is_ancestor_of(collider)):
		return true
	if is_instance_valid(target_owner) and (collider == target_owner or target_owner.is_ancestor_of(collider)):
		return true
	return false



func activate(duration: float = 0.1) -> void:
	set_activate(true)

	var this_activation: int = activation_id

	await get_tree().create_timer(duration).timeout

	if this_activation == activation_id:
		set_activate(false)


func set_activate(value: bool = true) -> void:
	activation_id += 1
	essence_targets.clear()
	monitoring = value
	visible = value



func flip( direction_x : float ) -> void:
	if direction_x > 0:
		scale.x = 1
	elif direction_x < 0:
		scale.x = -1
	pass

# Only sword owned by Player; at most one essence reward per target per swing.
func confirm_enemy_damage(enemy: Node, actual_damage: float) -> void:
	if actual_damage <= 0.0 or not is_instance_valid(enemy):
		return
	var player := get_parent() as Player
	if player == null or self != player.attack_area:
		return
	var id := enemy.get_instance_id()
	if essence_targets.has(id):
		return
	essence_targets[id] = true
	player.gain_heal_essence()


func begin_training_swing() -> void:
	_training_targets.clear()


func check_training_swing(sword: Sprite2D, sword_frame: int) -> void:
	if not is_instance_valid(sword) or not sword.is_visible_in_tree():
		return
	if sword_frame < 0 or sword_frame >= TRAINING_ARC_RECTS.size():
		return
	var rect: Rect2 = TRAINING_ARC_RECTS[sword_frame]
	var center := rect.get_center()
	if sword.flip_h:
		center.x = -center.x
	if sword.flip_v:
		center.y = -center.y
	_training_shape.size = rect.size
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = _training_shape
	query.transform = sword.global_transform * Transform2D(0.0, center)
	query.collision_mask = 32
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var space := get_world_2d().direct_space_state
	for result in space.intersect_shape(query, 64):
		var target := result.get("collider") as DamageArea
		if not is_instance_valid(target) or not target.is_in_group("TrainingDummyDamage"):
			continue
		var id := target.get_instance_id()
		if _training_targets.has(id):
			continue
		# Check line of sight to the actual body, not the dummy's floor pivot.
		var ray := PhysicsRayQueryParameters2D.create(global_position, target.global_position, 3)
		ray.collide_with_areas = false
		ray.collide_with_bodies = true
		if not space.intersect_ray(ray).is_empty():
			continue
		_training_targets[id] = true
		target.take_damage(self)
