extends Node
var music_volume: float = 0.35
var sfx_volume: float = 0.65
var music: AudioStreamPlayer
var players: Array[AudioStreamPlayer] = []
var sounds: Dictionary = {}
var last_play: Dictionary = {}
var cursor: int = 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for key in ["build", "attack", "impact", "death", "base", "wave", "complete", "error", "upgrade"]:
		sounds[key] = load("res://assets/audio/sfx/" + key + ".wav")
	for i in range(16):
		var player := AudioStreamPlayer.new()
		player.bus = "SFX"
		add_child(player)
		players.append(player)
	music = AudioStreamPlayer.new()
	music.bus = "Music"
	music.stream = load("res://assets/audio/music/ambient.wav")
	music.finished.connect(func(): music.play())
	add_child(music)
	load_settings()
	if DisplayServer.get_name() != "headless" and AudioServer.get_driver_name() != "Dummy":
		music.play()
	EventBus.tower_built.connect(func(_id: String, _point: Vector2): play_sfx("build"))
	EventBus.tower_upgraded.connect(func(_id: String, _level: int): play_sfx("upgrade"))
	EventBus.shot_fired.connect(func(_point: Vector2, _type: String): play_sfx("attack"))
	EventBus.projectile_hit.connect(func(_point: Vector2, _type: String): play_sfx("impact"))
	EventBus.enemy_dead.connect(func(_id: String, _reward: int): play_sfx("death"))
	EventBus.base_hit.connect(func(_amount: int): play_sfx("base"))
	EventBus.wave_started.connect(func(_wave: int): play_sfx("wave"))
	EventBus.wave_completed.connect(func(_wave: int): play_sfx("complete"))

func play_sfx(key: String) -> void:
	if DisplayServer.get_name() == "headless" or AudioServer.get_driver_name() == "Dummy" or not sounds.has(key) or sfx_volume <= 0.0:
		return
	var now := Time.get_ticks_msec()
	if now - int(last_play.get(key, -1000)) < 45:
		return
	last_play[key] = now
	var player := players[cursor % players.size()]
	cursor += 1
	player.stream = sounds[key]
	player.play()

func set_volume(type: String, value: float) -> void:
	var v := clampf(value, 0, 1)
	if type == "Music": music_volume = v
	else: sfx_volume = v
	var index := AudioServer.get_bus_index(type)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(v, 0.0001)))
	AudioServer.set_bus_mute(index, v == 0.0)

func save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("audio", "music", music_volume)
	config.set_value("audio", "sfx", sfx_volume)
	config.save("user://settings.cfg")

func load_settings() -> void:
	var config := ConfigFile.new()
	config.load("user://settings.cfg")
	set_volume("Music", float(config.get_value("audio", "music", 0.35)))
	set_volume("SFX", float(config.get_value("audio", "sfx", 0.65)))

func _exit_tree() -> void:
	if is_instance_valid(music):
		music.stop()
		music.stream = null
	for player in players:
		player.stop()
		player.stream = null
	sounds.clear()
