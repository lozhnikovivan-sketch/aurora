class_name UIStyle
extends RefCounted
const TEXT := Color("e2ede6")
const MUTED := Color("8ca39a")
const GREEN := Color("72e4b1")
const BG := Color("0b171b")
const PANEL := Color("122428")

static func box(color: Color, border: Color = Color("294039"), radius: int = 14) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	return style

static func label(parent: Node, text: String, rect: Rect2, size: int = 22, color: Color = TEXT) -> Label:
	var node := Label.new()
	node.text = text
	node.position = rect.position
	node.size = rect.size
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.add_theme_font_size_override("font_size", size)
	node.add_theme_color_override("font_color", color)
	parent.add_child(node)
	return node

static func panel(parent: Node, rect: Rect2, color: Color = PANEL) -> Panel:
	var node := Panel.new()
	node.position = rect.position
	node.size = rect.size
	node.add_theme_stylebox_override("panel", box(color))
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(node)
	return node

static func button(parent: Node, text: String, rect: Rect2, callback: Callable, primary: bool = false) -> Button:
	var node := Button.new()
	node.text = text
	node.position = rect.position
	node.size = rect.size
	node.add_theme_font_size_override("font_size", 21)
	node.add_theme_color_override("font_color", Color("0d2820") if primary else TEXT)
	node.add_theme_color_override("font_hover_color", Color("0d2820") if primary else Color.WHITE)
	node.add_theme_color_override("font_pressed_color", Color("0d2820") if primary else GREEN)
	node.add_theme_color_override("font_disabled_color", Color("61756d"))
	node.add_theme_stylebox_override("normal", box(GREEN if primary else Color("1b3031")))
	node.add_theme_stylebox_override("hover", box(Color("98f2c9") if primary else Color("29443d"), GREEN))
	node.add_theme_stylebox_override("pressed", box(Color("56c893") if primary else Color("29483e"), GREEN))
	node.add_theme_stylebox_override("disabled", box(Color("152221"), Color("28352f")))
	node.add_theme_stylebox_override("focus", box(Color(0, 0, 0, 0), GREEN))
	node.pressed.connect(callback)
	parent.add_child(node)
	return node

static func backdrop(parent: Node) -> ColorRect:
	var bg := ColorRect.new()
	bg.color = BG
	bg.size = Vector2(1440, 900)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(bg)
	return bg

static func settings(parent: Node, on_close: Callable) -> Control:
	var root := Control.new()
	root.process_mode = Node.PROCESS_MODE_ALWAYS
	root.size = Vector2(1440, 900)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	parent.add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.05, 0.06, 0.94)
	dim.size = root.size
	root.add_child(dim)
	panel(root, Rect2(390, 178, 660, 535))
	label(root, "НАСТРОЙКИ", Rect2(434, 207, 560, 45), 32)
	label(root, "Звук сохраняется между запусками", Rect2(434, 264, 560, 40), 20, MUTED)
	var y := 332
	for type in ["Music", "SFX"]:
		label(root, "Музыка" if type == "Music" else "Звуковые эффекты", Rect2(434, y, 480, 38), 23)
		var slider := HSlider.new()
		slider.position = Vector2(434, y + 46)
		slider.size = Vector2(570, 46)
		slider.min_value = 0
		slider.max_value = 100
		slider.step = 1
		slider.value = (AudioManager.music_volume if type == "Music" else AudioManager.sfx_volume) * 100.0
		slider.value_changed.connect(func(value: float): AudioManager.set_volume(type, value/100.0))
		root.add_child(slider)
		y += 124
	button(root, "Готово", Rect2(434, 613, 570, 62), func():
		AudioManager.save_settings()
		root.queue_free()
		on_close.call()
	, true)
	return root
