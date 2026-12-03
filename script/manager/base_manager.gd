class_name BaseManager
extends Node
signal health_changed(current: int, maximum: int)
signal base_destroyed()
var max_hp: int = 100
var current_hp: int = 100
var destroyed: bool = false

func initialize(maximum: int, health: int = -1) -> void:
	max_hp = maxi(1, maximum)
	current_hp = max_hp if health < 0 else clampi(health, 0, max_hp)
	destroyed = current_hp <= 0
	health_changed.emit(current_hp, max_hp)

func take_damage(amount: int) -> void:
	if destroyed or amount <= 0:
		return
	current_hp = maxi(0, current_hp - amount)
	destroyed = current_hp == 0
	health_changed.emit(current_hp, max_hp)
	EventBus.base_hit.emit(amount)
	if destroyed:
		base_destroyed.emit()
		EventBus.base_destroyed.emit()
