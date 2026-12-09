class_name Ball
extends RigidBody2D
## The ball/puck. A RigidBody2D with continuous collision detection against the
## rails. Hits by paddles (Pong) and mallets (Air Hockey) are resolved here so
## the whole response comes straight from PhysicsConfig.

## Emitted on every paddle/mallet hit. `strength` = outgoing speed / max speed (0..1).
signal paddle_hit(player_id: int, strength: float, at: Vector2)
## Emitted when the ball bounces off a rail.
signal wall_hit(strength: float, at: Vector2)

const TRAIL_LENGTH: int = 10
const NO_PLAYER: int = -1

var config: PhysicsConfig
var radius: float = 20.0
## Player whose paddle/mallet touched the ball last; NO_PLAYER after a reset/serve.
## Power-ups the ball rolls over go to this player.
var last_hitter: int = NO_PLAYER

var _mode: int = GameMode.PONG
var _mallets: Array[Mallet] = []
var _paddles: Array[Paddle] = []
var _field: Rect2 = Rect2()
var _goal_half_width: float = 0.0
var _pending_reset: bool = false
var _reset_position: Vector2 = Vector2.ZERO
var _pending_launch: bool = false
var _launch_velocity: Vector2 = Vector2.ZERO
var _last_position: Vector2 = Vector2.ZERO
var _last_velocity: Vector2 = Vector2.ZERO
var _trail: PackedVector2Array = PackedVector2Array()

@onready var _collision: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	gravity_scale = 0.0
	lock_rotation = true
	can_sleep = false
	continuous_cd = RigidBody2D.CCD_MODE_CAST_SHAPE
	linear_damp_mode = RigidBody2D.DAMP_MODE_REPLACE


func set_hitters(mallets: Array[Mallet], paddles: Array[Paddle]) -> void:
	_mallets = mallets
	_paddles = paddles


## Applies the current config for `mode`, scaled to the field. Call after every layout or mode change.
func configure(mode: int, field: Rect2, goal_half_width: float) -> void:
	_mode = mode
	_field = field
	_goal_half_width = goal_half_width
	var pong: bool = mode == GameMode.PONG
	radius = (config.pong_ball_radius_ratio if pong else config.ball_radius_ratio) * field.size.x
	var circle := CircleShape2D.new()
	circle.radius = radius
	_collision.shape = circle
	mass = config.ball_mass
	linear_damp = 0.0 if pong else config.ball_linear_damp
	var material := PhysicsMaterial.new()
	material.bounce = config.pong_wall_bounce if pong else config.wall_bounce
	material.friction = 0.0
	physics_material_override = material
	queue_redraw()


## Teleports the ball (at rest) on the next physics step.
func reset_to(world_position: Vector2) -> void:
	_reset_position = world_position
	_pending_reset = true
	_pending_launch = false
	last_hitter = NO_PLAYER
	_trail.clear()


## Sets the ball's velocity on the next physics step (used for Pong serves).
func launch(velocity: Vector2) -> void:
	_launch_velocity = velocity
	_pending_launch = true


func max_speed() -> float:
	var ratio: float = config.pong_ball_max_speed_ratio if _mode == GameMode.PONG else config.ball_max_speed_ratio
	return ratio * _field.size.x


func _integrate_forces(state: PhysicsDirectBodyState2D) -> void:
	if _pending_reset:
		state.transform = Transform2D(0.0, _reset_position)
		state.linear_velocity = Vector2.ZERO
		state.angular_velocity = 0.0
		_pending_reset = false
		_last_position = _reset_position
		_last_velocity = Vector2.ZERO
		return
	if _pending_launch:
		state.linear_velocity = _launch_velocity
		_pending_launch = false
		_last_velocity = _launch_velocity
	var position_now: Vector2 = state.transform.origin
	var velocity_now: Vector2 = state.linear_velocity
	velocity_now = _handle_wall_bounce(velocity_now, position_now)
	var hit: bool = false
	if _mode == GameMode.PONG:
		for paddle: Paddle in _paddles:
			if not paddle.active:
				continue
			var result: Array = _resolve_paddle(paddle, position_now, velocity_now)
			if not result.is_empty():
				position_now = result[0]
				velocity_now = result[1]
				hit = true
	else:
		for mallet: Mallet in _mallets:
			if not mallet.active:
				continue
			var result: Array = _resolve_mallet(mallet, position_now, velocity_now)
			if not result.is_empty():
				position_now = result[0]
				velocity_now = result[1]
				hit = true
	velocity_now = velocity_now.limit_length(max_speed())
	if hit:
		state.transform = Transform2D(0.0, position_now)
	state.linear_velocity = velocity_now
	_last_position = position_now
	_last_velocity = velocity_now


## Detects a rail bounce (a velocity component flipped since the last tick;
## paddle/mallet hits are applied after this, so a flip here can only come from
## the physics solver) and adds a small random angle, keeping the ball moving
## away from that rail. Prevents perfectly repeating rallies.
func _handle_wall_bounce(v: Vector2, at: Vector2) -> Vector2:
	var min_speed: float = 0.02 * _field.size.x
	var flipped_x: bool = v.x * _last_velocity.x < 0.0 and absf(_last_velocity.x) > min_speed
	var flipped_y: bool = v.y * _last_velocity.y < 0.0 and absf(_last_velocity.y) > min_speed
	if not flipped_x and not flipped_y:
		return v
	wall_hit.emit(clampf(v.length() / max_speed(), 0.0, 1.0), at)
	var variance: float = deg_to_rad(config.wall_angle_variance_deg)
	var out: Vector2 = v.rotated(randf_range(-variance, variance))
	if flipped_x:
		out.x = absf(out.x) * signf(v.x)
	if flipped_y:
		out.y = absf(out.y) * signf(v.y)
	if _mode == GameMode.PONG:
		out = _enforce_min_vertical(out)
	return out


