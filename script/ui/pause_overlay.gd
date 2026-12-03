extends Control
signal resume_requested()
signal save_requested()
signal menu_requested()
var message: Label

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	size = Vector2(1440, 900)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.05, 0.06, 0.91)
	dim.size = size
	add_child(dim)
	UIStyle.panel(self, Rect2(430, 110, 580, 685))
	UIStyle.label(self, "ПАУЗА", Rect2(480, 148, 480, 70), 48)
	UIStyle.label(self, "Оборона ждёт вашего приказа", Rect2(480, 228, 480, 40), 21, UIStyle.MUTED)
	UIStyle.button(self, "Продолжить", Rect2(480, 299, 480, 68), func(): resume_requested.emit(), true)
	UIStyle.button(self, "Сохранить игру", Rect2(480, 385, 480, 64), func(): save_requested.emit())
	UIStyle.button(self, "Настройки звука", Rect2(480, 467, 480, 64), func(): UIStyle.settings(self, func(): pass))
	UIStyle.button(self, "В главное меню", Rect2(480, 549, 480, 64), func(): menu_requested.emit())
	message = UIStyle.label(self, "Сохранение доступно и во время волны", Rect2(480, 641, 480, 90), 20, UIStyle.MUTED)
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		resume_requested.emit()
		get_viewport().set_input_as_handled()
