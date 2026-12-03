## Game - основной контроллер игровой сцены Tower Defense.
## Интегрирует EconomyManager, BuildSystem и WaveManager.
extends Node2D


# --- Зависимости ---
var map_manager: MapManager = null
var economy_manager: EconomyManager = null
var build_system: BuildSystem = null
var wave_manager: WaveManager = null

# --- Состояние игры ---
var game_data: Dictionary = {}
var is_building: bool = false
var selected_tower_type: String = ""
var debug_mode: bool = false
var game_finished: bool = false
var tower_stats_label: Label = null

# --- UI элементы ---
var hud_hp_label: Label = null
var hud_resources_label: Label = null
var hud_wave_label: Label = null
var tower_buttons: Array[Button] = []

# --- Визуальная обратная связь (TASK-052) ---
var build_preview: ColorRect = null
var build_indicator: ColorRect = null
var current_build_position: Vector2 = Vector2.ZERO  # Позиция башни (центр зоны)

# --- Зона для обработки кликов ---
var build_area: Control = null

# --- UI панели башни (TASK-091) ---
var selected_tower: TowerBase = null
var tower_info_panel: PanelContainer = null
var tower_info_label: Label = null
var upgrade_tower_btn: Button = null
var sell_tower_btn: Button = null


func _ready():
	_init_game_data()
	map_manager = MapManager.new()
	add_child(map_manager)
	_setup_managers()
	_setup_background()
	_setup_build_preview()
	_setup_hud()
	_update_hud()
	_connect_event_bus()
	_restore_checkpoint()


func _setup_managers():
	# Создаём EconomyManager
	economy_manager = EconomyManager.new()
	add_child(economy_manager)
	economy_manager.initialize(game_data["current_resources"])
	
	# Создаём BuildSystem
	build_system = BuildSystem.new()
	add_child(build_system)
	var tower_configs = DataFactory.create_tower_configs()
	build_system.initialize(economy_manager, map_manager, game_data, tower_configs)
	
	# Создаём WaveManager
	wave_manager = WaveManager.new()
	add_child(wave_manager)
	var enemy_configs = DataFactory.create_enemy_configs()
	wave_manager.initialize(map_manager, economy_manager, game_data, tower_configs, enemy_configs)
	
	# Подключаем сигналы WaveManager
	wave_manager.wave_completed.connect(_on_wave_completed)
	wave_manager.all_waves_completed.connect(_on_game_won)


func _setup_background() -> void:
	# Создаём Control узел для обработки кликов по зелёным зонам
	build_area = Control.new()
	build_area.name = "BuildArea"
	build_area.size = Vector2(1400, 720)
	build_area.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(build_area)
	
	# Подключаем обработчик кликов
	build_area.gui_input.connect(_on_build_area_input)
	
	var bg := ColorRect.new()
	bg.size = Vector2(1400, 720)
	bg.color = Color(0.15, 0.35, 0.15)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	build_area.add_child(bg)
	var road := Line2D.new()
	road.width = 36.0
	road.default_color = Color(0.45, 0.35, 0.2)
	road.points = PackedVector2Array(map_manager.waypoints)
	add_child(road)

	# Зона базы (красная)
	var base_zone := ColorRect.new()
	base_zone.name = "BaseZone"
	base_zone.position = Vector2(1200, 300)
	base_zone.size = Vector2(180, 120)
	base_zone.color = Color(0.6, 0.1, 0.1, 0.3)
	base_zone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(base_zone)
	
	# Зоны строительства (зелёные)
	var build_zones := [
		Vector2(80, 280), Vector2(120, 80),
		Vector2(300, 280), Vector2(350, 80),
		Vector2(550, 100), Vector2(550, 350),
		Vector2(780, 150), Vector2(800, 350),
		Vector2(1000, 150), Vector2(1000, 350),
		Vector2(1050, 80), Vector2(1050, 520)
	]
	for zone_pos in build_zones:
		var zone := ColorRect.new()
		zone.name = "BuildZone_" + str(int(zone_pos.x))
		zone.position = zone_pos
		zone.size = Vector2(100, 80)
		zone.color = Color(0.1, 0.5, 0.1, 0.25)
		zone.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(zone)


