class_name TouchController
extends Node
## The ONLY place that reads raw touch input.
## Ownership rule: a finger is assigned to a player exactly once, at press time,
## based on the half of the table it lands in. It keeps that owner until it is
## released, even if it slides into the other half. Each player owns at most one
## finger at a time; extra fingers on an already-owned side are ignored.

signal player_touch_started(player_id: int, world_position: Vector2)
signal player_touch_moved(player_id: int, world_position: Vector2)
signal player_touch_ended(player_id: int)
## Any new finger press (used e.g. for "tap to restart"), independent of ownership.
signal screen_pressed(world_position: Vector2)
## Desktop convenience (R key) for restarting while testing.
signal restart_requested

var _split_y: float = 0.0
var _owner_by_index: Dictionary = {}  # touch index (int) -> player id (int)
var _index_by_player: Dictionary = {}  # player id (int) -> touch index (int)


func set_split_y(split_y: float) -> void:
	_split_y = split_y


func is_player_touching(player_id: int) -> bool:
	return _index_by_player.has(player_id)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_handle_touch(event as InputEventScreenTouch)
	elif event is InputEventScreenDrag:
		_handle_drag(event as InputEventScreenDrag)
	elif event is InputEventKey:
		var key := event as InputEventKey
		if key.pressed and not key.echo and key.keycode == KEY_R:
			restart_requested.emit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_release_all()


func _handle_touch(touch: InputEventScreenTouch) -> void:
	var world := _to_world(touch.position)
	if touch.pressed and not touch.canceled:
		screen_pressed.emit(world)
		if _owner_by_index.has(touch.index):
			return
		var player_id: int = Players.BOTTOM if world.y >= _split_y else Players.TOP
		if _index_by_player.has(player_id):
			return  # this side already has its finger
		_owner_by_index[touch.index] = player_id
		_index_by_player[player_id] = touch.index
		player_touch_started.emit(player_id, world)
	else:
		_release_index(touch.index)


func _handle_drag(drag: InputEventScreenDrag) -> void:
	if not _owner_by_index.has(drag.index):
		return
	var player_id: int = _owner_by_index[drag.index]
	player_touch_moved.emit(player_id, _to_world(drag.position))


func _release_index(index: int) -> void:
	if not _owner_by_index.has(index):
		return
	var player_id: int = _owner_by_index[index]
	_owner_by_index.erase(index)
	_index_by_player.erase(player_id)
	player_touch_ended.emit(player_id)


func _release_all() -> void:
	for index: int in _owner_by_index.keys():
		_release_index(index)


func _to_world(screen_position: Vector2) -> Vector2:
	return get_viewport().get_canvas_transform().affine_inverse() * screen_position
