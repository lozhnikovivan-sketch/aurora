## TowerBase - базовый класс башни.
## Обнаруживает врагов в радиусе, выбирает цель, стреляет снарядами.
class_name TowerBase
extends Node2D

signal tower_upgraded(new_level: int)
signal tower_sold()

@export var tower_type: String = "machine_gun"
@export var build_cost: int = 50
@export var attack_radius: float = 150.0
@export var damage: float = 8.0
@export var fire_rate: float = 4.0
@export var damage_type: String = "physical"
@export var attack_type: String = "single"
@export var target_rule: String = "first"
@export var upgrade_costs: Array[int] = [40, 60, 90]
@export var upgrade_multipliers: Dictionary = {"damage": 1.5, "radius": 1.15, "fire_rate": 1.2}
@export var projectile_speed: float = 500.0
@export var projectile_path: String = ""
@export var sprite_path: String = ""

# Параметры slow-атаки
@export var slow_effect: float = 0.0  # Множитель замедления (0-1)
@export var slow_duration: float = 0.0  # Время действия замедления

var current_level: int = 1
var fire_cooldown: float = 0.0
var current_target: Node2D = null
var turret: Node2D = null
var detection_area: Area2D = null
var base_damage: float = 0.0
var base_fire_rate: float = 0.0
var base_radius: float = 0.0

var _debug_radius: bool = false


func _ready() -> void:
	base_damage = damage
	base_fire_rate = fire_rate
	base_radius = attack_radius
	_setup_visuals()
	_setup_detection()


func _process(delta: float) -> void:
	fire_cooldown = maxf(0.0, fire_cooldown - delta)
	_find_target()
	
	if current_target and current_target.is_alive:
		_aim_at_target()
	else:
		current_target = null
	
	if fire_cooldown <= 0.0 and current_target:
		_fire()


func _setup_visuals() -> void:
	if not sprite_path.is_empty():
		var sprite := get_node_or_null("Sprite") as Sprite2D
		if not sprite:
			sprite = Sprite2D.new()
			sprite.name = "Sprite"
			add_child(sprite)
		if ResourceLoader.exists(sprite_path):
			sprite.texture = load(sprite_path)
	turret = get_node_or_null("Turret") as Node2D
	detection_area = get_node_or_null("DetectionArea") as Area2D


func _setup_detection() -> void:
	if detection_area:
		var collision := detection_area.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if collision and collision.shape is CircleShape2D:
			collision.shape.radius = attack_radius
		detection_area.monitoring = true


func _find_target() -> void:
	var enemies := get_tree().get_nodes_in_group("enemies")
	var best_target: Node2D = null
	var best_score := -INF
	
	for enemy in enemies:
		if not enemy.is_alive:
			continue
		var dist = position.distance_to(enemy.position)
		if dist > attack_radius:
			continue
		
		var score := _calculate_target_score(enemy, dist)
		if score > best_score:
			best_score = score
			best_target = enemy
	
	current_target = best_target


func _calculate_target_score(enemy: Node2D, dist: float) -> float:
	match target_rule:
		"first":
			var next_index: int = mini(enemy.current_waypoint_index + 1, enemy._waypoints.size() - 1)
			var remaining := 0.0
			if next_index >= 0:
				remaining = enemy.position.distance_to(enemy._waypoints[next_index])
			return float(enemy.current_waypoint_index) * 100000.0 - remaining
		"weakest":
			return -float(enemy.current_hp)
		_:
			return -dist


func _aim_at_target() -> void:
	if turret:
		var angle = position.angle_to_point(current_target.position)
		turret.rotation = angle


func _fire() -> void:
	if not current_target or not current_target.is_alive:
		fire_cooldown = 1.0 / maxf(fire_rate, 0.001)
		return

	fire_cooldown = 1.0 / maxf(fire_rate, 0.001)

	# Создать снаряд
	var aoe_radius := attack_radius if attack_type == "area" else 0.0
	var slow_eff := slow_effect if attack_type == "slow" else 0.0
	var slow_dur := slow_duration if attack_type == "slow" else 0.0
	
	var projectile := _create_projectile()
	if projectile:
		projectile.launch(
			position, current_target, damage, damage_type,
			attack_type, aoe_radius, projectile_speed, _get_projectile_texture(),
			slow_eff, slow_dur
		)


func _create_projectile() -> Node2D:
	var proj := ProjectileBase.new()
	proj.add_to_group("projectiles")
	proj.name = "Projectile_" + str(Time.get_ticks_msec())
	get_parent().add_child(proj)
	return proj


func _get_projectile_texture() -> Texture2D:
	if projectile_path.is_empty() or not ResourceLoader.exists(projectile_path):
		return null
	return load(projectile_path) as Texture2D


func upgrade() -> bool:
	if current_level >= get_max_level():
		return false
	
	# Применить множители улучшений
	for key in upgrade_multipliers:
		match key:
			"damage":
				damage *= upgrade_multipliers[key]
			"radius":
				attack_radius *= upgrade_multipliers[key]
				_setup_detection()
			"fire_rate":
				fire_rate *= upgrade_multipliers[key]
			_:
				pass
	
	current_level += 1
	tower_upgraded.emit(current_level)
	return true


func get_upgrade_cost() -> int:
	if current_level >= get_max_level():
		return -1
	return upgrade_costs[current_level - 1]


func get_max_level() -> int:
	return upgrade_costs.size() + 1


func get_stats() -> Dictionary:
	return {
		"type": tower_type,
		"level": current_level,
		"max_level": get_max_level(),
		"damage": roundi(damage),
		"fire_rate": fire_rate,
		"attack_radius": attack_radius,
		"upgrade_cost": get_upgrade_cost()
	}


func _draw() -> void:
	if _debug_radius:
		draw_circle(Vector2.ZERO, attack_radius, Color(1.0, 0.0, 0.0, 0.15))
		draw_circle(Vector2.ZERO, attack_radius, Color(1.0, 0.0, 0.0, 0.5), false, 2.0)
