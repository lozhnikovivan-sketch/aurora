class_name MapView
extends Node2D
var manager: MapManager
var config: Dictionary
var highlighted_zone: int = -1
var can_build: bool = true
var construction_mode: bool = false
var radius: float = 0.0
var debug_mode: bool = false
var base_flash: float = 0.0
var decor: Array[Vector2] = []

func _ready() -> void:
	config = DataFactory.create_level_config()
	var rng := RandomNumberGenerator.new()
	rng.seed = 128241
	for i in range(100):
		decor.append(Vector2(rng.randf_range(30, 1260), rng.randf_range(35, 690)))
	z_index = -10

func _process(delta: float) -> void:
	base_flash = maxf(0, base_flash - delta * 3)
	queue_redraw()

func _draw() -> void:
	if config.is_empty(): return
	draw_style_box(UIStyle.box(Color("172d2b"), Color("34483d"), 20), Rect2(0, 0, 1280, 720))
	for x in range(40, 1280, 40):
		draw_line(Vector2(x, 0), Vector2(x, 720), Color(0.65, 0.8, 0.65, 0.025))
	for y in range(40, 720, 40):
		draw_line(Vector2(0, y), Vector2(1280, y), Color(0.65, 0.8, 0.65, 0.025))
	for i in range(decor.size()):
		var point := decor[i]
		var n := float(i % 3)
		draw_line(point, point + Vector2(4, -5 - n * 2), Color("30463b"), 2)
		draw_line(point + Vector2(6, 0), point + Vector2(8, -5), Color("263e34"), 2)
	var points: PackedVector2Array = PackedVector2Array(config["waypoints"])
	draw_polyline(points, Color("0e211f"), 57, true)
	draw_polyline(points, Color("5a6651"), 43, true)
	draw_polyline(points, Color("74765b"), 2, true)
	for i in range(points.size()-1):
		var length := points[i].distance_to(points[i+1])
		for d in range(20, int(length)-10, 35):
			var p := points[i].move_toward(points[i+1], d)
			draw_circle(p, 2, Color("b6b18b"))
	var font := ThemeDB.fallback_font
	for i in range(config["build_zones"].size()):
		var zone: Rect2 = config["build_zones"][i]
		var center := zone.get_center()
		var occupied := manager != null and manager.is_position_occupied(center)
		var active := highlighted_zone == i and construction_mode and not occupied
		var tint := Color("72e4b1") if can_build else Color("ed947f")
		var stroke := tint if active else Color("567664")
		if active:
			draw_circle(center, radius, Color(tint, 0.06))
			draw_arc(center, radius, 0, TAU, 64, Color(tint, 0.4), 1.5)
		if not occupied:
			draw_style_box(UIStyle.box(Color("243e32") if not active else Color(tint, 0.15), stroke, 12), zone.grow(-4))
			draw_line(center - Vector2(8, 0), center + Vector2(8, 0), Color(stroke, 0.8), 2)
			draw_line(center - Vector2(0, 8), center + Vector2(0, 8), Color(stroke, 0.8), 2)
			draw_string(font, zone.position + Vector2(11, 19), "%02d" % (i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("8ba58c"))
		if debug_mode:
			draw_rect(zone, Color("72e4b1"), false, 1)
	var spawn: Vector2 = config["spawn_position"]
	draw_circle(spawn, 23, Color("624b3d"))
	draw_arc(spawn, 25, 0, TAU, 20, Color("e2b28c"), 2)
	draw_string(font, spawn + Vector2(-20, 52), "ВХОД", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("c5bb9d"))
	var base: Vector2 = config["base_position"]
	draw_circle(base, 40, Color("1c4c44"))
	draw_arc(base, 41, 0, TAU, 32, Color("72e4b1"), 2)
	var shape := PackedVector2Array([base+Vector2(-19,-23), base+Vector2(19,-23), base+Vector2(24,10), base+Vector2(0,29),base+Vector2(-24,10)])
	draw_colored_polygon(shape, Color("72e4b1") if base_flash <= 0 else Color("ef947f"))
	draw_line(base+Vector2(-11,-5), base+Vector2(11,-5), Color("1c4c44"), 5)
	draw_line(base+Vector2(0,-15), base+Vector2(0,10), Color("1c4c44"), 5)
	draw_string(font, base+Vector2(-22,65), "БАЗА", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("9cbca9"))
	if debug_mode:
		for p in points:
			draw_circle(p, 5, Color("ffcb78"))
