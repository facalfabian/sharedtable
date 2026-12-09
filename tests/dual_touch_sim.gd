extends SceneTree
## Headless smoke test for BOTH modes: injects simultaneous touches and checks
## the start menu, ownership, paddle/mallet bounds, hits, scoring, pause,
## mode switching and the win screen. Run with:
##   godot --headless --path . --script res://tests/dual_touch_sim.gd

var _failures: int = 0
var main: Node
var table: Table
var touch: TouchController
var ball: Ball
var hud: Hud
var score: ScoreManager
var paddles: Array[Paddle] = []
var mallets: Array[Mallet] = []
var f: Rect2


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(10)
	table = main.get_node("Table")
	touch = main.get_node("TouchController")
	ball = main.get_node("Ball")
	hud = main.get_node("Hud")
	score = main.get_node("ScoreManager")
	paddles = [main.get_node("PaddleBottom"), main.get_node("PaddleTop")]
	mallets = [main.get_node("MalletBottom"), main.get_node("MalletTop")]
	f = table.field
	print("field=", f)

	print("== Start screen")
	_check(main.get_mode() == GameMode.PONG, "default mode is Pong")
	_check(hud.is_menu_visible(), "start menu visible")
	var top_pong: Vector2 = hud.get_option_center(Players.TOP, "pong")
	_check(top_pong.y < f.get_center().y, "top player has own (rotated) PONG tile in top half")
	await _tap(5, hud.get_option_center(Players.TOP, "points"))
	_check(score.points_to_win == 11, "points tile cycles 7 -> 11")
	await _tap(5, hud.get_option_center(Players.TOP, "points"))
	await _tap(5, hud.get_option_center(Players.TOP, "points"))
	_check(score.points_to_win == 7, "points tile cycles back to 7")
	_touch(6, hud.get_option_center(Players.BOTTOM, "pong"), true)
	await _frames(2)
	_check(not hud.is_menu_visible() and main.get_mode() == GameMode.PONG, "tap PONG starts Pong")
	_check(not touch.is_player_touching(Players.BOTTOM), "menu tap does not grab a paddle")
	_touch(6, Vector2.ZERO, false)
	_check(table.get_node("Generated").get_child_count() > 0, "table built")

	await _pong_tests()
	await _mode_switch_to_air_hockey()
	await _air_hockey_tests()
	await _win_screen_tests()

	print("RESULT: ", "PASS" if _failures == 0 else "FAIL (%d)" % _failures)
	quit(1 if _failures > 0 else 0)


