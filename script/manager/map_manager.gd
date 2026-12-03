## MapManager - управление картой, маршрутом врагов и зонами строительства.
## Загружает конфигурацию из DataFactory и предоставляет доступ к точкам маршрута.
class_name MapManager
extends Node

var spawn_position: Vector2 = Vector2.ZERO
var waypoints: Array[Vector2] = []
var build_zones: Array[Rect2] = []
var base_position: Vector2 = Vector2.ZERO

func _ready() -> void:
	var level_config := DataFactory.create_level_config()
	spawn_position = level_config["spawn_position"]
	waypoints.assign(level_config["waypoints"])
	build_zones.assign(level_config["build_zones"])
	base_position = level_config["base_position"]


## Получить точку спавна.
func get_spawn_position() -> Vector2:
	return spawn_position


## Получить все waypoint-ы маршрута.
func get_waypoints() -> Array[Vector2]:
	return waypoints


## Получить waypoint по индексу.
func get_waypoint(index: int) -> Vector2:
	if index < 0 or index >= waypoints.size():
		return base_position
	return waypoints[index]


## Проверить, находится ли позиция в допустимой зоне строительства.
func is_build_zone(position: Vector2) -> bool:
	for zone in build_zones:
		if zone.has_point(position):
			return true
	return false


## Проверить, не пересекается ли позиция с другой башней.
func is_position_occupied(position: Vector2, exclude_tower: Node2D = null, radius: float = 30.0) -> bool:
	var towers := get_tree().get_nodes_in_group("towers")
	for tower in towers:
		if tower == exclude_tower:
			continue
		if tower.position.distance_to(position) < radius:
			return true
	return false


## Получить позицию базы.
func get_base_position() -> Vector2:
	return base_position


## Отрисовать debug-визуализацию (радиусы атаки, зоны строительства, маршрут).
#func draw_debug() -> void:
	## Зоны строительства
	#for zone in build_zones:
		#draw_rect(zone, Color(0.0, 1.0, 0.0, 0.15))
	#
	## Маршрут
	#if waypoints.size() > 1:
		#for i in range(waypoints.size() - 1):
			#draw_line(waypoints[i], waypoints[i + 1], Color(1.0, 1.0, 0.0, 0.4), 2.0)
		#
		## Точки маршрута
		#for wp in waypoints:
			#draw_circle(wp, 5.0, Color(1.0, 1.0, 0.0, 0.5))
