## ResultScreen - экран победы/поражения.
extends Control

var is_victory: bool = true

@onready var title_label = $Background/VBox/ResultTitle
@onready var stats_label = $Background/VBox/Stats
@onready var play_again_btn = $Background/VBox/PlayAgain
@onready var menu_btn = $Background/VBox/MainMenu


func _ready():
	if is_victory:
		title_label.text = "ПОБЕДА!"
		title_label.add_theme_color_override("font_color", Color(1, 1, 0))
	else:
		title_label.text = "ПОРАЖЕНИЕ!"
		title_label.add_theme_color_override("font_color", Color(1, 0, 0))
	
	play_again_btn.pressed.connect(_on_play_again_pressed)
	menu_btn.pressed.connect(_on_menu_pressed)


func _on_play_again_pressed():
	get_tree().change_scene_to_file("res://scene/game.tscn")


func _on_menu_pressed():
	get_tree().change_scene_to_file("res://scene/main_menu.tscn")