func _pong_tests() -> void:
	print("== Pong")
	var bottom: Paddle = paddles[Players.BOTTOM]
	var top: Paddle = paddles[Players.TOP]
	var bottom_y: float = bottom.global_position.y
	var top_y: float = top.global_position.y
	_check(bottom_y > f.position.y + f.size.y * 0.85, "bottom paddle near bottom end (y=%.0f)" % bottom_y)
	_check(top_y < f.position.y + f.size.y * 0.15, "top paddle near top end (y=%.0f)" % top_y)

	# Two simultaneous fingers anywhere in their own half move only x.
	_touch(0, _p(0.5, 0.6), true)
	_touch(1, _p(0.5, 0.4), true)
	await _frames(2)
	_check(touch.is_player_touching(Players.BOTTOM) and touch.is_player_touching(Players.TOP), "both players own a finger")
	_drag(0, _p(0.3, 0.7))
	_drag(1, _p(0.7, 0.3))
	await _frames(40)
	_check(absf(bottom.global_position.x - _p(0.3, 0).x) < 2.0, "bottom paddle follows finger 0 x")
	_check(absf(top.global_position.x - _p(0.7, 0).x) < 2.0, "top paddle follows finger 1 x")
	_check(bottom.global_position.y == bottom_y and top.global_position.y == top_y, "paddles never leave their end line")

	# Finger 0 slides deep into the top half: still bottom's finger, top unaffected.
	_drag(0, _p(0.8, 0.1))
	await _frames(40)
	_check(absf(bottom.global_position.x - _p(0.8, 0).x) < 2.0, "ownership kept across centre line")
	_check(absf(top.global_position.x - _p(0.7, 0).x) < 2.0, "top paddle unaffected by finger 0")

	# Bounds: paddle stays inside the field width.
	_drag(0, _p(-0.5, 0.8))
	_drag(1, _p(1.5, 0.2))
	await _frames(60)
	_check(absf(bottom.global_position.x - (f.position.x + bottom.half_width)) < 0.5, "bottom paddle clamped at left rail")
	_check(absf(top.global_position.x - (f.end.x - top.half_width)) < 0.5, "top paddle clamped at right rail")

	# Extra finger in an owned half is ignored.
	_touch(2, _p(0.9, 0.9), true)
	_drag(2, _p(0.95, 0.95))
	await _frames(20)
	_check(absf(bottom.global_position.x - (f.position.x + bottom.half_width)) < 0.5, "extra finger 2 ignored")
	_touch(2, _p(0.95, 0.95), false)

	# Release + re-grab.
	_touch(0, _p(0, 0.8), false)
	await _frames(2)
	_check(not touch.is_player_touching(Players.BOTTOM) and touch.is_player_touching(Players.TOP), "bottom released, top still held")
	_touch(0, _p(0.5, 0.9), true)
	await _frames(40)
	_check(absf(bottom.global_position.x - _p(0.5, 0).x) < 2.0, "new bottom finger accepted at once")
	_touch(1, _p(0.5, 0.2), true)  # same index, already owned: ignored
	_drag(1, _p(0.5, 0.2))
	await _frames(40)

	# Paddle hits: wait for the serve so the flow doesn't relaunch the ball.
	await _until_playing()
	ball.reset_to(Vector2(bottom.global_position.x, f.position.y + f.size.y * 0.7))
	await _frames(2)
	var incoming: float = f.size.x * 0.9
	ball.launch(Vector2(0.0, incoming))
	await _frames(70)
	_check(ball.linear_velocity.y < 0.0, "centre hit sends ball back up (v=%s)" % ball.linear_velocity)
	_check(absf(ball.linear_velocity.x) < incoming * 0.15, "centre hit leaves nearly straight")
	_check(ball.linear_velocity.length() > incoming * 1.01, "rally speed-up (%.0f > %.0f)" % [ball.linear_velocity.length(), incoming])

	ball.reset_to(Vector2(bottom.global_position.x + bottom.half_width * 0.7, f.position.y + f.size.y * 0.7))
	await _frames(2)
	ball.launch(Vector2(0.0, incoming))
	await _frames(70)
	_check(ball.linear_velocity.y < 0.0 and ball.linear_velocity.x > incoming * 0.3, "edge hit angles the ball outward (v=%s)" % ball.linear_velocity)

	# Faster paddle = stronger shot (direct, deterministic check of the response).
	var probe := Vector2(bottom.global_position.x, bottom.global_position.y - bottom.half_thickness - ball.radius - 1.0)
	ball._last_position = probe
	var v_in := Vector2(0.0, incoming)
	var still: Array = ball._resolve_paddle(_fake_paddle(bottom, 0.0), probe + Vector2(0, 3), v_in)
	ball._last_position = probe
	var swing: Array = ball._resolve_paddle(_fake_paddle(bottom, f.size.x * 3.0), probe + Vector2(0, 3), v_in)
	_check(not still.is_empty() and not swing.is_empty(), "paddle face detected")
	if not still.is_empty() and not swing.is_empty():
		_check((swing[1] as Vector2).length() > (still[1] as Vector2).length(), "swinging paddle hits harder (%.0f > %.0f)" % [(swing[1] as Vector2).length(), (still[1] as Vector2).length()])
		_check((swing[1] as Vector2).x > (still[1] as Vector2).x, "paddle motion adds sideways english")

	# Miss the paddle = opponent scores.
	await _until_playing()
	var top_before: int = score.get_score(Players.TOP)
	ball.reset_to(_p(0.5, 0.8))
	await _frames(2)
	ball.launch(Vector2(0.0, f.size.x * 1.5))  # bottom paddle is centred too: move it away first
	_drag(0, _p(0.05, 0.9))
	await _frames(90)
	_check(score.get_score(Players.TOP) == top_before + 1, "ball past bottom end = point for top (%d -> %d)" % [top_before, score.get_score(Players.TOP)])

	# Side rails: fast ball never tunnels, keeps moving toward an end.
	await _until_playing()
	ball.reset_to(_p(0.5, 0.5))
	await _frames(2)
	ball.launch(Vector2(f.size.x * 2.5, f.size.x * 0.2))
	var escaped: bool = false
	var bounced: bool = false
	for i: int in 30:
		await physics_frame
		if ball.global_position.x > f.end.x + 1.0 or ball.global_position.x < f.position.x - 1.0:
			escaped = true
		if ball.linear_velocity.x < 0.0:
			bounced = true
	_check(not escaped and bounced, "ball bounces off side rail, no tunnelling")
	var ratio: float = absf(ball.linear_velocity.y) / maxf(ball.linear_velocity.length(), 1.0)
	_check(ratio >= config_min_vertical() - 0.01, "after rail bounce the ball keeps >= min vertical share (%.2f)" % ratio)

	# Pause / resume.
	_touch(0, _p(0, 0.9), false)
	_touch(1, _p(0, 0.2), false)
	await _until_playing()
	await _frames(5)
	await _tap(7, hud.get_option_center(Players.TOP, "pause"))
	_check(main.is_paused() and paused, "top player's pause button pauses")
	var frozen: Vector2 = ball.global_position
	await _frames(30)
	_check(ball.global_position.distance_to(frozen) < 0.5, "ball frozen while paused")
	_check(hud.get_option_center(Players.BOTTOM, "resume") != Vector2.INF, "pause menu shown to bottom player too")
	await _tap(7, hud.get_option_center(Players.BOTTOM, "resume"))
	_check(not main.is_paused() and not paused, "resume continues")


