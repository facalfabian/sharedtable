class_name Mallet
extends Node2D
## A player's mallet/paddle. Follows that player's finger target with a little
## smoothing and a speed cap, clamped to the player's own half.
## It is not a physics body: the Ball resolves mallet hits itself so the
## response is fully tunable through PhysicsConfig.
## Radius = base radius x effect scale (power-ups MINI / XXL) x, for the extra
## mallet, `double_mallet_scale`. An "extra" mallet is the DOUBLE power-up's
## second mallet: it mirrors the finger through the centre of the player's half.

@export var player_id: int = Players.BOTTOM
@export var color: Color = Color(0.2, 0.75, 1.0)
## Second mallet of the DOUBLE power-up: inactive by default.
@export var is_extra: bool = false
@export var frozen_color: Color = Color(0.65, 0.92, 1.0)

var config: PhysicsConfig
var radius: float = 30.0
## Velocity of the last physics tick in pixels/second (read by Ball).
var velocity: Vector2 = Vector2.ZERO
## Only active mallets are drawn and can hit the puck.
var active: bool = true

var _table_width: float = 768.0
var _half: Rect2 = Rect2()  # the player's half of the field
var _bounds: Rect2 = Rect2()  # where the mallet CENTRE may go
var _target: Vector2 = Vector2.ZERO
var _is_held: bool = false
var _frozen: bool = false
var _effect_scale: float = 1.0


func _ready() -> void:
	if is_extra:
		set_active(false)


## `half` = the player's half of the field (not inset). The mallet keeps its
## whole circle inside the side rails and its own end rail; the centre line is
## the only edge the centre may touch.
func configure(field_width: float, half: Rect2) -> void:
	_table_width = field_width
	_half = half
	_update_radius()


func set_active(value: bool) -> void:
	active = value
	visible = value
	queue_redraw()


## Power-up effects (XXL / MINI): 1.0 = no effect.
func set_effect_scale(scale: float) -> void:
	_effect_scale = scale
	_update_radius()


## FREEZE: a frozen mallet ignores the finger until unfrozen.
func set_frozen(value: bool) -> void:
	_frozen = value
	queue_redraw()


func is_frozen() -> bool:
	return _frozen


func place_at(world_position: Vector2) -> void:
	global_position = _clamp(world_position)
	_target = global_position
	velocity = Vector2.ZERO


## Where the extra mallet sits when the main mallet is at `main_position`
## (point mirror through the centre of the half; or left/right only).
func mirror_point(main_position: Vector2) -> Vector2:
	var centre: Vector2 = _half.get_center()
	var mirrored_y: float = 2.0 * centre.y - main_position.y if config.double_mallet_mirror_y else main_position.y
	return Vector2(2.0 * centre.x - main_position.x, mirrored_y)


func grab(world_position: Vector2) -> void:
	_is_held = true
	_target = _finger_to_target(world_position)
	queue_redraw()


func move_target(world_position: Vector2) -> void:
	_target = _finger_to_target(world_position)


func release() -> void:
	_is_held = false
	queue_redraw()


func _physics_process(delta: float) -> void:
	var previous: Vector2 = global_position
	var next: Vector2 = previous
	if _is_held and not _frozen:
		var goal: Vector2 = _clamp(_target)
		var follow: float = 1.0 - exp(-config.mallet_follow_sharpness * delta)
		var step: Vector2 = (goal - previous) * follow
		var max_step: float = config.mallet_max_speed_ratio * _table_width * delta
		next = previous + step.limit_length(max_step)
	next = _clamp(next)
	global_position = next
	velocity = (next - previous) / delta if delta > 0.0 else Vector2.ZERO


func _finger_to_target(finger: Vector2) -> Vector2:
	return mirror_point(finger) if is_extra else finger


func _update_radius() -> void:
	var extra_scale: float = config.double_mallet_scale if is_extra else 1.0
	radius = config.mallet_radius_ratio * _table_width * _effect_scale * extra_scale
	if _half.size != Vector2.ZERO:
		var top_inset: float = radius if player_id == Players.TOP else 0.0
		var bottom_inset: float = radius if player_id == Players.BOTTOM else 0.0
		_bounds = Rect2(_half.position.x + radius, _half.position.y + top_inset,
			maxf(_half.size.x - 2.0 * radius, 0.0), maxf(_half.size.y - top_inset - bottom_inset, 0.0))
	global_position = _clamp(global_position)
	queue_redraw()


func _clamp(point: Vector2) -> Vector2:
	if _bounds.size == Vector2.ZERO and _bounds.position == Vector2.ZERO:
		return point
	return Vector2(
		clampf(point.x, _bounds.position.x, _bounds.end.x),
		clampf(point.y, _bounds.position.y, _bounds.end.y))


func _draw() -> void:
	var ring_alpha: float = 1.0 if _is_held else 0.75
	if is_extra:
		ring_alpha *= 0.85
	var base: Color = frozen_color if _frozen else color
	draw_circle(Vector2.ZERO, radius, Color(base, 0.25 * ring_alpha))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, Color(base, ring_alpha), radius * 0.14)
	draw_circle(Vector2.ZERO, radius * (0.3 if is_extra else 0.45), Color(base, ring_alpha))
	if _is_held and not _frozen:
		draw_arc(Vector2.ZERO, radius * 1.25, 0.0, TAU, 48, Color(base, 0.35), radius * 0.06)
	if _frozen:
		draw_arc(Vector2.ZERO, radius * 1.2, 0.0, TAU, 48, Color(1, 1, 1, 0.9), radius * 0.1)
