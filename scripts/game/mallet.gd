class_name Mallet
extends Node2D
## A player's mallet/paddle. Follows that player's finger target with a little
## smoothing and a speed cap, clamped to the player's own half.
## It is not a physics body: the Ball resolves mallet hits itself so the
## response is fully tunable through PhysicsConfig.

@export var player_id: int = Players.BOTTOM
@export var color: Color = Color(0.2, 0.75, 1.0)

var config: PhysicsConfig
var radius: float = 30.0
## Velocity of the last physics tick in pixels/second (read by Ball).
var velocity: Vector2 = Vector2.ZERO

var _table_width: float = 768.0
var _bounds: Rect2 = Rect2()
var _target: Vector2 = Vector2.ZERO
var _is_held: bool = false


func configure(field_width: float, bounds_for_center: Rect2) -> void:
	_table_width = field_width
	radius = config.mallet_radius_ratio * field_width
	_bounds = bounds_for_center
	global_position = _clamp(global_position)
	queue_redraw()


func place_at(world_position: Vector2) -> void:
	global_position = _clamp(world_position)
	_target = global_position
	velocity = Vector2.ZERO


func grab(world_position: Vector2) -> void:
	_is_held = true
	_target = world_position
	queue_redraw()


func move_target(world_position: Vector2) -> void:
	_target = world_position


func release() -> void:
	_is_held = false
	queue_redraw()


func _physics_process(delta: float) -> void:
	var previous: Vector2 = global_position
	var next: Vector2 = previous
	if _is_held:
		var goal: Vector2 = _clamp(_target)
		var follow: float = 1.0 - exp(-config.mallet_follow_sharpness * delta)
		var step: Vector2 = (goal - previous) * follow
		var max_step: float = config.mallet_max_speed_ratio * _table_width * delta
		next = previous + step.limit_length(max_step)
	next = _clamp(next)
	global_position = next
	velocity = (next - previous) / delta if delta > 0.0 else Vector2.ZERO


func _clamp(point: Vector2) -> Vector2:
	if _bounds.size == Vector2.ZERO and _bounds.position == Vector2.ZERO:
		return point
	return Vector2(
		clampf(point.x, _bounds.position.x, _bounds.end.x),
		clampf(point.y, _bounds.position.y, _bounds.end.y))


func _draw() -> void:
	var ring_alpha: float = 1.0 if _is_held else 0.75
	draw_circle(Vector2.ZERO, radius, Color(color, 0.25 * ring_alpha))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, Color(color, ring_alpha), radius * 0.14)
	draw_circle(Vector2.ZERO, radius * 0.45, Color(color, ring_alpha))
	if _is_held:
		draw_arc(Vector2.ZERO, radius * 1.25, 0.0, TAU, 48, Color(color, 0.35), radius * 0.06)
