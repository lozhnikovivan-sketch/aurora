## DataFactory - создаёт все конфигурационные данные для MVP.
## Используется вместо .tres файлов для быстрого прототипирования.
class_name DataFactory

static func create_tower_configs() -> Dictionary:
	var configs := {}
	
	# Пулемётная башня
	configs["machine_gun"] = {
		"id": "machine_gun",
		"display_name": "Пулемёт",
		"build_cost": 50,
		"attack_radius": 150.0,
		"damage": 8.0,
		"fire_rate": 4.0,
		"damage_type": "physical",
		"attack_type": "single",
		"upgrade_costs": [40, 60, 90],
		"upgrade_multipliers": {"damage": 1.5, "radius": 1.15, "fire_rate": 1.2},
		"target_rule": "first",
		"projectile_speed": 500.0,
		"projectile_path": "res://assets/sprites/projectiles/projectile_bullet.svg",
		"sprite_path": "res://assets/sprites/towers/tower_machine_gun.svg"
	}
	
	# Пушка
	configs["cannon"] = {
		"id": "cannon",
		"display_name": "Пушка",
		"build_cost": 100,
		"attack_radius": 200.0,
		"damage": 40.0,
		"fire_rate": 0.5,
		"damage_type": "physical",
		"attack_type": "area",
		"upgrade_costs": [80, 120, 160],
		"upgrade_multipliers": {"damage": 1.6, "radius": 1.1, "fire_rate": 1.15},
		"target_rule": "nearest",
		"projectile_speed": 300.0,
		"projectile_path": "res://assets/sprites/projectiles/projectile_cannon.svg",
		"sprite_path": "res://assets/sprites/towers/tower_cannon.svg"
	}
	
	# Замедляющая башня
	configs["slow"] = {
		"id": "slow",
		"display_name": "Замедлитель",
		"build_cost": 75,
		"attack_radius": 120.0,
		"damage": 3.0,
		"fire_rate": 1.0,
		"damage_type": "energy",
		"attack_type": "slow",
		"slow_effect": 0.5,  # Замедляет на 50%
		"slow_duration": 3.0,  # На 3 секунды
		"upgrade_costs": [50, 80, 120],
		"upgrade_multipliers": {"damage": 1.4, "radius": 1.2, "fire_rate": 1.2},
		"target_rule": "weakest",
		"projectile_speed": 400.0,
		"projectile_path": "res://assets/sprites/projectiles/projectile_bullet.svg",
		"sprite_path": "res://assets/sprites/towers/tower_slow.svg"
	}
	
	# Областная башня
	configs["area"] = {
		"id": "area",
		"display_name": "Область",
		"build_cost": 150,
		"attack_radius": 180.0,
		"damage": 25.0,
		"fire_rate": 0.8,
		"damage_type": "energy",
		"attack_type": "area",
		"upgrade_costs": [100, 150, 200],
		"upgrade_multipliers": {"damage": 1.5, "radius": 1.15, "fire_rate": 1.2},
		"target_rule": "nearest",
		"projectile_speed": 350.0,
		"projectile_path": "res://assets/sprites/projectiles/projectile_cannon.svg",
		"sprite_path": "res://assets/sprites/towers/tower_area.svg"
	}
	
	return configs


static func create_enemy_configs() -> Dictionary:
	var configs := {}
	
	configs["normal"] = {
		"id": "normal",
		"display_name": "Обычный",
		"max_hp": 50.0,
		"speed": 80.0,
		"base_damage": 10,
		"reward": 15,
		"armor_type": "none",
		"armor_reduction": 0.0,
		"sprite_path": "res://assets/sprites/enemies/enemy_normal.svg",
		"is_boss": false
	}
	
	configs["fast"] = {
		"id": "fast",
		"display_name": "Быстрый",
		"max_hp": 25.0,
		"speed": 150.0,
		"base_damage": 8,
		"reward": 20,
		"armor_type": "none",
		"armor_reduction": 0.0,
		"sprite_path": "res://assets/sprites/enemies/enemy_fast.svg",
		"is_boss": false
	}
	
	configs["heavy"] = {
		"id": "heavy",
		"display_name": "Тяжёлый",
		"max_hp": 150.0,
		"speed": 40.0,
		"base_damage": 15,
		"reward": 30,
		"armor_type": "none",
		"armor_reduction": 0.0,
		"sprite_path": "res://assets/sprites/enemies/enemy_heavy.svg",
		"is_boss": false
	}
	
	configs["armored"] = {
		"id": "armored",
		"display_name": "Бронированный",
		"max_hp": 80.0,
		"speed": 60.0,
		"base_damage": 12,
		"reward": 35,
		"armor_type": "physical",
		"armor_reduction": 0.5,
		"sprite_path": "res://assets/sprites/enemies/enemy_armored.svg",
		"is_boss": false
	}
	
	configs["boss"] = {
		"id": "boss",
		"display_name": "Босс",
		"max_hp": 800.0,
		"speed": 30.0,
		"base_damage": 30,
		"reward": 200,
		"armor_type": "physical",
		"armor_reduction": 0.3,
		"sprite_path": "res://assets/sprites/enemies/enemy_boss.svg",
		"is_boss": true
	}
	
	return configs