func _setup_build_preview():
	# Создаём превью зоны строительства (TASK-052)
	build_preview = ColorRect.new()
	build_preview.size = Vector2(100, 80)
	build_preview.visible = false
	build_preview.color = Color(0, 1, 0, 0.3)
	build_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(build_preview)
	
	# Создаём индикатор позиции (квадрат)
	build_indicator = ColorRect.new()
	build_indicator.size = Vector2(10, 10)
	build_indicator.visible = false
	build_indicator.color = Color(1, 1, 1, 0.8)
	build_indicator.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(build_indicator)


func _connect_event_bus():
	# Подключаем EconomyManager к событиям (TASK-041)
	EventBus.enemy_reached_base.connect(_on_enemy_reached_base)
	economy_manager.resources_changed.connect(_on_resources_changed)
	
	# Подключаем WaveManager к событиям
	wave_manager.wave_started.connect(_on_wave_started)
	
	# Подключаем сигнал смерти врага к WaveManager
	# Жизненным циклом врагов управляет WaveManager.


func _init_game_data():
	var lc = DataFactory.create_level_config()
	game_data = {
		"current_wave": 0,
		"base_hp": lc["base_max_hp"],
		"base_max_hp": lc["base_max_hp"],
		"current_resources": lc["initial_resources"],
		"towers": [],
		"level_id": "level_01",
		"game_speed": 1.0,
		"wave_completed_count": 0
	}


func _process(delta):
	Engine.time_scale = game_data.get("game_speed", 1.0)
	# Башни обновляются собственным _process().
	# Enemy movement now in EnemyBase._process()
	# Projectiles now in ProjectileBase._process()
	
	# TASK-052: Обновление визуальной обратной связи при строительстве
	_update_build_preview()
	


func _update_build_preview():
	# TASK-052: Обновление превью при строительстве
	if game_finished or get_tree().paused or not is_building or selected_tower_type.is_empty():
		build_preview.visible = false
		build_indicator.visible = false
		return
	
	# Получаем позицию курсора
	var mouse_pos = get_local_mouse_position()
	
	# Находим ближайшую зону строительства (build_zones — это Array[Rect2])
	var nearest_zone := Rect2()
	var nearest_dist := INF
	
	for zone in map_manager.build_zones:
		var zone_center = zone.position + zone.size / 2.0
		var dist = mouse_pos.distance_to(zone_center)
		if dist < nearest_dist:
			nearest_dist = dist
			nearest_zone = zone
	
	# Проверяем можно ли построить в эту зону (проверяем центр зоны)
	var center_pos = nearest_zone.position + nearest_zone.size / 2.0
	var can_build = build_system.can_build_at(center_pos, selected_tower_type)
	current_build_position = center_pos
	
	if can_build.can_build:
		# Зелёная подсветка - можно строить
		build_preview.color = Color(0.2, 0.8, 0.2, 0.4)
		build_indicator.color = Color(0, 1, 0, 0.9)
	else:
		# Красная подсветка - нельзя строить
		build_preview.color = Color(0.8, 0.2, 0.2, 0.4)
		build_indicator.color = Color(1, 0, 0, 0.9)
	
	# Позиционируем превью по зоне
	build_preview.position = nearest_zone.position
	build_preview.size = nearest_zone.size
	build_preview.visible = true
	
	# Позиционируем индикатор в центре зоны
	build_indicator.position = center_pos - Vector2(5, 5)
	build_indicator.visible = true


func _unhandled_input(event):
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		_on_cancel_build()


func _on_build_area_input(event: InputEvent) -> void:
	if game_finished or get_tree().paused:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var point := get_local_mouse_position()
		if is_building:
			for zone in map_manager.build_zones:
				if zone.has_point(point):
					build_system.request_build(selected_tower_type, zone.get_center())
					return
		else:
			_check_tower_click(point)


