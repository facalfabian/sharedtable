class_name Table
extends Node2D
## Builds and draws the playing field from the current visible viewport size.
## Owns the rails (collision walls) and the two goal sensors.
## Pong: side rails only, the whole end line is the goal (miss the ball = point).
## Air Hockey: end rails with a goal mouth in the middle.

## Emitted after the field geometry was (re)built.
signal layout_changed(field: Rect2)
## Emitted when the ball fully crossed a goal/end line. `defending_player` conceded.
signal goal_entered(defending_player: int)

const WALL_LAYER: int = 1
const BALL_LAYER: int = 2

@export var config: PhysicsConfig
@export var field_color: Color = Color(0.09, 0.12, 0.18)
@export var rail_color: Color = Color(0.18, 0.22, 0.3)
@export var line_color: Color = Color(1, 1, 1, 0.18)
@export var player_colors: Array[Color] = [Color(0.2, 0.75, 1.0), Color(1.0, 0.4, 0.35)]

var field: Rect2 = Rect2()
var goal_half_width: float = 0.0
var mode: int = GameMode.PONG

var _generated: Node2D


func _ready() -> void:
	_generated = Node2D.new()
	_generated.name = "Generated"
	add_child(_generated)


## Recomputes the field from the visible rect. Safe to call on every resize.
func rebuild(visible_rect: Rect2) -> void:
	var border: float = config.border_ratio * visible_rect.size.x
	field = visible_rect.grow(-border)
	goal_half_width = field.size.x * 0.5 if mode == GameMode.PONG else config.goal_width_ratio * field.size.x * 0.5
	_rebuild_colliders()
	queue_redraw()
	layout_changed.emit(field)


func get_center() -> Vector2:
	return field.get_center()


## Spot where the ball is placed for a serve toward `receiving_player`.
func get_serve_position(receiving_player: int) -> Vector2:
	var offset: float = config.serve_offset_ratio * field.size.y
	var direction: float = 1.0 if receiving_player == Players.BOTTOM else -1.0
	return field.get_center() + Vector2(0.0, offset * direction)


## Rect the given player's mallet centre may move in: their own half, inset by
## `inset`, allowed to reach the centre line.
func get_half_rect(player_id: int, inset: float) -> Rect2:
	var cy: float = field.get_center().y
	var x0: float = field.position.x + inset
	var width: float = maxf(field.size.x - 2.0 * inset, 0.0)
	if player_id == Players.BOTTOM:
		return Rect2(x0, cy, width, maxf(field.end.y - inset - cy, 0.0))
	return Rect2(x0, field.position.y + inset, width, maxf(cy - field.position.y - inset, 0.0))


func _rebuild_colliders() -> void:
	for child: Node in _generated.get_children():
		child.queue_free()
	var thick: float = config.wall_thickness_ratio * field.size.x
	var cx: float = field.get_center().x
	var left: float = field.position.x
	var right: float = field.end.x
	var top: float = field.position.y
	var bottom: float = field.end.y
	# Side rails (extend beyond the ends so the ball can never slip past a corner).
	_add_wall("RailLeft", Rect2(left - thick, top - thick, thick, field.size.y + 2.0 * thick))
	_add_wall("RailRight", Rect2(right, top - thick, thick, field.size.y + 2.0 * thick))
	var ball_ratio: float = config.pong_ball_radius_ratio if mode == GameMode.PONG else config.ball_radius_ratio
	var ball_diameter: float = 2.0 * ball_ratio * field.size.x
	var sensor_depth: float = field.size.y
	if mode == GameMode.PONG:
		# Whole end line is open: the ball fully passing it = point for the other player.
		_add_goal("GoalTop", Players.TOP,
			Rect2(left - thick, top - ball_diameter - sensor_depth, field.size.x + 2.0 * thick, sensor_depth))
		_add_goal("GoalBottom", Players.BOTTOM,
			Rect2(left - thick, bottom + ball_diameter, field.size.x + 2.0 * thick, sensor_depth))
		return
	# End rails with a goal mouth in the middle.
	_add_wall("RailTopLeft", Rect2(left - thick, top - thick, cx - goal_half_width - left + thick, thick))
	_add_wall("RailTopRight", Rect2(cx + goal_half_width, top - thick, right + thick - cx - goal_half_width, thick))
	_add_wall("RailBottomLeft", Rect2(left - thick, bottom, cx - goal_half_width - left + thick, thick))
	_add_wall("RailBottomRight", Rect2(cx + goal_half_width, bottom, right + thick - cx - goal_half_width, thick))
	# Goal sensors start one ball diameter behind the goal line: the ball must fully cross it.
	_add_goal("GoalTop", Players.TOP,
		Rect2(cx - goal_half_width - thick, top - ball_diameter - sensor_depth, 2.0 * (goal_half_width + thick), sensor_depth))
	_add_goal("GoalBottom", Players.BOTTOM,
		Rect2(cx - goal_half_width - thick, bottom + ball_diameter, 2.0 * (goal_half_width + thick), sensor_depth))


