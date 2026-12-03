class_name ProjectilePool
extends ObjectPool

func _ready() -> void:
	add_to_group("projectile_pools")
	configure(preload("res://script/entity/projectile/projectile_base.gd"), 48)

func fire(origin: Vector2, target: EnemyBase, tower: TowerBase) -> ProjectileBase:
	var projectile := acquire() as ProjectileBase
	projectile.launch(origin, target, tower.damage, tower.damage_type, tower.attack_type,
		tower.aoe_radius, tower.projectile_speed, null, tower.slow_effect, tower.slow_duration)
	return projectile