static func create_wave_configs(tower_configs: Dictionary, enemy_configs: Dictionary) -> Array:
	var waves := []
	
	# Волна 1: простые враги
	waves.append({
		"wave_number": 1,
		"enemies": [{"type": "normal", "count": 5, "interval": 1.5}],
		"completion_reward": 30,
		"hp_multiplier": 1.0,
		"speed_multiplier": 1.0,
		"has_boss": false
	})
	
	# Волна 2: быстрые враги
	waves.append({
		"wave_number": 2,
		"enemies": [{"type": "fast", "count": 8, "interval": 1.0}],
		"completion_reward": 40,
		"hp_multiplier": 1.1,
		"speed_multiplier": 1.0,
		"has_boss": false
	})
	
	# Волна 3: обычные + быстрые
	waves.append({
		"wave_number": 3,
		"enemies": [
			{"type": "normal", "count": 5, "interval": 1.5},
			{"type": "fast", "count": 4, "interval": 0.8}
		],
		"completion_reward": 50,
		"hp_multiplier": 1.2,
		"speed_multiplier": 1.0,
		"has_boss": false
	})
	
	# Волна 4: тяжёлые
	waves.append({
		"wave_number": 4,
		"enemies": [{"type": "heavy", "count": 4, "interval": 2.0}],
		"completion_reward": 50,
		"hp_multiplier": 1.3,
		"speed_multiplier": 1.0,
		"has_boss": false
	})
	
	# Волна 5: смешанная
	waves.append({
		"wave_number": 5,
		"enemies": [
			{"type": "normal", "count": 6, "interval": 1.2},
			{"type": "fast", "count": 5, "interval": 0.8},
			{"type": "heavy", "count": 2, "interval": 2.0}
		],
		"completion_reward": 60,
		"hp_multiplier": 1.4,
		"speed_multiplier": 1.05,
		"has_boss": false
	})
	
	# Волна 6: бронированные
	waves.append({
		"wave_number": 6,
		"enemies": [{"type": "armored", "count": 5, "interval": 1.5}],
		"completion_reward": 60,
		"hp_multiplier": 1.5,
		"speed_multiplier": 1.05,
		"has_boss": false
	})
	
	# Волна 7: смешанная сложная
	waves.append({
		"wave_number": 7,
		"enemies": [
			{"type": "fast", "count": 8, "interval": 0.7},
			{"type": "armored", "count": 4, "interval": 1.5},
			{"type": "heavy", "count": 3, "interval": 2.0}
		],
		"completion_reward": 70,
		"hp_multiplier": 1.6,
		"speed_multiplier": 1.1,
		"has_boss": false
	})
	
	# Волна 8: много врагов
	waves.append({
		"wave_number": 8,
		"enemies": [
			{"type": "normal", "count": 10, "interval": 1.0},
			{"type": "heavy", "count": 5, "interval": 1.5},
			{"type": "armored", "count": 3, "interval": 1.5}
		],
		"completion_reward": 80,
		"hp_multiplier": 1.8,
		"speed_multiplier": 1.1,
		"has_boss": false
	})
	
	# Волна 9: элитная
	waves.append({
		"wave_number": 9,
		"enemies": [
			{"type": "fast", "count": 10, "interval": 0.6},
			{"type": "armored", "count": 6, "interval": 1.2},
			{"type": "heavy", "count": 5, "interval": 1.5}
		],
		"completion_reward": 100,
		"hp_multiplier": 2.0,
		"speed_multiplier": 1.15,
		"has_boss": false
	})
	
	# Волна 10: босс + элита
	waves.append({
		"wave_number": 10,
		"enemies": [
			{"type": "armored", "count": 5, "interval": 1.5},
			{"type": "heavy", "count": 4, "interval": 1.5},
			{"type": "fast", "count": 8, "interval": 0.5},
			{"type": "boss", "count": 1, "interval": 0.0}
		],
		"completion_reward": 150,
		"hp_multiplier": 2.5,
		"speed_multiplier": 1.2,
		"has_boss": true
	})
	
	return waves


static func create_level_config() -> Dictionary:
	return {
		"spawn_position": Vector2(40, 360),
		"waypoints": [
			Vector2(40, 360),
			Vector2(200, 360),
			Vector2(200, 180),
			Vector2(450, 180),
			Vector2(450, 500),
			Vector2(700, 500),
			Vector2(700, 250),
			Vector2(950, 250),
			Vector2(950, 450),
			Vector2(1150, 450),
			Vector2(1150, 360),
			Vector2(1240, 360)
		],
		"build_zones": [
			Rect2(80, 280, 100, 80),
			Rect2(120, 80, 100, 80),
			Rect2(300, 280, 100, 80),
			Rect2(350, 80, 100, 80),
			Rect2(550, 100, 100, 80),
			Rect2(550, 350, 100, 80),
			Rect2(780, 150, 100, 80),
			Rect2(800, 350, 100, 80),
			Rect2(1000, 150, 100, 80),
			Rect2(1000, 350, 100, 80),
			Rect2(1050, 80, 100, 80),
			Rect2(1050, 520, 100, 80)
		],
		"base_position": Vector2(1240, 360),
		"base_max_hp": 100,
		"initial_resources": 200
	}
