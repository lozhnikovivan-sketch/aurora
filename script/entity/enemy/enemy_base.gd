## EnemyBase - базовый класс врага.
## Обеспечивает движение по маршруту, получение урона, систему брони,
## и события смерти / достижения базы.
class_name EnemyBase
extends Node2D

signal enemy_dead(reward: int)
signal enemy_reached_base(damage: int)
signal health_changed(current_hp: float, max_hp: float)

## Состояние живости.
var is_alive: bool = true

## Характеристики врага.
var current_hp: float = 50.0
var max_hp: float = 50.0
var speed: float = 80.0
var reward: int = 15
var base_damage: int = 10
var current_waypoint_index: int = 0
var armor_type: String = "none"
var armor_reduction: float = 0.0

## Визуальные элементы.
var _sprite: Sprite2D = null
var _hp_bar: ColorRect = null

## Эффекты
var slow_effect: float = 0.0  # Множитель скорости (0-1), 0 = нет замедления
var slow_effect_timer: float = 0.0  # Время действия замедления

## Путь для движения (заполняется при спавне).
var _waypoints: Array[Vector2] = []


func _ready() -> void:
	_setup_visuals()


func _process(delta: float) -> void:
	if not is_alive:
		return
	
	# Обновляем эффект замедления
	if slow_effect > 0.0:
		slow_effect_timer -= delta
		if slow_effect_timer <= 0:
			slow_effect = 0.0
	
	_move(delta)


## Установить маршрут движения.
func set_path(waypoints: Array[Vector2]) -> void:
	_waypoints = waypoints


## Движение вдоль заданного пути.
func _move(delta: float) -> void:
	var remaining := maxf(0.0, speed * delta * (1.0 - slow_effect))
	while current_waypoint_index < _waypoints.size() - 1:
		var next_point := _waypoints[current_waypoint_index + 1]
		var distance := position.distance_to(next_point)
		if distance > remaining:
			position = position.move_toward(next_point, remaining)
			return
		position = next_point
		remaining -= distance
		current_waypoint_index += 1
	if not _waypoints.is_empty():
		_reach_base()


static func apply_armor(raw_damage: float, armor_type: String,
						damage_type: String, armor_reduction: float) -> float:
	if armor_type == "none" or armor_reduction <= 0.0:
		return raw_damage
	if armor_type == damage_type:
		return raw_damage * (1.0 - armor_reduction)
	return raw_damage


## Получить урон от башни.

func take_damage(amount: float, damage_type: String) -> void:
	if not is_alive:
		return

	var actual_damage := maxf(0.0, apply_armor(maxf(0.0, amount), armor_type, damage_type, clampf(armor_reduction, 0.0, 1.0)))
	current_hp = maxf(0.0, current_hp - actual_damage)
	health_changed.emit(current_hp, max_hp)
	_update_hp_bar()

	if current_hp <= 0.0:
		_check_death()


## Проверить смерть врага.
func _check_death() -> void:
	if current_hp <= 0.0 and is_alive:
		is_alive = false
		enemy_dead.emit(reward)


## Достигнуть базы.
func _reach_base() -> void:
	if not is_alive:
		return

	is_alive = false
	enemy_reached_base.emit(base_damage)


## Настроить визуальные элементы (спрайт + HPBar).
func _setup_visuals() -> void:
	if has_node("Sprite"):
		_sprite = $Sprite
	if has_node("HPBar"):
		_hp_bar = $HPBar


## Обновить полоску HP.
func _update_hp_bar() -> void:
	if not _hp_bar:
		return

	var hp_ratio := current_hp / max_hp if max_hp > 0.0 else 0.0
	_hp_bar.size.x = 40.0 * hp_ratio

	if hp_ratio < 0.3:
		_hp_bar.color = Color(1, 0, 0, 0.8)
	elif hp_ratio < 0.6:
		_hp_bar.color = Color(1, 1, 0, 0.8)
	else:
		_hp_bar.color = Color(0, 1, 0, 0.8)


## Применить эффект замедления
func apply_slow(effect: float, duration: float) -> void:
	# Эффект суммируется — берём максимальное значение
	slow_effect = maxf(slow_effect, clampf(effect, 0.0, 1.0))
	slow_effect_timer = maxf(slow_effect_timer, duration)
