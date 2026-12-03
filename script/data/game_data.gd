## GameData - глобальные данные игры, хранятся в meta основного узла.
## Содержит: текущую волну, HP базы, ресурсы, список башен.
class_name GameData

var current_wave: int = 0
var base_max_hp: int = 100
var base_hp: int = 100
var current_resources: int = 400
var initial_resources: int = 400
var towers: Array[Dictionary] = []
var level_id: String = "level_01"
var is_paused: bool = false
var game_speed: float = 1.0
var wave_completed_count: int = 0

func reset(wave_count: int = 10) -> void:
	current_wave = 0
	base_max_hp = 100
	base_hp = 100
	current_resources = initial_resources
	towers.clear()
	is_paused = false
	game_speed = 1.0
	wave_completed_count = 0

func to_dict() -> Dictionary:
	return {
		"current_wave": current_wave,
		"base_hp": base_hp,
		"base_max_hp": base_max_hp,
		"current_resources": current_resources,
		"towers": towers,
		"level_id": level_id,
		"wave_completed_count": wave_completed_count
	}

func from_dict(d: Dictionary) -> void:
	current_wave = d.get("current_wave", 0)
	base_hp = d.get("base_hp", 100)
	base_max_hp = d.get("base_max_hp", 100)
	current_resources = d.get("current_resources", 400)
	towers.assign(d.get("towers", []))
	level_id = d.get("level_id", "level_01")
	wave_completed_count = d.get("wave_completed_count", 0)
