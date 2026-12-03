extends Node2D
var pool: ObjectPool
var life: float = 0.0
var duration: float = 0.4
var tint := Color.WHITE
var big: bool = false

func start(point: Vector2, color: Color, large: bool) -> void:
	position = point
	life = 0.0
	duration = 0.6 if large else 0.27
	tint = color
	big = large
	z_index = 10

func _process(delta: float) -> void:
	life += delta
	if life >= duration:
		pool.release(self)
	queue_redraw()

func _draw() -> void:
	var t := life / duration
	var radius := (10 + 46 * t) if big else (3 + 22 * t)
	draw_arc(Vector2.ZERO, radius, 0, TAU, 24, Color(tint, (1-t)*0.7), 2)
	for i in range(6):
		var angle := i * TAU / 6
		draw_circle(Vector2.RIGHT.rotated(angle) * radius * 0.7, 3*(1-t), Color(tint, 1-t))