func _add_wall(wall_name: String, rect: Rect2) -> void:
	var body := StaticBody2D.new()
	body.name = wall_name
	body.collision_layer = WALL_LAYER
	body.collision_mask = 0
	var material := PhysicsMaterial.new()
	material.bounce = 0.0  # ball carries the bounce; Godot adds both values
	material.friction = 0.0
	body.physics_material_override = material
	body.add_child(_rect_shape(rect))
	_generated.add_child(body)


func _add_goal(goal_name: String, defending_player: int, rect: Rect2) -> void:
	var area := Area2D.new()
	area.name = goal_name
	area.collision_layer = 0
	area.collision_mask = BALL_LAYER
	area.monitorable = false
	area.add_child(_rect_shape(rect))
	area.body_entered.connect(_on_goal_body_entered.bind(defending_player))
	_generated.add_child(area)


func _rect_shape(rect: Rect2) -> CollisionShape2D:
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	var collision := CollisionShape2D.new()
	collision.shape = shape
	collision.position = rect.get_center()
	return collision


func _on_goal_body_entered(body: Node2D, defending_player: int) -> void:
	if body is Ball:
		goal_entered.emit(defending_player)


func _draw() -> void:
	if field.size == Vector2.ZERO:
		return
	var visible := get_viewport_rect()
	draw_rect(Rect2(visible.position - visible.size, visible.size * 3.0), rail_color)
	draw_rect(field, field_color)
	var cx: float = field.get_center().x
	var cy: float = field.get_center().y
	var w: float = field.size.x
	var line_width: float = max(w * 0.006, 1.0)
	# Half tint so each player sees their own territory.
	var half_h: float = field.size.y * 0.5
	draw_rect(Rect2(field.position.x, cy, w, half_h), Color(player_colors[Players.BOTTOM], 0.05))
	draw_rect(Rect2(field.position.x, field.position.y, w, half_h), Color(player_colors[Players.TOP], 0.05))
	var mouth_h: float = max(field.position.y - visible.position.y, line_width * 3.0)
	if mode == GameMode.PONG:
		_draw_pong(cx, cy, w, line_width, mouth_h)
	else:
		_draw_air_hockey(cx, cy, w, line_width, mouth_h)


func _draw_pong(cx: float, cy: float, w: float, line_width: float, mouth_h: float) -> void:
	# Classic dashed centre net.
	var dash: float = w * 0.035
	var x: float = field.position.x
	while x < field.end.x:
		draw_line(Vector2(x, cy), Vector2(minf(x + dash, field.end.x), cy), line_color, line_width * 1.5)
		x += dash * 2.0
	# Each end line glows in the colour of the player defending it.
	draw_rect(Rect2(field.position.x, field.position.y - mouth_h, w, mouth_h), Color(player_colors[Players.TOP], 0.8))
	draw_rect(Rect2(field.position.x, field.end.y, w, mouth_h), Color(player_colors[Players.BOTTOM], 0.8))


func _draw_air_hockey(cx: float, cy: float, w: float, line_width: float, mouth_h: float) -> void:
	draw_line(Vector2(field.position.x, cy), Vector2(field.end.x, cy), line_color, line_width)
	draw_arc(Vector2(cx, cy), w * 0.16, 0.0, TAU, 64, line_color, line_width)
	var crease_radius: float = goal_half_width * 1.15
	draw_arc(Vector2(cx, field.position.y), crease_radius, 0.0, PI, 48, Color(player_colors[Players.TOP], 0.5), line_width)
	draw_arc(Vector2(cx, field.end.y), crease_radius, PI, TAU, 48, Color(player_colors[Players.BOTTOM], 0.5), line_width)
	draw_rect(Rect2(cx - goal_half_width, field.position.y - mouth_h, goal_half_width * 2.0, mouth_h), player_colors[Players.TOP])
	draw_rect(Rect2(cx - goal_half_width, field.end.y, goal_half_width * 2.0, mouth_h), player_colors[Players.BOTTOM])
