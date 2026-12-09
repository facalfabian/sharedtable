class_name Ball
extends RigidBody2D
## The puck/ball. A RigidBody2D with continuous collision detection against the
## rails. Mallet hits are resolved here (circle vs. circle, mallet treated as
## infinitely heavy) so restitution and power come straight from PhysicsConfig.

## Emitted on every mallet hit (useful for future sound/haptics).
signal mallet_hit(player_id: int, impact_speed: float)

var config: PhysicsConfig
var radius: float = 20.0

var _mallets: Array[Mallet] = []
var _field: Rect2 = Rect2()
var _goal_half_width: float = 0.0
var _pending_reset: bool = false
var _reset_position: Vector2 = Vector2.ZERO

@onready var _collision: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	gravity_scale = 0.0
	lock_rotation = true
	can_sleep = false
	continuous_cd = RigidBody2D.CCD_MODE_CAST_SHAPE
	linear_damp_mode = RigidBody2D.DAMP_MODE_REPLACE


func set_mallets(mallets: Array[Mallet]) -> void:
	_mallets = mallets


## Applies the current config scaled to the field. Call after every layout change.
func configure(field: Rect2, goal_half_width: float) -> void:
	_field = field
	_goal_half_width = goal_half_width
	radius = config.ball_radius_ratio * field.size.x
	var circle := CircleShape2D.new()
	circle.radius = radius
	_collision.shape = circle
	mass = config.ball_mass
	linear_damp = config.ball_linear_damp
	var material := PhysicsMaterial.new()
	material.bounce = config.wall_bounce
	material.friction = 0.0
	physics_material_override = material
	queue_redraw()


## Teleports the ball (at rest) on the next physics step.
func reset_to(world_position: Vector2) -> void:
	_reset_position = world_position
	_pending_reset = true


func _integrate_forces(state: PhysicsDirectBodyState2D) -> void:
	if _pending_reset:
		state.transform = Transform2D(0.0, _reset_position)
		state.linear_velocity = Vector2.ZERO
		state.angular_velocity = 0.0
		_pending_reset = false
		return
	var position_now: Vector2 = state.transform.origin
	var velocity_now: Vector2 = state.linear_velocity
	var moved: bool = false
	for mallet: Mallet in _mallets:
		var delta: Vector2 = position_now - mallet.global_position
		var min_distance: float = radius + mallet.radius
		var distance: float = delta.length()
		if distance >= min_distance:
			continue
		var normal: Vector2 = delta / distance if distance > 0.001 else _away_from_owner(mallet)
		position_now = mallet.global_position + normal * min_distance
		moved = true
		var relative: Vector2 = velocity_now - mallet.velocity
		var approach: float = relative.dot(normal)
		if approach < 0.0:
			relative -= (1.0 + config.mallet_restitution) * approach * normal
			velocity_now = relative + mallet.velocity * config.mallet_power
			mallet_hit.emit(mallet.player_id, -approach)
	var max_speed: float = config.ball_max_speed_ratio * _field.size.x
	velocity_now = velocity_now.limit_length(max_speed)
	if moved:
		state.transform = Transform2D(0.0, _keep_inside(position_now))
	state.linear_velocity = velocity_now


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


func _draw() -> void:
	draw_circle(Vector2.ZERO, radius, Color(0.98, 0.96, 0.85))
	draw_arc(Vector2.ZERO, radius * 0.6, 0.0, TAU, 32, Color(0.8, 0.75, 0.55), radius * 0.12)
