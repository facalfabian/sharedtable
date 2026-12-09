extends Node2D
## Game flow only: wires the systems together via signals and runs
## start screen -> serve -> play -> point -> serve ... -> win screen -> rematch,
## plus pause. Mode-specific physics lives in Ball/Table/Paddle/Mallet.

enum State { MENU, SERVING, PLAYING, POINT_PAUSE, PAUSED, MATCH_OVER }

const POINT_TARGETS: Array[int] = [5, 7, 11]

@export var config: PhysicsConfig
@export_range(0.1, 5.0, 0.05) var goal_pause_seconds: float = 0.9
## Pong: time the ball waits in the centre before it is served.
@export_range(0.0, 3.0, 0.05) var serve_delay_seconds: float = 0.8
## Win screen ignores taps for this long, so a last hit doesn't skip it.
@export_range(0.0, 5.0, 0.05) var restart_lock_seconds: float = 0.8

var _state: State = State.MENU
var _state_before_pause: State = State.PLAYING
var _mode: int = GameMode.DEFAULT
var _serve_token: int = 0
var _match_over_since: float = 0.0
var _has_layout: bool = false

@onready var _table: Table = $Table
@onready var _ball: Ball = $Ball
@onready var _mallets: Array[Mallet] = [$MalletBottom, $MalletTop]
@onready var _paddles: Array[Paddle] = [$PaddleBottom, $PaddleTop]
@onready var _touch: TouchController = $TouchController
@onready var _score: ScoreManager = $ScoreManager
@onready var _hud: Hud = $Hud
@onready var _fx: HitFx = $HitFx
@onready var _sfx: Sfx = $Sfx
@onready var _haptics: Haptics = $Haptics


func _ready() -> void:
	_table.config = config
	_ball.config = config
	for mallet: Mallet in _mallets:
		mallet.config = config
	for paddle: Paddle in _paddles:
		paddle.config = config
	_ball.set_hitters(_mallets, _paddles)

	_table.goal_entered.connect(_on_goal_entered)
	_table.layout_changed.connect(_on_layout_changed)
	_touch.player_touch_started.connect(_on_touch_started)
	_touch.player_touch_moved.connect(_on_touch_moved)
	_touch.player_touch_ended.connect(_on_touch_ended)
	_touch.screen_pressed.connect(_on_screen_pressed)
	_touch.restart_requested.connect(_on_restart_key)
	_score.score_changed.connect(_hud.show_scores)
	_score.match_won.connect(_on_match_won)
	_hud.option_chosen.connect(_on_option_chosen)
	_ball.paddle_hit.connect(_on_ball_paddle_hit)
	_ball.wall_hit.connect(_on_ball_wall_hit)
	get_viewport().size_changed.connect(_rebuild_layout)

	_apply_mode(GameMode.DEFAULT)
	show_start_menu()


func get_mode() -> int:
	return _mode


func is_paused() -> bool:
	return _state == State.PAUSED


## Starts a fresh match in `mode` (also used by the start screen and tests).
func start_match(mode: int) -> void:
	get_tree().paused = false
	if mode != _mode:
		_score.reset_series()
	_apply_mode(mode)
	_set_players_visible(true)
	_hud.hide_menu()
	_hud.set_in_game(true)
	_score.reset()
	_hud.clear_messages()
	_reset_players()
	_serve(Players.BOTTOM if randf() < 0.5 else Players.TOP)


func show_start_menu() -> void:
	get_tree().paused = false
	_serve_token += 1
	_state = State.MENU
	_ball.reset_to(_table.field.get_center())
	_set_players_visible(false)
	var options: Array = [
		{"id": "pong", "text": "PONG", "highlight": _mode == GameMode.PONG},
		{"id": "air_hockey", "text": "AIR HOCKEY", "highlight": _mode == GameMode.AIR_HOCKEY},
		{"id": "points", "text": "BIS %d PUNKTE  (ändern)" % _score.points_to_win},
	]
	var subtitle: String = "Tippe einen Modus zum Starten"
	_hud.show_menu(["SHAREDTABLE", "SHAREDTABLE"] as Array[String], [subtitle, subtitle] as Array[String], options)


func pause() -> void:
	if _state in [State.MENU, State.PAUSED, State.MATCH_OVER]:
		return
	_state_before_pause = _state
	_state = State.PAUSED
	get_tree().paused = true
	var options: Array = [
		{"id": "resume", "text": "WEITER", "highlight": true},
		{"id": "restart", "text": "NEUSTART"},
		{"id": "menu", "text": "MODUS WÄHLEN"},
	]
	_hud.show_menu(["PAUSE", "PAUSE"] as Array[String], ["", ""] as Array[String], options)


func resume() -> void:
	if _state != State.PAUSED:
		return
	_hud.hide_menu()
	_hud.set_in_game(true)
	_state = _state_before_pause
	get_tree().paused = false


func _apply_mode(mode: int) -> void:
	_mode = mode
	_table.mode = mode
	var pong: bool = mode == GameMode.PONG
	for paddle: Paddle in _paddles:
		paddle.set_physics_process(pong)
	for mallet: Mallet in _mallets:
		mallet.set_physics_process(not pong)
	_set_players_visible(true)
	_rebuild_layout()


## Shows the paddles (Pong) or mallets (Air Hockey) of the current mode.
func _set_players_visible(value: bool) -> void:
	var pong: bool = _mode == GameMode.PONG
	for paddle: Paddle in _paddles:
		paddle.visible = value and pong
	for mallet: Mallet in _mallets:
		mallet.visible = value and not pong


func _rebuild_layout() -> void:
	_table.rebuild(get_viewport().get_visible_rect())