func _setup_hud():
	# Создаём CanvasLayer для UI
	var canvas = get_node_or_null("UI") as CanvasLayer
	if not canvas:
		canvas = CanvasLayer.new()
		canvas.name = "UI"
		add_child(canvas)
	
	
	hud_hp_label = _mk_label(Vector2(15, 15), "HP: 100/100", Color(1, 0.3, 0.3), 22)
	canvas.add_child(hud_hp_label)
	
	hud_resources_label = _mk_label(Vector2(15, 45), "Ресурсы: 200", Color(1, 1, 0.3), 22)
	canvas.add_child(hud_resources_label)
	
	hud_wave_label = _mk_label(Vector2(15, 75), "Волна: 0/10", Color(0.3, 1, 0.3), 22)
	canvas.add_child(hud_wave_label)
	
	# Панель выбора башен (TASK-051)
	var panel = PanelContainer.new()
	panel.position = Vector2(15, 110)
	panel.size = Vector2(140, 280)
	canvas.add_child(panel)
	var vp = VBoxContainer.new()
	vp.size_flags_horizontal = Control.SIZE_FILL
	vp.size_flags_vertical = Control.SIZE_FILL
	panel.add_child(vp)
	
	var types = ["machine_gun", "cannon", "slow", "area"]
	var names = ["Пулемёт", "Пушка", "Замедл.", "Область"]
	var tower_configs = DataFactory.create_tower_configs()
	
	for i in range(types.size()):
		var btn = Button.new()
		var cost = tower_configs.get(types[i], {}).get("build_cost", 0)
		btn.text = names[i] + " (" + str(cost) + ")"
		btn.size = Vector2(130, 40)
		btn.pressed.connect(_on_tower_btn.bind(types[i]))
		vp.add_child(btn)
		tower_buttons.append(btn)
	
	# Кнопка запуска волны
	var swb = Button.new()
	swb.text = "Запустить волну"
	swb.name = "StartWaveButton"
	swb.size = Vector2(190, 50)
	swb.position = Vector2(1080, 15)
	swb.pressed.connect(_on_start_wave_pressed)
	canvas.add_child(swb)
	
	# Кнопка паузы
	var pb = Button.new()
	pb.text = "Пауза"
	pb.process_mode = Node.PROCESS_MODE_ALWAYS
	pb.size = Vector2(190, 40)
	pb.position = Vector2(1080, 75)
	pb.pressed.connect(_on_pause_pressed)
	canvas.add_child(pb)
	
	# Кнопка debug
	var db = Button.new()
	db.text = "Debug: OFF"
	db.size = Vector2(190, 35)
	db.position = Vector2(1080, 125)
	db.pressed.connect(_on_debug_pressed)
	canvas.add_child(db)
	
	# Кнопки скорости
	for m in [1.0, 2.0]:
		var sb = Button.new()
		sb.text = "x" + str(int(m))
		sb.size = Vector2(55, 35)
		sb.position = Vector2(1080 + (m - 1.0) * 60, 170)
		sb.pressed.connect(_on_speed_pressed.bind(m))
		canvas.add_child(sb)
	
	# Кнопка отмены строительства
	var cb = Button.new()
	cb.text = "Отмена"
	cb.size = Vector2(190, 35)
	cb.position = Vector2(1080, 215)
	cb.pressed.connect(_on_cancel_build)
	canvas.add_child(cb)
	
	# Панель информации о башне (TASK-091)
	_setup_tower_info_panel(canvas)


func _mk_label(pos, text, color, fs):
	var l = Label.new()
	l.text = text
	l.position = pos
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	return l


func _on_tower_btn(type: String):
	if game_finished or get_tree().paused:
		return
	print("[Game] _on_tower_btn: type=", type, " was_building=", is_building)
	# Переключение выбора башни
	if is_building and selected_tower_type == type:
		_on_cancel_build()
		print("[Game] Отмена строительства")
		return
	
	build_system.select_tower_type(type)
	selected_tower_type = type
	is_building = true
	print("[Game] Выбор башни: ", type, " is_building=", is_building)


func _on_cancel_build():
	build_system.cancel_build()
	is_building = false
	selected_tower_type = ""


func _build_tower(type: String, position: Vector2, cfg: Dictionary):
	var tower = build_system._create_tower(type, position, cfg)
	add_child(tower)
	EventBus.tower_built.emit(tower.name, position)


func _process_towers(delta):
	for tower in get_tree().get_nodes_in_group("towers"):
		if tower is TowerBase:
			tower._process(delta)


func _on_enemy_dead(reward: int):
	# TASK-041: Используем EconomyManager вместо прямого доступа к game_data
	economy_manager.add(reward)


func _on_enemy_reached_base(damage: int):
	game_data["base_hp"] = maxf(0, game_data["base_hp"] - damage)
	_update_hud()
	
	# Сообщаем WaveManager о достижении базы
	if wave_manager:
		wave_manager.on_enemy_reached_base(damage)
	
	if game_data["base_hp"] <= 0:
		_on_game_lost()


