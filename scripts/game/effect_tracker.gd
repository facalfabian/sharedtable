class_name EffectTracker
extends Node
## Active power-up effects per player and their remaining time.
## It only keeps the timers; Main applies them to the paddles via
## `effects_changed`. Collecting the same effect again refreshes its timer;
## GROW and SHRINK on the same player multiply.

## `effects` = Array of {kind, remaining, duration} active on `player_id`.
signal effects_changed(player_id: int, effects: Array)

var config: PhysicsConfig
## Current game mode: Air Hockey scales the mallet radius with its own values.
var mode: int = GameMode.PONG

var _active: Array[Dictionary] = [{}, {}]  # per player: kind -> seconds left


## A player collected `kind`. Returns the player the effect lands on.
func apply(kind: int, collector: int) -> int:
	var target: int = Players.opponent(collector) if PowerUpKind.hits_opponent(kind) else collector
	_active[target][kind] = duration_of(kind)
	_emit(target)
	return target


func clear() -> void:
	for player_id: int in Players.COUNT:
		_active[player_id].clear()
		_emit(player_id)


func has_effect(player_id: int, kind: int) -> bool:
	return _active[player_id].has(kind)


func remaining(player_id: int, kind: int) -> float:
	return _active[player_id].get(kind, 0.0)


## Combined paddle length (Pong) / mallet radius (Air Hockey) multiplier from GROW / SHRINK.
func size_scale(player_id: int) -> float:
	var hockey: bool = mode == GameMode.AIR_HOCKEY
	var scale: float = 1.0
	if has_effect(player_id, PowerUpKind.GROW):
		scale *= config.hockey_grow_scale if hockey else config.grow_scale
	if has_effect(player_id, PowerUpKind.SHRINK):
		scale *= config.hockey_shrink_scale if hockey else config.shrink_scale
	return scale


func duration_of(kind: int) -> float:
	match kind:
		PowerUpKind.FREEZE:
			return config.freeze_seconds
		PowerUpKind.DOUBLE:
			return config.double_seconds
		PowerUpKind.SHRINK:
			return config.shrink_seconds
		PowerUpKind.GROW:
			return config.grow_seconds
	return 0.0


func _physics_process(delta: float) -> void:
	for player_id: int in Players.COUNT:
		var effects: Dictionary = _active[player_id]
		if effects.is_empty():
			continue
		for kind: int in effects.keys():
			effects[kind] -= delta
			if effects[kind] <= 0.0:
				effects.erase(kind)
		_emit(player_id)


func _emit(player_id: int) -> void:
	var list: Array = []
	for kind: int in _active[player_id].keys():
		list.append({"kind": kind, "remaining": _active[player_id][kind], "duration": duration_of(kind)})
	effects_changed.emit(player_id, list)