func _on_layout_changed(field: Rect2) -> void:
	_touch.set_split_y(field.get_center().y)
	for mallet: Mallet in _mallets:
		var inset: float = config.mallet_radius_ratio * field.size.x
		mallet.configure(field.size.x, _table.get_half_rect(mallet.player_id, inset))
	for paddle: Paddle in _paddles:
		paddle.configure(field)
	_ball.configure(_mode, field, _table.goal_half_width)
	_hud.layout(field)
	_fx.configure(field)
	if not _has_layout:
		_has_layout = true
		_reset_players()


func _reset_players() -> void:
	var field: Rect2 = _table.field
	var home_offset: float = field.size.y * 0.38
	_mallets[Players.BOTTOM].place_at(field.get_center() + Vector2(0.0, home_offset))
	_mallets[Players.TOP].place_at(field.get_center() - Vector2(0.0, home_offset))
	for paddle: Paddle in _paddles:
		paddle.center_on(field.get_center().x)


## Puts the ball in play toward `receiving_player` (the one who just conceded).
func _serve(receiving_player: int) -> void:
	_serve_token += 1
	var token: int = _serve_token
	if _mode == GameMode.AIR_HOCKEY:
		_ball.reset_to(_table.get_serve_position(receiving_player))
		_hud.clear_messages()
		_state = State.PLAYING
		return
	_state = State.SERVING
	_ball.reset_to(_table.field.get_center())
	_hud.show_serve(receiving_player)
	await get_tree().create_timer(serve_delay_seconds, false).timeout
	if token != _serve_token or _state != State.SERVING:
		return
	var direction: float = 1.0 if receiving_player == Players.BOTTOM else -1.0
	var angle: float = deg_to_rad(randf_range(-config.pong_serve_angle_deg, config.pong_serve_angle_deg))
	var speed: float = config.pong_serve_speed_ratio * _table.field.size.x
	_ball.launch(Vector2(sin(angle), cos(angle) * direction) * speed)
	_hud.clear_messages()
	_state = State.PLAYING


func _on_goal_entered(defending_player: int) -> void:
	if _state != State.PLAYING:
		return
	var scorer: int = Players.opponent(defending_player)
	_state = State.POINT_PAUSE
	_score.add_point(scorer)
	if _score.is_match_over():
		return  # _on_match_won handles the rest
	_hud.show_point(scorer, _mode)
	_sfx.play_score()
	_haptics.score()
	_serve_token += 1
	var token: int = _serve_token
	await get_tree().create_timer(goal_pause_seconds, false).timeout
	if token != _serve_token or _state != State.POINT_PAUSE:
		return
	_serve(defending_player)


func _on_match_won(winner: int) -> void:
	_state = State.MATCH_OVER
	_serve_token += 1
	_match_over_since = Time.get_ticks_msec() / 1000.0
	_ball.reset_to(_table.field.get_center())
	_sfx.play_win()
	_haptics.win()
	_hud.flash(_hud.player_colors[winner])
	var titles: Array[String] = ["", ""]
	var subtitles: Array[String] = ["", ""]
	for player_id: int in Players.COUNT:
		var other: int = Players.opponent(player_id)
		titles[player_id] = "GEWONNEN!" if player_id == winner else "VERLOREN"
		subtitles[player_id] = "%d : %d   ·   Serie %d : %d" % [
			_score.get_score(player_id), _score.get_score(other),
			_score.get_match_wins(player_id), _score.get_match_wins(other)]
	var options: Array = [
		{"id": "rematch", "text": "REVANCHE", "highlight": true},
		{"id": "menu", "text": "MODUS WÄHLEN"},
	]
	_hud.show_menu(titles, subtitles, options)


func _on_screen_pressed(world_position: Vector2) -> void:
	if _state == State.MATCH_OVER and Time.get_ticks_msec() / 1000.0 - _match_over_since < restart_lock_seconds:
		_touch.consume_press()
		return
	if _hud.press_at(world_position):
		_touch.consume_press()  # UI taps never move a paddle


func _on_option_chosen(option_id: String) -> void:
	_sfx.play_tap()
	match option_id:
		"pong":
			start_match(GameMode.PONG)
		"air_hockey":
			start_match(GameMode.AIR_HOCKEY)
		"points":
			var i: int = POINT_TARGETS.find(_score.points_to_win)
			_score.points_to_win = POINT_TARGETS[(i + 1) % POINT_TARGETS.size()]
			_score.reset_series()
			show_start_menu()
		"pause":
			pause()
		"resume":
			resume()
		"restart", "rematch":
			start_match(_mode)
		"menu":
			show_start_menu()


func _on_restart_key() -> void:
	start_match(_mode)


func _on_ball_paddle_hit(player_id: int, strength: float, at: Vector2) -> void:
	_sfx.play_hit(strength)
	_haptics.hit(strength)
	_fx.burst(at, _hud.player_colors[player_id], strength)


func _on_ball_wall_hit(strength: float, at: Vector2) -> void:
	_sfx.play_wall(strength)
	_fx.burst(at, Color(1, 1, 1, 0.6), strength * 0.5)


func _on_touch_started(player_id: int, world_position: Vector2) -> void:
	if _mode == GameMode.PONG:
		_paddles[player_id].grab(world_position)
	else:
		_mallets[player_id].grab(world_position)


func _on_touch_moved(player_id: int, world_position: Vector2) -> void:
	_paddles[player_id].move_target(world_position)
	_mallets[player_id].move_target(world_position)


func _on_touch_ended(player_id: int) -> void:
	_paddles[player_id].release()
	_mallets[player_id].release()
