class_name Paddle
extends Node2D
## A player's Pong paddle: a horizontal bar near the player's own end line.
## It only moves left/right, following the x of that player's finger (the finger
## may be anywhere in the player's half), with smoothing and a speed cap.
## Not a physics body: the Ball resolves paddle hits itself (Pong response).
## Length = base length × rally scale (progressive difficulty) × effect scale
## (power-ups). An "extra" paddle is the DOUBLE power-up's second bar.

@export var player_id: int = Players.BOTTOM
@export var color: Color = Color(0.2, 0.75, 1.0)
## Second bar of the DOUBLE power-up: sits further from the end line, inactive by default.
@export var is_extra: bool = false
@export var frozen_color: Color = Color(0.65, 0.92, 1.0)

var config: PhysicsConfig
var half_width: float = 90.0
var half_thickness: float = 11.0
## Velocity of the last physics tick in pixels/second (read by Ball).
var velocity: Vector2 = Vector2.ZERO
## Only active paddles are drawn and can hit the ball.
var active: bool = true

var _field: Rect2 = Rect2()
var _target_x: float = 0.0
var _is_held: bool = false
var _flash: float = 0.0
var _frozen: bool = false
var _rally_scale: float = 1.0
var _effect_scale: float = 1.0


func _ready() -> void:
	if is_extra:
		set_active(false)


## `field` = playing field. The paddle sits at its own end, inside the side rails.
func configure(field: Rect2) -> void:
	_field = field
	half_thickness = config.pong_paddle_thickness_ratio * field.size.x * 0.5
	var offset_ratio: float = config.double_paddle_offset_ratio if is_extra else config.pong_paddle_offset_ratio
	var offset: float = offset_ratio * field.size.y
	var y: float = field.end.y - offset if player_id == Players.BOTTOM else field.position.y + offset
	global_position = Vector2(global_position.x, y)
	_update_width()


func set_active(value: bool) -> void:
	active = value
	visible = value
	queue_redraw()


## Progressive difficulty: 1.0 = full length.
func set_rally_scale(scale: float) -> void:
	_rally_scale = scale
	_update_width()


## Power-up effects (GROW / SHRINK): 1.0 = no effect.
func set_effect_scale(scale: float) -> void:
	_effect_scale = scale
	_update_width()


## FREEZE: a frozen paddle ignores the finger until unfrozen.
func set_frozen(value: bool) -> void:
	_frozen = value
	queue_redraw()


func is_frozen() -> bool:
	return _frozen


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


func _update_width() -> void:
	var extra_scale: float = config.double_paddle_scale if is_extra else 1.0
	half_width = config.pong_paddle_width_ratio * _field.size.x * 0.5 * _rally_scale * _effect_scale * extra_scale
	global_position.x = _clamp_x(global_position.x)
	queue_redraw()


func _physics_process(delta: float) -> void:
	var previous: float = global_position.x
	var next: float = previous
	if _is_held and not _frozen:
		var follow: float = 1.0 - exp(-config.pong_paddle_follow_sharpness * delta)
		var max_step: float = config.pong_paddle_max_speed_ratio * _field.size.x * delta
		next = previous + clampf((_clamp_x(_target_x) - previous) * follow, -max_step, max_step)
	next = _clamp_x(next)
	global_position.x = next
	velocity = Vector2((next - previous) / delta, 0.0) if delta > 0.0 else Vector2.ZERO
	if _flash > 0.0:
		_flash = maxf(_flash - delta * 6.0, 0.0)
		queue_redraw()


func _clamp_x(x: float) -> float:
	var min_x: float = _field.position.x + half_width
	var max_x: float = _field.end.x - half_width
	if max_x <= min_x:
		return _field.get_center().x if _field.size.x > 0.0 else x
	return clampf(x, min_x, max_x)


func _draw() -> void:
	var alpha: float = 1.0 if _is_held else 0.8
	if is_extra:
		alpha *= 0.85
	var base: Color = frozen_color if _frozen else color
	var rect := Rect2(-half_width, -half_thickness, half_width * 2.0, half_thickness * 2.0)
	draw_rect(rect.grow(half_thickness * 0.8), Color(base, 0.18 * alpha + 0.4 * _flash))
	draw_rect(rect, Color(base, alpha).lerp(Color.WHITE, _flash * 0.7))
	if _frozen:
		draw_rect(rect.grow(half_thickness * 0.35), Color(1, 1, 1, 0.9), false, maxf(half_thickness * 0.25, 1.0))
