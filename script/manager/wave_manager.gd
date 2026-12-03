## WaveManager - управление волнами врагов.
## Реализует TASK-060, TASK-061, TASK-063:
## - Расписание спавна врагов
## - Состояния волны (ожидание → спавн → активная → завершение)
## - Усиление врагов по волнам (HP, скорость)
class_name WaveManager
extends Node


## Состояния волны
enum WaveState {
	IDLE,       # Ожидание запуска
	SPAWNING,   # Идёт спавн врагов
	ACTIVE,     # Враги идут к базе
	COMPLETE    # Волна завершена
}


## Сигналы состояния волны
signal wave_started(wave_number: int)
signal wave_completed(wave_number: int)
signal all_waves_completed()
signal wave_state_changed(state: WaveState, wave_number: int)


## Текущее состояние волны
var current_state: WaveState = WaveState.IDLE

## Номер текущей волны (1-10)
var current_wave_number: int = 0

## Ссылки на зависимости
var map_manager: MapManager = null
var economy_manager: EconomyManager = null
var game_data: Dictionary = {}

## Конфигурации (загружаются из DataFactory)
var tower_configs: Dictionary = {}
var enemy_configs: Dictionary = {}
var wave_configs: Array = []

## Активные враги на текущей волне
var active_enemies: Array = []

## Таймеры спавна для текущей волны
var _spawn_timers: Array[Timer] = []
var _pending_spawns: int = 0

## Множители усиления для текущей волны
var _current_hp_multiplier: float = 1.0
var _current_speed_multiplier: float = 1.0


## Инициализация WaveManager
func initialize(
	mgr: MapManager,
	econ: EconomyManager,
	data: Dictionary,
	tower_cfgs: Dictionary,
	enemy_cfgs: Dictionary
) -> void:
	map_manager = mgr
	economy_manager = econ
	game_data = data
	tower_configs = tower_cfgs
	enemy_configs = enemy_cfgs
	wave_configs = DataFactory.create_wave_configs(tower_cfgs, enemy_cfgs)


## Запустить волну (вызывается из UI)
func start_wave(wave_number: int) -> void:
	# Проверка валидности
	if wave_number < 1 or wave_number > wave_configs.size():
		print("WaveManager: Недопустимый номер волны: ", wave_number)
		return
	
	if current_state != WaveState.IDLE:
		print("WaveManager: Волна уже активна, состояние: ", current_state)
		return
	
	# Сохраняем номер волны
	current_wave_number = wave_number
	
	# Получаем конфигурацию волны
	var wc = wave_configs[wave_number - 1]
	
	# Устанавливаем множители усиления
	_current_hp_multiplier = wc.get("hp_multiplier", 1.0)
	_current_speed_multiplier = wc.get("speed_multiplier", 1.0)
	
	# Обновляем состояние игры
	game_data["current_wave"] = wave_number
	
	# Переходим в состояние спавна
	_change_state(WaveState.SPAWNING)
	
	# Сигнал начала волны
	wave_started.emit(wave_number)
	EventBus.wave_started.emit(wave_number)
	
	# Запускаем спавн врагов
	_spawn_wave(wc)


## Запустить следующую волну
func start_next_wave() -> void:
	var next_wave = current_wave_number + 1
	if next_wave <= wave_configs.size():
		start_wave(next_wave)


## Проверить, активна ли волна (есть ли живые враги)
func is_wave_active() -> bool:
	return current_state == WaveState.SPAWNING or current_state == WaveState.ACTIVE


## Проверить, есть ли живые враги
func has_active_enemies() -> bool:
	for enemy in active_enemies:
		if enemy is EnemyBase and enemy.is_alive:
			return true
	return false


## Получить количество живых врагов
func get_active_enemy_count() -> int:
	var count = 0
	for enemy in active_enemies:
		if enemy is EnemyBase and enemy.is_alive:
			count += 1
	return count


## Получить текущий номер волны
func get_current_wave_number() -> int:
	return current_wave_number


## Получить общее количество волн
func get_total_wave_count() -> int:
	return wave_configs.size()


## Проверить, завершены ли все волны
func are_all_waves_completed() -> bool:
	return current_wave_number >= wave_configs.size() and current_state == WaveState.COMPLETE


## Обработать событие смерти врага
func on_enemy_dead(enemy: EnemyBase) -> void:
	active_enemies.erase(enemy)
	if _pending_spawns == 0 and current_state == WaveState.ACTIVE and not has_active_enemies():
		_complete_wave()


func on_enemy_reached_base(damage: int) -> void:
	# Урон базе обрабатывается в game.gd
	pass


## Сбросить состояние волны (для рестарта/паузы)
func reset_wave() -> void:
	# Останавливаем все таймеры
	for timer in _spawn_timers:
		if timer and timer.is_inside_tree():
			timer.stop()
			timer.queue_free()
	_spawn_timers.clear()
	
	# Удаляем всех активных врагов
	for enemy in active_enemies:
		if enemy and enemy.is_inside_tree():
			enemy.queue_free()
	active_enemies.clear()
	
	# Сбрасываем состояние
	_pending_spawns = 0
	current_state = WaveState.IDLE
	current_wave_number = 0
	_current_hp_multiplier = 1.0
	_current_speed_multiplier = 1.0


# ==================== Внутренние методы ====================


