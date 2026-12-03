## ProjectileBase - базовый класс снаряда.
## Обеспечивает полёт к цели, коллизии с врагами,
## поддержку одиночных, area и slow-атак.
class_name ProjectileBase
extends Node2D


## Направлениe полёта.
var direction: Vector2 = Vector2.RIGHT

## Скорость полёта.
var speed: float = 400.0

## Параметры урона.
var damage: float = 10.0
var damage_type: String = "physical"

## Тип атаки: "single", "area" или "slow".
var attack_type: String = "single"

## Радиус area-атаки.
var aoe_radius: float = 0.0

## Параметры замедления (для slow-атаки)
var slow_effect: float = 0.0  # Множитель замедления (0-1)
var slow_duration: float = 0.0  # Время действия замедления

## Состояние живости.
var is_alive: bool = true

## Цель (для single-атаки).
var target: Node2D = null

## Пройденное расстояние.
var traveled: float = 0.0

## Общее расстояние полёта.
var total_distance: float = 0.0

## Визуальный спрайт.
var _sprite: Sprite2D = null


## Инициализация снаряда.
func launch(origin: Vector2, tgt: Node2D, dmg: float, dmg_type: String,
			at_type: String, aoe: float, spd: float, texture: Texture2D = null,
			slow_eff: float = 0.0, slow_dur: float = 0.0) -> void:
	position = origin
	target = tgt
	damage = dmg
	damage_type = dmg_type
	attack_type = at_type
	aoe_radius = aoe
	speed = spd
	slow_effect = slow_eff
	slow_duration = slow_dur
	is_alive = true
	traveled = 0.0

	if texture:
		_set_texture(texture)

	if target:
		direction = (target.position - origin).normalized()
		total_distance = origin.distance_to(target.position)
	else:
		direction = Vector2.RIGHT
		total_distance = 1000.0


func _process(delta: float) -> void:
	if not is_alive:
		return
	if not is_instance_valid(target) or not target.is_alive:
		_destroy()
		return
	var step := maxf(0.0, speed * delta)
	var distance := position.distance_to(target.position)
	direction = (target.position - position).normalized()
	rotation = direction.angle()
	position = position.move_toward(target.position, step)
	traveled += step
	if distance <= step + 5.0:
		if attack_type == "area":
			_hit_area()
		else:
			_hit_single(target)


func _hit_single(tgt: Node2D) -> void:
	if tgt.has_method("take_damage"):
		tgt.take_damage(damage, damage_type)
	
	# Применяем эффект замедления
	if attack_type == "slow" and tgt.has_method("apply_slow"):
		tgt.apply_slow(slow_effect, slow_duration)
	
	_destroy()


## Area-атака (урон по площади или замедление).
func _hit_area() -> void:
	var enemies := get_tree().get_nodes_in_group("enemies")
	for enemy in enemies:
		if enemy.is_alive and position.distance_to(enemy.position) <= aoe_radius:
			if enemy.has_method("take_damage"):
				enemy.take_damage(damage, damage_type)
			
			# Применяем замедление к области
			if attack_type == "slow" and enemy.has_method("apply_slow"):
				enemy.apply_slow(slow_effect, slow_duration)
	
	_destroy()


## Установить текстуру спрайта.
func _set_texture(texture: Texture2D) -> void:
	if not _sprite:
		_sprite = Sprite2D.new()
		_sprite.name = "Sprite"
		add_child(_sprite)
	_sprite.texture = texture


## Уничтожить снаряд.
func _destroy() -> void:
	is_alive = false
	queue_free()