func _mode_switch_to_air_hockey() -> void:
	print("== Mode switch")
	await _tap(8, hud.get_option_center(Players.BOTTOM, "pause"))
	await _tap(8, hud.get_option_center(Players.BOTTOM, "menu"))
	_check(hud.is_menu_visible() and not paused, "back to start screen")
	await _tap(8, hud.get_option_center(Players.TOP, "air_hockey"))
	_check(main.get_mode() == GameMode.AIR_HOCKEY, "AIR HOCKEY selected")
	_check(mallets[0].visible and not paddles[0].visible, "mallets shown, paddles hidden")
	_check(table.get_node("Generated").get_child_count() > 0, "air hockey table built")
	_check(score.get_score(Players.BOTTOM) == 0 and score.get_score(Players.TOP) == 0, "score reset on new mode")
	f = table.field


func _air_hockey_tests() -> void:
	print("== Air Hockey")
	var bottom: Mallet = mallets[Players.BOTTOM]
	var top: Mallet = mallets[Players.TOP]
	await _frames(5)
	_touch(0, _p(0.5, 0.85), true)
	_touch(1, _p(0.5, 0.15), true)
	await _frames(2)
	_drag(0, _p(0.2, 0.8))
	_drag(1, _p(0.8, 0.2))
	await _frames(40)
	_check(bottom.global_position.distance_to(_p(0.2, 0.8)) < 3.0, "bottom mallet follows finger 0")
	_check(top.global_position.distance_to(_p(0.8, 0.2)) < 3.0, "top mallet follows finger 1")
	_drag(0, _p(0.5, 0.1))
	await _frames(40)
	_check(bottom.global_position.y >= f.get_center().y - 0.5, "bottom mallet stays in own half")
	_check(top.global_position.distance_to(_p(0.8, 0.2)) < 3.0, "top mallet unaffected by finger 0")
	_touch(0, _p(0.5, 0.1), false)
	_touch(1, _p(0.8, 0.2), false)

	# Mallet hit.
	_touch(3, _p(0.5, 0.92), true)
	await _frames(40)
	ball.reset_to(_p(0.5, 0.65))
	await _frames(3)
	_drag(3, _p(0.5, 0.52))
	await _frames(12)
	_check(ball.linear_velocity.y < -100.0, "puck shot upward by mallet hit (v=%s)" % ball.linear_velocity)
	_touch(3, _p(0.5, 0.52), false)

	# Goal mouth scores; end rail beside it does not (wait out any goal pause first).
	await _frames(150)
	var before: int = score.get_score(Players.BOTTOM)
	ball.reset_to(_p(0.5, 0.3))
	await _frames(3)
	ball.linear_velocity = Vector2(0.0, -1500.0)
	await _frames(90)
	_check(score.get_score(Players.BOTTOM) == before + 1, "puck into top goal scores")
	await _frames(150)
	before = score.get_score(Players.BOTTOM)
	ball.reset_to(_p(0.08, 0.3))
	await _frames(3)
	ball.linear_velocity = Vector2(0.0, -1500.0)
	await _frames(40)
	_check(score.get_score(Players.BOTTOM) == before and ball.global_position.y > f.position.y, "end rail beside goal bounces, no point")


func _win_screen_tests() -> void:
	print("== Win screen")
	await _frames(150)
	for i: int in score.points_to_win:
		score.add_point(Players.TOP)
	await _frames(2)
	_check(hud.is_menu_visible() and hud.get_option_center(Players.BOTTOM, "rematch") != Vector2.INF, "win screen with rematch for both")
	await _tap(9, hud.get_option_center(Players.TOP, "rematch"))
	_check(hud.is_menu_visible(), "rematch locked for a moment (no accidental skip)")
	await _frames(130)
	await _tap(9, hud.get_option_center(Players.TOP, "rematch"))
	_check(not hud.is_menu_visible() and score.get_score(Players.TOP) == 0, "rematch starts new match")
	_check(score.get_match_wins(Players.TOP) == 1, "series counts the won match")


func config_min_vertical() -> float:
	return ball.config.pong_min_vertical_ratio


func _fake_paddle(model: Paddle, vx: float) -> Paddle:
	var p := Paddle.new()
	p.player_id = model.player_id
	p.half_width = model.half_width
	p.half_thickness = model.half_thickness
	p.velocity = Vector2(vx, 0.0)
	p.position = model.global_position
	p.config = model.config
	root.add_child(p)
	p.set_physics_process(false)
	p.queue_free.call_deferred()
	return p


func _until_playing() -> void:
	for i: int in 600:
		if main.get("_state") == 2:  # State.PLAYING
			return
		await physics_frame


func _p(x: float, y: float) -> Vector2:
	return f.position + f.size * Vector2(x, y)


func _tap(index: int, pos: Vector2) -> void:
	if pos == Vector2.INF:
		_check(false, "tile to tap is visible")
		return
	_touch(index, pos, true)
	await _frames(2)
	_touch(index, pos, false)
	await _frames(2)


func _touch(index: int, pos: Vector2, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = pos
	e.pressed = pressed
	root.push_input(e, true)


func _drag(index: int, pos: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = index
	e.position = pos
	root.push_input(e, true)


func _frames(n: int) -> void:
	for i: int in n:
		await physics_frame


func _check(ok: bool, label: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + label)
	if not ok:
		_failures += 1