## Изменить состояние волны
func _change_state(new_state: WaveState) -> void:
	current_state = new_state
	wave_state_changed.emit(new_state, current_wave_number)
	
	# Логирование для отладки
	match new_state:
		WaveState.IDLE:
			print("WaveManager: Ожидание запуска волны ", current_wave_number)
		WaveState.SPAWNING:
			print("WaveManager: Спавн волны ", current_wave_number, " (HP x", _current_hp_multiplier, ", Speed x", _current_speed_multiplier, ")")
		WaveState.ACTIVE:
			print("WaveManager: Активная волна ", current_wave_number, " - живых врагов: ", get_active_enemy_count())
		WaveState.COMPLETE:
			print("WaveManager: Волна ", current_wave_number, " завершена")


## Запустить спавн врагов по конфигурации волны
func _spawn_wave(wave_config: Dictionary) -> void:
	_pending_spawns = 0
	for group in wave_config.get("enemies", []):
		_pending_spawns += maxi(0, int(group.get("count", 1)))
	for group in wave_config.get("enemies", []):
		var type: String = group.get("type", "normal")
		var cfg: Dictionary = enemy_configs.get(type, {})
		for i in range(maxi(0, int(group.get("count", 1)))):
			var timer := Timer.new()
			timer.one_shot = true
			timer.wait_time = maxf(0.001, i * float(group.get("interval", 1.0)))
			timer.timeout.connect(func():
				_spawn_timers.erase(timer)
				timer.queue_free()
				_pending_spawns -= 1
				_spawn_single_enemy(type, cfg, _current_hp_multiplier, _current_speed_multiplier)
				if _pending_spawns == 0:
					_change_state(WaveState.ACTIVE)
					if not has_active_enemies():
						_complete_wave()
			)
			add_child(timer)
			_spawn_timers.append(timer)
			timer.start()
	if _pending_spawns == 0:
		_change_state(WaveState.ACTIVE)
		_complete_wave()


func _spawn_single_enemy(type: String, cfg: Dictionary, hpm: float, spm: float) -> void:
	var enemy = EnemyBase.new()
	enemy.name = "Enemy_" + type + "_" + str(int(Time.get_ticks_msec()))
	enemy.position = map_manager.spawn_position
	enemy.set_path(map_manager.get_waypoints())
	
	# Применяем множители усиления
	enemy.max_hp = cfg.get("max_hp", 50.0) * hpm
	enemy.current_hp = enemy.max_hp
	enemy.speed = cfg.get("speed", 80.0) * spm
	enemy.base_damage = cfg.get("base_damage", 10)
	enemy.reward = cfg.get("reward", 15)
	enemy.armor_type = cfg.get("armor_type", "none")
	enemy.armor_reduction = cfg.get("armor_reduction", 0.0)
	enemy.is_alive = true
	
	# Визуальные элементы
	var sprite = Sprite2D.new()
	sprite.name = "Sprite"
	var spath = cfg.get("sprite_path", "")
	if not spath.is_empty():
		var tex = load(spath)
		if tex:
			sprite.texture = tex
	enemy.add_child(sprite)
	
	var hp_bar = ColorRect.new()
	hp_bar.name = "HPBar"
	hp_bar.size = Vector2(40, 5)
	hp_bar.position = Vector2(-20, -25)
	hp_bar.color = Color(0, 1, 0, 0.8)
	enemy.add_child(hp_bar)
	
	# Добавляем в группу и список
	enemy.add_to_group("enemies")
	active_enemies.append(enemy)
	
	# Подключаем сигнал смерти врага к WaveManager
	enemy.enemy_dead.connect(func(reward: int):
		economy_manager.add(reward)
		EventBus.enemy_dead.emit(type, reward)
		on_enemy_dead(enemy)
		enemy.queue_free()
	)
	enemy.enemy_reached_base.connect(func(damage: int):
		EventBus.enemy_reached_base.emit(damage)
		on_enemy_dead(enemy)
		enemy.queue_free()
	)
	get_parent().add_child(enemy)
	EventBus.enemy_spawned.emit(type, enemy.position)

	print("WaveManager: Спавн врага ", type, " (HP: ", enemy.max_hp, ")")


## Проверить, есть ли живые враги (внутренняя проверка)
func _has_alive_enemies() -> bool:
	for enemy in active_enemies:
		if enemy is EnemyBase and enemy.is_alive:
			return true
	return false


## Завершить волну
func _complete_wave() -> void:
	if current_state != WaveState.ACTIVE or _pending_spawns > 0 or has_active_enemies():
		return
	_change_state(WaveState.COMPLETE)
	
	# Награда за волну
	var wc = wave_configs[current_wave_number - 1]
	var completion_reward = wc.get("completion_reward", 50)
	economy_manager.add(completion_reward)
	
	game_data["wave_completed_count"] += 1
	
	# Сигнал завершения
	wave_completed.emit(current_wave_number)
	EventBus.wave_completed.emit(current_wave_number)
	
	print("WaveManager: Награда за волну: ", completion_reward)
	
	# Проверяем, все ли волны завершены
	if current_wave_number >= wave_configs.size():
		all_waves_completed.emit()
		EventBus.all_waves_completed.emit()
		print("WaveManager: Все волны завершены!")
	else:
		_change_state(WaveState.IDLE)

