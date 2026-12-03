## EventBus - центральный менеджер событий для слабой связности между системами.
## Все игровые события проходят через этот узел.
extends Node


# --- Игровые события ---
signal enemy_spawned(enemy_id: String, position: Vector2)
signal enemy_dead(enemy_id: String, reward: int)
signal enemy_reached_base(damage: int)

signal tower_built(tower_id: String, position: Vector2)
signal tower_upgraded(tower_id: String, new_level: int)

signal resources_changed(amount: int)
signal resources_spent(amount: int)

signal wave_started(wave_number: int)
signal wave_completed(wave_number: int)
signal all_waves_completed()

signal base_hit(damage: int)
signal base_destroyed()

signal game_paused(paused: bool)
signal game_won()
signal game_lost()

signal build_requested(position: Vector2, tower_type: String)


# --- Экономические события (теперь обрабатываются EconomyManager) ---
## resources_changed.emit() вызывается EconomyManager с новым балансом
## resources_spent.emit() вызывается EconomyManager при списании
