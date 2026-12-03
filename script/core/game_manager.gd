class_name GameManager
extends Node2D

enum State { PLANNING, BATTLE, PAUSED, VICTORY, DEFEAT }
signal game_state_changed(state: State)
var state: State = State.PLANNING
var state_before_pause: State = State.PLANNING

func change_state(next: State) -> void:
	if state == next:
		return
	state = next
	game_state_changed.emit(state)

func pause_game() -> void:
	if state in [State.VICTORY, State.DEFEAT, State.PAUSED]:
		return
	state_before_pause = state
	change_state(State.PAUSED)
	get_tree().paused = true
	EventBus.game_paused.emit(true)

func resume_game() -> void:
	if state != State.PAUSED:
		return
	get_tree().paused = false
	change_state(state_before_pause)
	EventBus.game_paused.emit(false)

func is_finished() -> bool:
	return state in [State.VICTORY, State.DEFEAT]
