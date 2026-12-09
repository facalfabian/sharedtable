class_name Paddle
extends Node2D
## A player's Pong paddle: a horizontal bar near the player's own end line.
## It only moves left/right, following the x of that player's finger (the finger
## may be anywhere in the player's half), with smoothing and a speed cap.
## Not a physics body: the Ball resolves paddle hits itself (Pong response).

@export var player_id: int = Players.BOTTOM
@export var color: Color = Color(0.2, 0.75, 1.0)

var config: PhysicsConfig
var half_width: float = 90.0
var half_thickness: float = 11.0
## Velocity of the last physics tick in pixels/second (read by Ball).
var velocity: Vector2 = Vector2.ZERO

var _field_width: float = 768.0
var _min_x: float = 0.0
var _max_x: float = 0.0
var _target_x: float = 0.0
var _is_held: bool = false
var _flash: float = 0.0


## `field` = playing field. The paddle sits at its own end, inside the side rails.
func configure(field: Rect2) -> void:
	_field_width = field.size.x
	half_width = config.pong_paddle_width_ratio * field.size.x * 0.5
	half_thickness = config.pong_paddle_thickness_ratio * field.size.x * 0.5
	_min_x = field.position.x + half_width
	_max_x = field.end.x - half_width
	var offset: float = config.pong_paddle_offset_ratio * field.size.y
	var y: float = field.end.y - offset if player_id == Players.BOTTOM else field.position.y + offset
	global_position = Vector2(_clamp_x(global_position.x), y)
	queue_redraw()


func center_on(x: float) -> void:
	global_position.x = _clamp_x(x)
	_target_x = global_position.x
	velocity = Vector2.ZERO


func grab(world_position: Vector2) -> void:
	_is_held = true
	_target_x = world_position.x
	queue_redraw()


func move_target(world_position: Vector2) -> void:
	_target_x = world_position.x


func release() -> void:
	_is_held = false
	queue_redraw()


## Outgoing y direction of a ball hit by this paddle: -1 (up) for bottom, +1 (down) for top.
func facing() -> float:
	return -1.0 if player_id == Players.BOTTOM else 1.0


func flash() -> void:
	_flash = 1.0


func _physics_process(delta: float) -> void:
	var previous: float = global_position.x
	var next: float = previous
	if _is_held:
		var follow: float = 1.0 - exp(-config.pong_paddle_follow_sharpness * delta)
		var max_step: float = config.pong_paddle_max_speed_ratio * _field_width * delta
		next = previous + clampf((_clamp_x(_target_x) - previous) * follow, -max_step, max_step)
	next = _clamp_x(next)
	global_position.x = next
	velocity = Vector2((next - previous) / delta, 0.0) if delta > 0.0 else Vector2.ZERO
	if _flash > 0.0:
		_flash = maxf(_flash - delta * 6.0, 0.0)
		queue_redraw()


func _clamp_x(x: float) -> float:
	if _max_x <= _min_x:
		return x
	return clampf(x, _min_x, _max_x)


func _draw() -> void:
	var alpha: float = 1.0 if _is_held else 0.8
	var rect := Rect2(-half_width, -half_thickness, half_width * 2.0, half_thickness * 2.0)
	draw_rect(rect.grow(half_thickness * 0.8), Color(color, 0.18 * alpha + 0.4 * _flash))
	draw_rect(rect, Color(color, alpha).lerp(Color.WHITE, _flash * 0.7))
