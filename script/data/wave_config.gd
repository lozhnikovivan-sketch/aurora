## WaveConfig - конфигурация волны (Resource).
## Параметры: номер волны, состав врагов, награда за завершение, множители усиления.
extends Resource

@export var wave_number: int = 1
@export var enemies: Array[Dictionary] = []
@export var completion_reward: int = 50
@export var hp_multiplier: float = 1.0
@export var speed_multiplier: float = 1.0
@export var has_boss: bool = false
