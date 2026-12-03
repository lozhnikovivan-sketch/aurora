## SaveManager - сохранение и загрузка игры.
extends Node

const SAVE_PATH = "user://tower_defense_save.dat"

func save_game(game_data: Dictionary, map_manager: MapManager) -> bool:
	var save_data = {
		"current_wave": game_data.get("current_wave", 0),
		"base_hp": game_data.get("base_hp", 100),
		"base_max_hp": game_data.get("base_max_hp", 100),
		"current_resources": game_data.get("current_resources", 200),
		"towers": _serialize_towers(map_manager),
		"level_id": game_data.get("level_id", "level_01"),
		"wave_completed_count": game_data.get("wave_completed_count", 0)
	}
	
	var file = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if not file:
		print("ERROR: Cannot open save file for writing")
		return false
	
	file.store_line(JSON.stringify(save_data))
	file.close()
	print("Game saved successfully")
	return true


func load_game() -> Dictionary:
	if not FileAccess.file_exists(SAVE_PATH):
		print("No save file found")
		return {}
	
	var file = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not file:
		print("ERROR: Cannot open save file for reading")
		return {}
	
	var line = file.get_line()
	file.close()
	
	var json = JSON.new()
	var error = json.parse(line)
	if error != OK:
		print("ERROR: Cannot parse save file")
		return {}
	
	if not json.data is Dictionary:
		return {}
	var data: Dictionary = json.data
	if not data.get("towers", []) is Array:
		return {}
	for key in ["current_wave", "wave_completed_count", "base_hp", "base_max_hp", "current_resources"]:
		var value = data.get(key, 0)
		if not (value is int or value is float):
			return {}
	return data


func _serialize_towers(map_manager: MapManager) -> Array:
	var towers = []
	for tower in get_tree().get_nodes_in_group("towers"):
		towers.append({
			"type": tower.tower_type,
			"position": {"x": tower.position.x, "y": tower.position.y},
			"level": tower.current_level
		})
	return towers


func delete_save() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(SAVE_PATH)
		print("Save file deleted")