## Pong paddle hit (swept test against the paddle's front face).
## The outgoing angle depends on where the ball meets the paddle; the speed
## grows every hit (rally speed-up) and with how fast the paddle is swinging.
func _resolve_paddle(paddle: Paddle, pos: Vector2, v: Vector2) -> Array:
	var dir: float = paddle.facing()  # -1 = ball must leave upward
	if v.y * dir >= 0.0:
		return []  # already moving away from this paddle
	var face_y: float = paddle.global_position.y + dir * paddle.half_thickness
	var front_now: float = (pos.y - dir * radius - face_y) * -dir  # >0 = ball front is past the face
	var front_before: float = (_last_position.y - dir * radius - face_y) * -dir
	var back_now: float = (pos.y + dir * radius - (paddle.global_position.y - dir * paddle.half_thickness)) * -dir
	if front_now < 0.0 or front_before > paddle.half_thickness or back_now > 0.0:
		return []
	# Interpolate x where the ball front crossed the face this tick.
	var span: float = front_now - front_before
	var t: float = 1.0 if absf(span) < 0.0001 else clampf(-front_before / span, 0.0, 1.0)
	var cross_x: float = lerpf(_last_position.x, pos.x, t)
	var reach: float = paddle.half_width + radius
	var offset: float = (cross_x - paddle.global_position.x) / reach
	if absf(offset) > 1.0:
		return []
	offset = clampf(offset, -1.0, 1.0)
	var angle: float = deg_to_rad(config.pong_max_bounce_angle_deg) * offset
	var base_speed: float = maxf(v.length(), config.pong_serve_speed_ratio * _field.size.x)
	var speed: float = base_speed * config.pong_rally_speedup + absf(paddle.velocity.x) * config.pong_paddle_speed_boost
	speed = minf(speed, max_speed())
	var out := Vector2(sin(angle), cos(angle) * dir) * speed
	out.x += paddle.velocity.x * config.pong_paddle_velocity_transfer
	out = _enforce_min_vertical(out.normalized() * speed)
	var new_pos := Vector2(cross_x, face_y + dir * radius)
	paddle.flash()
	last_hitter = paddle.player_id
	paddle_hit.emit(paddle.player_id, clampf(speed / max_speed(), 0.0, 1.0), new_pos)
	return [new_pos, out]


## Keeps at least `pong_min_vertical_ratio` of the speed pointing toward an end.
func _enforce_min_vertical(v: Vector2) -> Vector2:
	var speed: float = v.length()
	if speed < 0.001:
		return v
	var min_vy: float = config.pong_min_vertical_ratio * speed
	if absf(v.y) >= min_vy:
		return v
	var vy: float = min_vy * (signf(v.y) if v.y != 0.0 else 1.0)
	var vx: float = sqrt(maxf(speed * speed - vy * vy, 0.0)) * (signf(v.x) if v.x != 0.0 else 1.0)
	return Vector2(vx, vy)


## Air-hockey mallet hit: circle vs. circle, mallet treated as infinitely heavy.
func _resolve_mallet(mallet: Mallet, pos: Vector2, v: Vector2) -> Array:
	var delta: Vector2 = pos - mallet.global_position
	var min_distance: float = radius + mallet.radius
	var distance: float = delta.length()
	if distance >= min_distance:
		return []
	var normal: Vector2 = delta / distance if distance > 0.001 else _away_from_owner(mallet)
	var new_pos: Vector2 = _keep_inside(mallet.global_position + normal * min_distance)
	var relative: Vector2 = v - mallet.velocity
	var approach: float = relative.dot(normal)
	var out: Vector2 = v
	if approach < 0.0:
		relative -= (1.0 + config.mallet_restitution) * approach * normal
		out = relative + mallet.velocity * config.mallet_power
		last_hitter = mallet.player_id
		paddle_hit.emit(mallet.player_id, clampf(out.length() / max_speed(), 0.0, 1.0), new_pos)
	return [new_pos, out]


## Keeps the ball inside the field after a mallet push-out (goal mouths stay open).
func _keep_inside(point: Vector2) -> Vector2:
	if _field.size == Vector2.ZERO:
		return point
	var x: float = clampf(point.x, _field.position.x + radius, _field.end.x - radius)
	var in_goal_mouth: bool = absf(point.x - _field.get_center().x) < _goal_half_width - radius
	var y: float = point.y if in_goal_mouth else clampf(point.y, _field.position.y + radius, _field.end.y - radius)
	return Vector2(x, y)


func _away_from_owner(mallet: Mallet) -> Vector2:
	return Vector2.UP if mallet.player_id == Players.BOTTOM else Vector2.DOWN


func _process(_delta: float) -> void:
	_trail.append(global_position)
	if _trail.size() > TRAIL_LENGTH:
		_trail.remove_at(0)
	queue_redraw()


func _draw() -> void:
	var count: int = _trail.size()
	for i: int in count:
		var k: float = float(i + 1) / float(count + 1)
		draw_circle(to_local(_trail[i]), radius * (0.35 + 0.55 * k), Color(1.0, 0.95, 0.8, 0.22 * k))
	draw_circle(Vector2.ZERO, radius * 1.5, Color(1.0, 0.95, 0.8, 0.12))
	draw_circle(Vector2.ZERO, radius, Color(0.98, 0.96, 0.85))
	if _mode == GameMode.AIR_HOCKEY:
		draw_arc(Vector2.ZERO, radius * 0.6, 0.0, TAU, 32, Color(0.8, 0.75, 0.55), radius * 0.12)
