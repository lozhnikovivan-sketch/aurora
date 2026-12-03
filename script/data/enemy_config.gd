## EnemyConfig - конфигурация врага (Resource).
## Параметры: HP, скорость, урон базе, награда, тип брони, снижение урона.
extends Resource

@export var id: String = "default"
@export var display_name: String = "Враг"
@export var max_hp: float = 50.0
@export var speed: float = 80.0
@export var base_damage: int = 10
@export var reward: int = 25
@export var armor_type: String = "none"		# "none", "physical", "energy"
@export var armor_reduction: float = 0.0	# 0.0 = 0%, 0.5 = 50%
@export var sprite_path: String = ""
@export var is_boss: bool = false
