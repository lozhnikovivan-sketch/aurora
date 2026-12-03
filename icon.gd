extends Sprite2D
@export var speed: float = 500.0
var target_position: Vector2

func _ready() -> void:
	target_position = position
	
func _process(delta: float) -> void:
	position =position.move_toward(target_position, speed * delta)
	
func _input (event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		target_position = event.position