func _on_resources_changed(new_balance: int):
	game_data["current_resources"] = new_balance
	if is_instance_valid(selected_tower):
		_show_tower_info(selected_tower)
	# Обновление UI при изменении ресурсов
	_update_hud()


func _on_wave_started(wave_number: int):
	# Обновляем UI при начале волны
	_update_hud()


func _on_wave_completed(wave_number: int):
	if not game_finished and game_data["base_hp"] > 0 and wave_number < wave_manager.get_total_wave_count():
		var saver = preload("res://script/manager/save_manager.gd").new()
		add_child(saver)
		saver.save_game(game_data, map_manager)
		saver.queue_free()
	# Обновляем UI при завершении волны
	_update_hud()
	


func _on_start_wave_pressed():
	if wave_manager and not game_finished:
		wave_manager.start_next_wave()


func _on_game_won():
	if game_finished:
		return
	game_finished = true
	_on_cancel_build()
	wave_manager.reset_wave()
	for group in ["towers", "projectiles"]:
		for node in get_tree().get_nodes_in_group(group):
			node.set_process(false)
	EventBus.game_won.emit()
	hud_wave_label.text = "ПОБЕДА!"
	hud_wave_label.add_theme_color_override("font_color", Color(1, 1, 0))


func _on_game_lost():
	if game_finished:
		return
	game_finished = true
	_on_cancel_build()
	wave_manager.reset_wave()
	for group in ["towers", "projectiles"]:
		for node in get_tree().get_nodes_in_group(group):
			node.set_process(false)
	EventBus.base_destroyed.emit()
	EventBus.game_lost.emit()
	hud_wave_label.text = "ПОРАЖЕНИЕ!"
	hud_wave_label.add_theme_color_override("font_color", Color(1, 0, 0))


func _update_hud():
	if hud_hp_label:
		hud_hp_label.text = "HP: " + str(int(game_data["base_hp"])) + "/" + str(game_data["base_max_hp"])
	if hud_resources_label:
		# Используем EconomyManager для получения баланса
		hud_resources_label.text = "Ресурсы: " + str(economy_manager.get_balance())
	if hud_wave_label and not game_finished:
		hud_wave_label.text = "Волна: " + str(int(game_data["current_wave"])) + "/10"


func _on_pause_pressed():
	get_tree().paused = not get_tree().paused
	EventBus.game_paused.emit(get_tree().paused)


func _on_debug_pressed():
	debug_mode = not debug_mode


func _on_speed_pressed(m):
	Engine.time_scale = m
	game_data["game_speed"] = m


# ==================== TASK-090, TASK-091: Панель башни и улучшение ====================


func _setup_tower_info_panel(canvas: CanvasLayer):
	# Создаём панель информации о башне
	tower_info_panel = PanelContainer.new()
	tower_info_panel.size = Vector2(200, 180)
	tower_info_panel.position = Vector2(1080, 260)
	tower_info_panel.visible = false
	canvas.add_child(tower_info_panel)
	
	var vp = VBoxContainer.new()
	vp.size_flags_horizontal = Control.SIZE_FILL
	vp.size_flags_vertical = Control.SIZE_FILL
	vp.add_theme_constant_override("separation", 5)
	tower_info_panel.add_child(vp)
	
	# Название башни
	tower_info_label = Label.new()
	tower_info_label.text = "Выберите башню"
	tower_info_label.add_theme_font_size_override("font_size", 16)
	tower_info_label.size_flags_horizontal = Control.SIZE_FILL
	vp.add_child(tower_info_label)
	
	# Статистика
	var stats_label = Label.new()
	tower_stats_label = stats_label
	stats_label.text = "Урон: -\nСкорость: -\nРадиус: -\nУровень: -"
	stats_label.add_theme_font_size_override("font_size", 14)
	stats_label.size_flags_horizontal = Control.SIZE_FILL
	vp.add_child(stats_label)
	
	# Кнопка улучшения
	upgrade_tower_btn = Button.new()
	upgrade_tower_btn.text = "Улучшить"
	upgrade_tower_btn.size = Vector2(180, 35)
	upgrade_tower_btn.visible = false
	upgrade_tower_btn.pressed.connect(_on_upgrade_tower)
	vp.add_child(upgrade_tower_btn)


