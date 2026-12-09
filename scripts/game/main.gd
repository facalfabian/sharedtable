extends Node2D
## Game flow only: wires the systems together via signals and runs the
## serve -> play -> goal -> serve loop plus match restart.

enum State { PLAYING, GOAL_PAUSE, MATCH_OVER }

@export var config: PhysicsConfig
@export_range(0.1, 5.0, 0.05) var goal_pause_seconds: float = 0.9
@export_range(0.0, 5.0, 0.05) var restart_lock_seconds: float = 0.8

var _state: State = State.PLAYING
var _serve_token: int = 0
var _match_over_since: float = 0.0
var _has_layout: bool = false

@onready var _table: Table = $Table
@onready var _ball: Ball = $Ball
@onready var _mallets: Array[Mallet] = [$MalletBottom, $MalletTop]
@onready var _touch: TouchController = $TouchController
@onready var _score: ScoreManager = $ScoreManager
@onready var _hud: Hud = $Hud


func _ready() -> void:
	_table.config = config
	_ball.config = config
	for mallet: Mallet in _mallets:
		mallet.config = config
	_ball.set_mallets(_mallets)

	_table.goal_entered.connect(_on_goal_entered)
	_table.layout_changed.connect(_on_layout_changed)
	_touch.player_touch_started.connect(_on_touch_started)
	_touch.player_touch_moved.connect(_on_touch_moved)
	_touch.player_touch_ended.connect(_on_touch_ended)
	_touch.screen_pressed.connect(_on_screen_pressed)
	_touch.restart_requested.connect(_restart_match)
	_score.score_changed.connect(_hud.show_scores)
	_score.match_won.connect(_on_match_won)
	get_viewport().size_changed.connect(_rebuild_layout)

	_rebuild_layout()
	_restart_match()


func _rebuild_layout() -> void:
	_table.rebuild(get_viewport().get_visible_rect())


func _on_layout_changed(field: Rect2) -> void:
	_touch.set_split_y(field.get_center().y)
	for mallet: Mallet in _mallets:
		var inset: float = config.mallet_radius_ratio * field.size.x
		mallet.configure(field.size.x, _table.get_half_rect(mallet.player_id, inset))
	_ball.configure(field, _table.goal_half_width)
	_hud.layout(field)
	if not _has_layout:
		_has_layout = true
		_reset_positions(Players.BOTTOM)


func _restart_match() -> void:
	_score.reset()
	_hud.show_ready()
	_reset_positions(Players.BOTTOM if randf() < 0.5 else Players.TOP)
	_state = State.PLAYING


func _reset_positions(receiving_player: int) -> void:
	_serve_token += 1
	var field: Rect2 = _table.field
	var home_offset: float = field.size.y * 0.38
	_mallets[Players.BOTTOM].place_at(field.get_center() + Vector2(0.0, home_offset))
	_mallets[Players.TOP].place_at(field.get_center() - Vector2(0.0, home_offset))
	_ball.reset_to(_table.get_serve_position(receiving_player))


func _on_goal_entered(defending_player: int) -> void:
	if _state != State.PLAYING:
		return
	var scorer: int = Players.opponent(defending_player)
	_state = State.GOAL_PAUSE
	_score.add_point(scorer)
	if _score.is_match_over():
		return  # _on_match_won handles the rest
	_hud.show_goal(scorer)
	_serve_token += 1
	var token: int = _serve_token
	await get_tree().create_timer(goal_pause_seconds).timeout
	if token != _serve_token or _state != State.GOAL_PAUSE:
		return
	_hud.show_ready()
	_ball.reset_to(_table.get_serve_position(defending_player))
	_state = State.PLAYING


func _on_match_won(winner: int) -> void:
	_state = State.MATCH_OVER
	_match_over_since = Time.get_ticks_msec() / 1000.0
	_hud.show_winner(winner)


func _on_screen_pressed(_world_position: Vector2) -> void:
	if _state != State.MATCH_OVER:
		return
	if Time.get_ticks_msec() / 1000.0 - _match_over_since < restart_lock_seconds:
		return
	_restart_match()


func _on_touch_started(player_id: int, world_position: Vector2) -> void:
	_mallets[player_id].grab(world_position)


func _on_touch_moved(player_id: int, world_position: Vector2) -> void:
	_mallets[player_id].move_target(world_position)


func _on_touch_ended(player_id: int) -> void:
	_mallets[player_id].release()
