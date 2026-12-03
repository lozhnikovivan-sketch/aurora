## TowerConfig - конфигурация башни (Resource).
## Параметры: стоимость, радиус, урон, скорострельность, тип урона, тип атаки, правило выбора цели.
extends Resource

@export var id: String = "default"
@export var display_name: String = "Башня"
@export var build_cost: int = 100
@export var attack_radius: float = 150.0
@export var damage: float = 10.0
@export var fire_rate: float = 2.0			# атак в секунду
@export var damage_type: String = "physical"	# "physical", "energy"
@export var attack_type: String = "single"	# "single", "area"
@export var upgrade_costs: Array[int] = [80, 120, 180]
@export var upgrade_multipliers: Dictionary = {"damage": 1.5, "radius": 1.2, "fire_rate": 1.2}
@export var target_rule: String = "first"	# "first", "nearest", "weakest"
@export var projectile_speed: float = 400.0
@export var projectile_path: String = ""
@export var sprite_path: String = ""
