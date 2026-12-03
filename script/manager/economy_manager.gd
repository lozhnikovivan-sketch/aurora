## EconomyManager - единый источник истины по ресурсам игрока.
## Реализует TASK-040: начисление, списание, проверка баланса.
## Все операции проходят через этот модуль - никаких прямых манипуляций данными.
class_name EconomyManager
extends Node


## Сигнал изменения баланса (new_balance) - для обновления UI
signal resources_changed(new_balance: int)


## Текущий баланс ресурсов
var _balance: int = 0


## Инициализация баланса
func initialize(initial_resources: int) -> void:
	_balance = max(0, initial_resources)
	resources_changed.emit(_balance)


## Получить текущий баланс
func get_balance() -> int:
	return _balance


## Проверить достаточно ли ресурсов
func has_enough(amount: int) -> bool:
	return amount >= 0 and _balance >= amount


## Попытаться потратить ресурсы. Возвращает true если успешно.
func try_spend(amount: int) -> bool:
	if amount < 0:
		return false
	if _balance < amount:
		return false
	_balance -= amount
	resources_changed.emit(_balance)
	return true


## Начислить ресурсы (без проверки отрицательных значений)
func add(amount: int) -> void:
	if amount <= 0:
		return
	_balance += amount
	resources_changed.emit(_balance)


## Сбросить баланс к начальному значению
func reset(initial_resources: int) -> void:
	initialize(initial_resources)