func _check_tower_click(pos: Vector2):
	# Проверяем клик по башне
	var towers = get_tree().get_nodes_in_group("towers")
	for tower in towers:
		if tower is TowerBase:
			var dist = pos.distance_to(tower.position)
			if dist < 30:  # Радиус выделения
				_select_tower(tower)
				return
	
	# Клик по пустому месту — сброс выделения
	_deselect_tower()


func _select_tower(tower: TowerBase):
	# Сбрасываем предыдущее выделение
	if selected_tower and selected_tower != tower:
		_deselect_tower()
	
	selected_tower = tower
	_show_tower_info(tower)


func _deselect_tower():
	if selected_tower:
		selected_tower = null
	_hide_tower_info()


func _show_tower_info(tower: TowerBase):
	if not tower_info_panel:
		return
	
	tower_info_panel.visible = true
	tower_info_label.text = tower.tower_type.to_pascal_case() + " (Ур. " + str(tower.current_level) + "/" + str(tower.get_max_level()) + ")"
	
	# Обновляем статистику
	var stats = tower.get_stats()
	var stats_text = "Урон: " + str(stats["damage"]) + "\nСкорость: " + str(roundf(stats["fire_rate"])) + "/с\nРадиус: " + str(int(stats["attack_radius"])) + "\nУровень: " + str(stats["level"]) + "/" + str(stats["max_level"])
	
	# Находим label статистики (второй в VBox)
	tower_stats_label.text = stats_text

	# Кнопка улучшения
	var upgrade_cost = tower.get_upgrade_cost()
	if upgrade_cost > 0:
		upgrade_tower_btn.text = "Улучшить (" + str(upgrade_cost) + ")"
		upgrade_tower_btn.visible = true
		upgrade_tower_btn.disabled = not economy_manager.has_enough(upgrade_cost)
	else:
		upgrade_tower_btn.text = "Макс. уровень"
		upgrade_tower_btn.visible = true
		upgrade_tower_btn.disabled = true


func _hide_tower_info():
	if tower_info_panel:
		tower_info_panel.visible = false
	if upgrade_tower_btn:
		upgrade_tower_btn.visible = false


func _on_upgrade_tower():
	if game_finished or get_tree().paused:
		return
	if not selected_tower:
		return
	
	print("[Game] Попытка улучшения башни: ", selected_tower.tower_type)
	var success = build_system.upgrade_tower(selected_tower)
	if success:
		print("[Game] Башня улучшена до уровня: ", selected_tower.current_level)
		_show_tower_info(selected_tower)  # Обновляем панель
	else:
		print("[Game] Улучшение не удалось")


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false


func _restore_checkpoint() -> void:
	if not get_tree().get_meta("load_saved_game", false):
		return
	get_tree().remove_meta("load_saved_game")
	var saver = preload("res://script/manager/save_manager.gd").new()
	add_child(saver)
	var saved: Dictionary = saver.load_game()
	saver.queue_free()
	if saved.is_empty():
		return
	var completed := clampi(int(saved.get("wave_completed_count", 0)), 0, wave_manager.get_total_wave_count() - 1)
	game_data["current_wave"] = completed
	game_data["wave_completed_count"] = completed
	game_data["base_max_hp"] = maxi(1, int(saved.get("base_max_hp", 100)))
	game_data["base_hp"] = clampi(int(saved.get("base_hp", 100)), 1, game_data["base_max_hp"])
	wave_manager.current_wave_number = completed
	economy_manager.initialize(int(saved.get("current_resources", 200)))
	for entry in saved.get("towers", []):
		if not entry is Dictionary:
			continue
		var type: String = entry.get("type", "")
		var point = entry.get("position", {})
		if not build_system.tower_configs.has(type) or not point is Dictionary:
			continue
		var pos := Vector2(float(point.get("x", 0)), float(point.get("y", 0)))
		if not map_manager.is_build_zone(pos) or map_manager.is_position_occupied(pos):
			continue
		var tower := build_system._create_tower(type, pos, build_system.tower_configs[type])
		add_child(tower)
		var level := clampi(int(entry.get("level", 1)), 1, tower.get_max_level())
		while tower.current_level < level:
			tower.upgrade()
		game_data["towers"][-1]["level"] = tower.current_level
	_update_hud()
