class_name PowerUpField
extends Node2D
## Spawns power-up items on the table, draws them and detects pickups.
## Fair rules:
##  - items only appear in a band around the centre line, equally far from both ends
##    (and away from the side rails / pause buttons);
##  - an item goes to the player whose paddle touched the ball LAST
##    (`Ball.last_hitter`); a freshly served ball nobody has hit collects nothing.
## Icons are drawn as shapes that look the same from both ends (180° symmetric).

signal collected(kind: int, player_id: int, at: Vector2)

var config: PhysicsConfig
var ball: Ball

var _field: Rect2 = Rect2()
var _mode: int = GameMode.PONG
var _goal_half_width: float = 0.0
var _enabled: bool = false
var _spawn_timer: float = 0.0
var _items: Array = []  # each: {kind: int, pos: Vector2, age: float}
var _pulse: float = 0.0


## Air Hockey also keeps items out of the strips in front of the goal mouths.
func configure(field: Rect2, mode: int, goal_half_width: float) -> void:
	_field = field
	_mode = mode
	_goal_half_width = goal_half_width
	queue_redraw()


func set_enabled(value: bool) -> void:
	_enabled = value
	clear()


func is_enabled() -> bool:
	return _enabled


## Removes all items and restarts the spawn countdown.
func clear() -> void:
	_items.clear()
	_spawn_timer = config.powerup_first_spawn_delay if config else 0.0
	queue_redraw()


func item_count() -> int:
	return _items.size()


func item_radius() -> float:
	return config.powerup_item_radius_ratio * _field.size.x


## Places an item (also used by tests).
func spawn(kind: int, pos: Vector2) -> void:
	_items.append({"kind": kind, "pos": pos, "age": 0.0})
	queue_redraw()


func _physics_process(delta: float) -> void:
	if not _enabled or _field.size == Vector2.ZERO:
		return
	_pulse += delta
	for item: Dictionary in _items:
		item["age"] += delta
	_items = _items.filter(func(item: Dictionary) -> bool: return item["age"] < config.powerup_item_lifetime)
	_spawn_timer -= delta
	if _spawn_timer <= 0.0:
		_spawn_timer = config.powerup_spawn_interval
		if _items.size() < config.powerup_max_items:
			_spawn_random()
	_check_pickup()
	queue_redraw()


func _spawn_random() -> void:
	var r: float = item_radius()
	var band: float = config.powerup_spawn_band_ratio * _field.size.y
	var margin: float = maxf(config.powerup_side_margin_ratio * _field.size.x, r * 1.5)
	for attempt: int in 12:
		var pos := Vector2(
			randf_range(_field.position.x + margin, _field.end.x - margin),
			_field.get_center().y + randf_range(-band, band))
		var free: bool = not in_goal_zone(pos)
		for item: Dictionary in _items:
			if (item["pos"] as Vector2).distance_to(pos) < r * 3.0:
				free = false
		if ball and ball.global_position.distance_to(pos) < r * 3.0:
			free = false
		if free:
			spawn(PowerUpKind.ALL[randi() % PowerUpKind.ALL.size()], pos)
			return


## Air Hockey only: the strip in front of either goal mouth where nothing may lie.
func in_goal_zone(pos: Vector2) -> bool:
	if _mode != GameMode.AIR_HOCKEY:
		return false
	var depth: float = config.powerup_goal_clearance_ratio * _field.size.y
	var near_end: bool = pos.y < _field.position.y + depth or pos.y > _field.end.y - depth
	return near_end and absf(pos.x - _field.get_center().x) < _goal_half_width + item_radius()


func _check_pickup() -> void:
	if ball == null or ball.last_hitter == Ball.NO_PLAYER:
		return
	var reach: float = item_radius() + ball.radius
	for item: Dictionary in _items.duplicate():
		if ball.global_position.distance_to(item["pos"]) <= reach:
			_items.erase(item)
			collected.emit(item["kind"], ball.last_hitter, item["pos"])


func _draw() -> void:
	if not _enabled:
		return
	var r: float = item_radius()
	for item: Dictionary in _items:
		var pos: Vector2 = item["pos"]
		var kind: int = item["kind"]
		var c: Color = PowerUpKind.color(kind)
		var fade: float = clampf((config.powerup_item_lifetime - float(item["age"])) / 1.5, 0.25, 1.0)
		var wobble: float = 1.0 + 0.06 * sin(_pulse * 5.0)
		draw_circle(pos, r * 1.25 * wobble, Color(c, 0.15 * fade))
		draw_circle(pos, r, Color(0.06, 0.07, 0.1, 0.9 * fade))
		draw_arc(pos, r, 0.0, TAU, 40, Color(c, fade), maxf(r * 0.12, 1.5))
		_draw_icon(kind, pos, r * 0.6, Color(c, fade))


## 180°-symmetric icons so both players read them the same way.
func _draw_icon(kind: int, pos: Vector2, s: float, c: Color) -> void:
	var w: float = maxf(s * 0.18, 1.5)
	match kind:
		PowerUpKind.FREEZE:  # snowflake
			for i: int in 3:
				var d := Vector2.RIGHT.rotated(PI / 3.0 * i) * s
				draw_line(pos - d, pos + d, c, w)
		PowerUpKind.DOUBLE:  # two bars
			draw_rect(Rect2(pos + Vector2(-s, -s * 0.55), Vector2(s * 2.0, s * 0.35)), c)
			draw_rect(Rect2(pos + Vector2(-s, s * 0.2), Vector2(s * 2.0, s * 0.35)), c)
		PowerUpKind.SHRINK:  # arrows pointing inward  >|<
			draw_line(pos + Vector2(-s, 0), pos + Vector2(-s * 0.2, 0), c, w)
			draw_line(pos + Vector2(s, 0), pos + Vector2(s * 0.2, 0), c, w)
			draw_line(pos + Vector2(-s * 0.2, 0), pos + Vector2(-s * 0.5, -s * 0.35), c, w)
			draw_line(pos + Vector2(-s * 0.2, 0), pos + Vector2(-s * 0.5, s * 0.35), c, w)
			draw_line(pos + Vector2(s * 0.2, 0), pos + Vector2(s * 0.5, -s * 0.35), c, w)
			draw_line(pos + Vector2(s * 0.2, 0), pos + Vector2(s * 0.5, s * 0.35), c, w)
		PowerUpKind.GROW:  # arrows pointing outward  <-->
			draw_line(pos + Vector2(-s, 0), pos + Vector2(s, 0), c, w)
			draw_line(pos + Vector2(-s, 0), pos + Vector2(-s * 0.65, -s * 0.35), c, w)
			draw_line(pos + Vector2(-s, 0), pos + Vector2(-s * 0.65, s * 0.35), c, w)
			draw_line(pos + Vector2(s, 0), pos + Vector2(s * 0.65, -s * 0.35), c, w)
			draw_line(pos + Vector2(s, 0), pos + Vector2(s * 0.65, s * 0.35), c, w)
