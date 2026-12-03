## BuildSystem - система строительства и улучшения башен.
## Реализует TASK-050: размещение башни на карте с проверкой зон и ресурсов.
class_name BuildSystem
extends Node


## Сигнал успешного строительства (tower: TowerBase, position: Vector2)
signal tower_built(tower: TowerBase, position: Vector2)

## Сигнал неудачи строительства (reason: String)
signal build_failed(reason: String)

## Сигнал успешного улучшения (tower: TowerBase, new_level: int)
signal tower_upgraded(tower: TowerBase, new_level: int)


## Ссылки на зависимости
var economy_manager: EconomyManager = null
var map_manager: MapManager = null
var game_data: Dictionary = {}

## Текущий режим строительства
var is_building: bool = false
var selected_tower_type: String = ""

## Словарь конфигураций башен (загружается из DataFactory)
var tower_configs: Dictionary = {}


## Инициализация системы
func initialize(econ: EconomyManager, mgr: MapManager, data: Dictionary, configs: Dictionary) -> void:
	economy_manager = econ
	map_manager = mgr
	game_data = data
	tower_configs = configs


## Получить стоимость постройки башни
func get_build_cost(type: String) -> int:
	var cfg = tower_configs.get(type)
	if cfg:
		return cfg.get("build_cost", 0)
	return 0


## Запросить строительство башни
func request_build(type: String, position: Vector2) -> void:
	# Проверка режима строительства
	if not is_building or selected_tower_type != type:
		return
	
	var cfg = tower_configs.get(type)
	if not cfg:
		build_failed.emit("Неизвестный тип башни: " + type)
		return
	# Проверка ресурсов
	if not economy_manager.has_enough(cfg["build_cost"]):
		build_failed.emit("Недостаточно ресурсов")
		return
	# Проверка зоны строительства
	if not map_manager.is_build_zone(position):
		build_failed.emit("Недопустимая зона для строительства")
		return
	# Проверка занятости позиции
	if map_manager.is_position_occupied(position):
		build_failed.emit("Позиция занята")
		return
	# Списываем ресурсы
	if not economy_manager.try_spend(cfg["build_cost"]):
		build_failed.emit("Ошибка списания ресурсов")
		return
	
	# Строим башню
	var tower = _create_tower(type, position, cfg)
	get_parent().add_child(tower)
	tower_built.emit(tower, position)


## Создать экземпляр башни
func _create_tower(type: String, position: Vector2, cfg: Dictionary) -> TowerBase:
	var tower = TowerBase.new()
	tower.name = "Tower_" + type + "_" + str(int(position.x))
	tower.position = position
	tower.tower_type = type
	tower.build_cost = cfg.get("build_cost", 0)
	tower.attack_radius = cfg.get("attack_radius", 100.0)
	tower.damage = cfg.get("damage", 10.0)
	tower.fire_rate = cfg.get("fire_rate", 1.0)
	tower.damage_type = cfg.get("damage_type", "physical")
	tower.attack_type = cfg.get("attack_type", "single")
	tower.target_rule = cfg.get("target_rule", "first")
	tower.upgrade_costs.assign(cfg.get("upgrade_costs", []))
	tower.upgrade_multipliers = cfg.get("upgrade_multipliers", {})
	tower.projectile_speed = cfg.get("projectile_speed", 300.0)
	tower.projectile_path = cfg.get("projectile_path", "")
	tower.sprite_path = cfg.get("sprite_path", "")
	
	# Параметры slow-атаки
	tower.slow_effect = cfg.get("slow_effect", 0.0)
	tower.slow_duration = cfg.get("slow_duration", 0.0)
	
	tower.current_level = 1
	tower.add_to_group("towers")
	
	# Добавляем в данные игры
	game_data["towers"].append({"type": type, "position": position, "level": 1})
	
	return tower


## Улучшить башню
func upgrade_tower(tower: TowerBase) -> bool:
	var current_level = tower.current_level
	var max_level = tower.get_max_level()
	
	if current_level >= max_level:
		build_failed.emit("Башня достигла максимального уровня")
		return false
	
	var upgrade_cost = tower.get_upgrade_cost()
	if not economy_manager.has_enough(upgrade_cost):
		build_failed.emit("Недостаточно ресурсов для улучшения")
		return false
	
	if not economy_manager.try_spend(upgrade_cost):
		build_failed.emit("Ошибка списания ресурсов для улучшения")
		return false
	
	# Вызываем улучшение башни
	if not tower.upgrade():
		economy_manager.add(upgrade_cost)
		return false
	for entry in game_data.get("towers", []):
		if entry["position"] == tower.position:
			entry["level"] = tower.current_level
			break
	tower_upgraded.emit(tower, tower.current_level)
	
	return true


## Отменить строительство
func cancel_build() -> void:
	is_building = false
	selected_tower_type = ""


## Выбрать тип башни для строительства
func select_tower_type(type: String) -> void:
	selected_tower_type = type
	is_building = true


## Проверить можно ли построить башню в позиции (для визуальной обратной связи)
func can_build_at(position: Vector2, type: String) -> Dictionary:
	var result = {"can_build": false, "reason": ""}
	
	var cfg = tower_configs.get(type)
	if not cfg:
		result.reason = "Неизвестный тип башни"
		return result
	
	# Проверка ресурсов
	if not economy_manager.has_enough(cfg["build_cost"]):
		result.reason = "Недостаточно ресурсов"
		return result
	
	# Проверка зоны
	if not map_manager.is_build_zone(position):
		result.reason = "Недопустимая зона"
		return result
	
	# Проверка занятости
	if map_manager.is_position_occupied(position):
		result.reason = "Позиция занята"
		return result
	
	result.can_build = true
	return result
