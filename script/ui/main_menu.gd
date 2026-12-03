## MainMenu - главное меню игры.
extends Control

@onready var new_game_btn = $VBox/NewGame
@onready var continue_btn = $VBox/Continue
@onready var settings_btn = $VBox/Settings
@onready var exit_btn = $VBox/Exit
@onready var title_label = $VBox/Title

func _ready():
	_update_continue_button()


func _update_continue_button():
	var save_path = "user://tower_defense_save.dat"
	continue_btn.disabled = not FileAccess.file_exists(save_path)


func _on_new_game_pressed():
	get_tree().set_meta("load_saved_game", false)
	get_tree().change_scene_to_file("res://scene/game.tscn")


func _on_continue_pressed():
	get_tree().set_meta("load_saved_game", true)
	get_tree().change_scene_to_file("res://scene/game.tscn")


func _on_settings_pressed():
	pass


func _on_exit_pressed():
	get_tree().quit()
