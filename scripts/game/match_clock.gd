class_name MatchClock
extends Node
## Countdown for timed matches. Pausable: it stops with the game pause.

signal time_changed(seconds_left: float)
signal time_up

var _seconds_left: float = 0.0
var _running: bool = false


func start(seconds: float) -> void:
	_seconds_left = seconds
	_running = seconds > 0.0
	time_changed.emit(_seconds_left)


func stop() -> void:
	_running = false


func is_running() -> bool:
	return _running


func get_seconds_left() -> float:
	return _seconds_left


## Test/debug helper: jump the countdown.
func set_seconds_left(seconds: float) -> void:
	_seconds_left = seconds


func _process(delta: float) -> void:
	if not _running:
		return
	_seconds_left = maxf(_seconds_left - delta, 0.0)
	time_changed.emit(_seconds_left)
	if _seconds_left <= 0.0:
		_running = false
		time_up.emit()
