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
	_check(main.get_format() == {"points": 7}, "default format: first to 7")
	await _tap(5, hud.get_option_center(Players.TOP, "format"))
	_check(main.get_format() == {"points": 11}, "format tile cycles 7 -> 11")
	await _tap(5, hud.get_option_center(Players.TOP, "format"))
	_check(main.get_format() == {"seconds": 60}, "format tile cycles 11 -> 1 minute")
	for i: int in 4:
		await _tap(5, hud.get_option_center(Players.TOP, "format"))
	_check(main.get_format() == {"points": 7}, "format tile cycles back to 7")
	_check(not main.are_power_ups_on(), "power-ups off by default")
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
	await _rally_shrink_tests()
	await _timed_tests()
	await _power_up_tests()
	await _air_hockey_power_up_tests()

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
	_check(main.get_rally_hits() >= 1, "paddle hit counts in the rally")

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


func _to_menu() -> void:
	await _frames(5)
	if hud.is_menu_visible():
		await _frames(120)  # win screen ignores taps for restart_lock_seconds
	else:
		await _tap(8, hud.get_option_center(Players.BOTTOM, "pause"))
	await _tap(8, hud.get_option_center(Players.BOTTOM, "menu"))


func _rally_shrink_tests() -> void:
	print("== Rally paddle shrink (Pong)")
	var cfg: PhysicsConfig = ball.config
	await _to_menu()
	await _tap(8, hud.get_option_center(Players.BOTTOM, "pong"))
	f = table.field
	await _until_playing()
	var bottom: Paddle = paddles[Players.BOTTOM]
	var full: float = bottom.half_width
	for i: int in cfg.rally_shrink_after_hits:
		ball.paddle_hit.emit(Players.BOTTOM, 0.5, bottom.global_position)
	_check(absf(bottom.half_width - full) < 0.01, "no shrink during the first %d hits" % cfg.rally_shrink_after_hits)
	for i: int in 5:
		ball.paddle_hit.emit(Players.TOP, 0.5, bottom.global_position)
	var expected: float = full * (1.0 - 5 * cfg.rally_shrink_per_hit)
	_check(absf(bottom.half_width - expected) < 0.5, "both paddles shrink per hit (%.1f ~ %.1f)" % [bottom.half_width, expected])
	_check(absf(paddles[Players.TOP].half_width - expected) < 0.5, "top paddle shrinks too")
	for i: int in 60:
		ball.paddle_hit.emit(Players.TOP, 0.5, bottom.global_position)
	_check(absf(bottom.half_width - full * cfg.rally_min_paddle_scale) < 0.5, "shrink stops at minimum (%.0f%%)" % (100.0 * bottom.half_width / full))
	# A point resets the rally: push the ball past the top end.
	ball.reset_to(_p(0.03, 0.2))
	await _frames(2)
	ball.launch(Vector2(0.0, -f.size.x * 1.5))
	await _frames(60)
	await _until_playing()
	_check(absf(bottom.half_width - full) < 0.01 and main.get_rally_hits() == 0, "full paddle length again after the point")


func _timed_tests() -> void:
	print("== Timed match")
	await _to_menu()
	await _tap(8, hud.get_option_center(Players.TOP, "format"))  # 7 -> 11
	await _tap(8, hud.get_option_center(Players.TOP, "format"))  # 11 -> 1 min
	_check(main.get_format() == {"seconds": 60}, "1 minute selected")
	await _tap(8, hud.get_option_center(Players.TOP, "pong"))
	var clock: MatchClock = main.get_node("MatchClock")
	var top_timer: Label = hud.get_node("Root/TopHud/TimerLabel")
	var bottom_timer: Label = hud.get_node("Root/BottomHud/TimerLabel")
	_check(clock.is_running(), "clock runs")
	await _frames(30)
	_check(clock.get_seconds_left() < 60.0 and clock.get_seconds_left() > 55.0, "clock counts down (%.2f)" % clock.get_seconds_left())
	_check(top_timer.visible and bottom_timer.visible and top_timer.text == bottom_timer.text, "timer shown to both players (%s)" % top_timer.text)
	_check(is_equal_approx((hud.get_node("Root/TopHud") as Control).rotation, PI), "top timer rotated 180°")
	await _tap(7, hud.get_option_center(Players.TOP, "pause"))
	var frozen_time: float = clock.get_seconds_left()
	await _frames(30)
	_check(is_equal_approx(clock.get_seconds_left(), frozen_time), "clock stops while paused")
	await _tap(7, hud.get_option_center(Players.TOP, "resume"))
	_check(top_timer.visible, "timer visible again after resume")
	# 20 points do not end a timed match.
	for i: int in 3:
		score.add_point(Players.BOTTOM)
		score.add_point(Players.TOP)
	_check(not score.is_match_over(), "points alone don't end a timed match")
	# Tie at time-up -> sudden death.
	clock.set_seconds_left(0.02)
	await _frames(5)
	_check(score.is_sudden_death() and not score.is_match_over(), "tie at time-up = sudden death")
	_check(top_timer.text == "SUDDEN DEATH" and bottom_timer.text == "SUDDEN DEATH", "both see SUDDEN DEATH")
	await _until_playing()
	ball.reset_to(_p(0.03, 0.8))
	await _frames(2)
	ball.launch(Vector2(0.0, f.size.x * 1.5))
	await _frames(60)
	_check(score.is_match_over() and score.get_score(Players.TOP) == 4, "next point wins in sudden death")
	_check(hud.get_option_center(Players.TOP, "rematch") != Vector2.INF, "win screen after sudden death")
	# Leader at time-up wins at once.
	await _frames(130)
	await _tap(9, hud.get_option_center(Players.TOP, "rematch"))
	_check(clock.is_running() and clock.get_seconds_left() > 59.0, "rematch restarts the clock")
	score.add_point(Players.BOTTOM)
	clock.set_seconds_left(0.02)
	await _frames(5)
	_check(score.is_match_over() and hud.is_menu_visible(), "leader wins when time is up")
	_check(score.get_match_wins(Players.BOTTOM) == 1 and score.get_match_wins(Players.TOP) == 1, "series 1 : 1")


func _power_up_tests() -> void:
	print("== Power-ups")
	var cfg: PhysicsConfig = ball.config
	cfg.powerup_first_spawn_delay = 999.0  # tests place items themselves
	cfg.powerup_spawn_interval = 999.0
	cfg.freeze_seconds = 0.5
	cfg.double_seconds = 1.0
	cfg.shrink_seconds = 0.5
	cfg.grow_seconds = 0.5
	var field_node: PowerUpField = main.get_node("PowerUpField")
	var effects: EffectTracker = main.get_node("EffectTracker")
	await _to_menu()
	for i: int in 4:  # 1 min -> 2 -> 3 -> 5 pts -> 7 pts
		await _tap(8, hud.get_option_center(Players.TOP, "format"))
	await _tap(8, hud.get_option_center(Players.BOTTOM, "power_ups"))
	_check(main.are_power_ups_on(), "POWER-UPS tile toggles on")
	await _tap(8, hud.get_option_center(Players.BOTTOM, "pong"))
	_check(field_node.is_enabled(), "power-ups active in Pong")
	var bottom: Paddle = paddles[Players.BOTTOM]
	var top: Paddle = paddles[Players.TOP]
	var top_extra: Paddle = main.get_node("PaddleTopExtra")

	# Spawn band is fair: every random item lies near the centre line.
	var band: float = cfg.powerup_spawn_band_ratio * f.size.y
	var fair: bool = true
	for i: int in 20:
		field_node.clear()
		field_node._spawn_random()
		for item: Dictionary in field_node._items:
			var pos: Vector2 = item["pos"]
			if absf(pos.y - f.get_center().y) > band + 0.5:
				fair = false
			if pos.x < f.position.x + cfg.powerup_side_margin_ratio * f.size.x - 0.5 or pos.x > f.end.x - cfg.powerup_side_margin_ratio * f.size.x + 0.5:
				fair = false
	_check(fair, "items spawn only in the centre band (±%.0f px), away from the side rails" % band)
	field_node.clear()

	# A served ball nobody has touched collects nothing.
	await _until_playing()
	ball.reset_to(f.get_center())
	await _frames(2)
	field_node.spawn(PowerUpKind.FREEZE, f.get_center())
	await _frames(5)
	_check(field_node.item_count() == 1 and effects.get("_active")[0].is_empty() and effects.get("_active")[1].is_empty(), "untouched ball collects nothing")
	field_node.clear()

	# Real hit: bottom hits the ball, ball rolls over FREEZE -> bottom collects, TOP freezes.
	_touch(0, _p(0.5, 0.9), true)
	_touch(1, _p(0.8, 0.1), true)
	await _frames(40)
	ball.reset_to(Vector2(bottom.global_position.x, f.position.y + f.size.y * 0.72))
	await _frames(2)
	ball.launch(Vector2(0.0, f.size.x * 0.9))
	for i: int in 80:
		await physics_frame
		if ball.last_hitter == Players.BOTTOM:
			break
	_check(ball.last_hitter == Players.BOTTOM, "bottom is last hitter after its hit")
	field_node.spawn(PowerUpKind.FREEZE, ball.global_position + Vector2(0, -f.size.y * 0.1))
	await _frames(40)
	_check(field_node.item_count() == 0, "ball rolled over the item -> collected")
	_check(effects.has_effect(Players.TOP, PowerUpKind.FREEZE) and not effects.has_effect(Players.BOTTOM, PowerUpKind.FREEZE), "FREEZE lands on the opponent (top)")
	var top_x: float = top.global_position.x
	_drag(1, _p(0.2, 0.1))
	await _frames(15)
	_check(top.is_frozen() and absf(top.global_position.x - top_x) < 0.5, "frozen paddle ignores the finger")
	_check(absf(bottom.global_position.x - _p(0.5, 0).x) < 2.0, "bottom paddle unaffected")
	await _frames(70)
	_check(not top.is_frozen() and not effects.has_effect(Players.TOP, PowerUpKind.FREEZE), "FREEZE expires")
	await _frames(40)
	_check(absf(top.global_position.x - _p(0.2, 0).x) < 2.0, "top follows the finger again")

	# DOUBLE for top: second bar in front of the main paddle, same finger.
	await _collect(field_node, PowerUpKind.DOUBLE, Players.TOP)
	_check(effects.has_effect(Players.TOP, PowerUpKind.DOUBLE), "DOUBLE lands on the collector")
	_check(top_extra.active and top_extra.visible, "second top paddle appears")
	_check(top_extra.global_position.y > top.global_position.y and top_extra.global_position.y < f.get_center().y, "second paddle sits between own paddle and centre")
	_drag(1, _p(0.6, 0.1))
	await _frames(40)
	_check(absf(top_extra.global_position.x - top.global_position.x) < 1.0, "one finger moves both top paddles")
	await _until_playing()
	ball.reset_to(Vector2(top_extra.global_position.x, f.get_center().y))
	await _frames(2)
	ball.launch(Vector2(0.0, -f.size.x * 0.9))
	await _frames(40)
	_check(ball.linear_velocity.y > 0.0 and ball.global_position.y > top_extra.global_position.y, "ball bounces off the second paddle")
	await _frames(100)
	_check(not top_extra.active and not effects.has_effect(Players.TOP, PowerUpKind.DOUBLE), "DOUBLE expires, second paddle gone")

	# SHRINK collected by top -> bottom shorter. GROW collected by bottom -> bottom longer.
	await _until_playing()
	var normal: float = bottom.half_width
	await _collect(field_node, PowerUpKind.SHRINK, Players.TOP)
	_check(effects.has_effect(Players.BOTTOM, PowerUpKind.SHRINK), "SHRINK lands on the opponent")
	_check(absf(bottom.half_width - normal * cfg.shrink_scale) < 0.5, "bottom paddle x%.2f (%.0f -> %.0f)" % [cfg.shrink_scale, normal, bottom.half_width])
	await _frames(70)
	_check(absf(bottom.half_width - normal) < 0.5, "SHRINK expires")
	await _collect(field_node, PowerUpKind.GROW, Players.BOTTOM)
	_check(absf(bottom.half_width - normal * cfg.grow_scale) < 0.5, "GROW: own paddle x%.2f" % cfg.grow_scale)
	_check(absf(top.half_width - normal) < 0.5 or top.half_width < normal, "GROW does not help the opponent")
	await _frames(70)
	_check(absf(bottom.half_width - normal) < 0.5, "GROW expires")
	var hud_text: String = (hud.get_node("Root/TopHud/EffectsLabel") as Label).text
	_touch(0, _p(0, 0.9), false)
	_touch(1, _p(0, 0.1), false)

	# Effects are shown to both players while active.
	await _collect(field_node, PowerUpKind.FREEZE, Players.BOTTOM)
	var top_fx: String = (hud.get_node("Root/TopHud/EffectsLabel") as Label).text
	var bottom_fx: String = (hud.get_node("Root/BottomHud/EffectsLabel") as Label).text
	_check(top_fx.begins_with("DU: FREEZE") and bottom_fx.begins_with("GEGNER: FREEZE"), "effect + time shown on both sides (%s | %s)" % [top_fx, bottom_fx])

	await _to_menu()
	_check(effects.get("_active")[0].is_empty() and effects.get("_active")[1].is_empty(), "effects cleared on leaving the match")


func _air_hockey_power_up_tests() -> void:
	print("== Air Hockey power-ups")
	var cfg: PhysicsConfig = ball.config
	var field_node: PowerUpField = main.get_node("PowerUpField")
	var effects: EffectTracker = main.get_node("EffectTracker")
	var bottom: Mallet = mallets[Players.BOTTOM]
	var top: Mallet = mallets[Players.TOP]
	var top_extra: Mallet = main.get_node("MalletTopExtra")
	var bottom_extra: Mallet = main.get_node("MalletBottomExtra")
	_check(hud.is_menu_visible() and main.are_power_ups_on(), "start menu, toggle still on")
	await _tap(8, hud.get_option_center(Players.TOP, "air_hockey"))
	_check(main.get_mode() == GameMode.AIR_HOCKEY and field_node.is_enabled(), "power-ups active in Air Hockey")
	_check(not top_extra.active and not top_extra.visible and not bottom_extra.visible, "no second mallets without DOUBLE")
	f = table.field

	# Spawns: centre band, side margin, never in front of a goal mouth (even with a wide band).
	var band: float = cfg.powerup_spawn_band_ratio * f.size.y
	var fair: bool = true
	var clear_of_goals: bool = true
	for i: int in 30:
		field_node.clear()
		field_node._spawn_random()
		for item: Dictionary in field_node._items:
			var pos: Vector2 = item["pos"]
			fair = fair and absf(pos.y - f.get_center().y) <= band + 0.5
			clear_of_goals = clear_of_goals and not field_node.in_goal_zone(pos)
	_check(fair and clear_of_goals, "air hockey items spawn in the centre band, outside the goal zones")
	var old_band: float = cfg.powerup_spawn_band_ratio
	cfg.powerup_spawn_band_ratio = 0.4
	var spawned: int = 0
	clear_of_goals = true
	for i: int in 60:
		field_node.clear()
		field_node._spawn_random()
		for item: Dictionary in field_node._items:
			spawned += 1
			clear_of_goals = clear_of_goals and not field_node.in_goal_zone(item["pos"])
	cfg.powerup_spawn_band_ratio = old_band
	_check(spawned > 0 and clear_of_goals, "even with a wide band no item lies in front of a goal (%d spawned)" % spawned)
	_check(field_node.in_goal_zone(Vector2(f.get_center().x, f.position.y + 5.0)) and field_node.in_goal_zone(Vector2(f.get_center().x, f.end.y - 5.0)), "goal zones cover both goal mouths")
	_check(not field_node.in_goal_zone(f.get_center()), "centre of the table is not a goal zone")
	field_node.clear()

	# A puck nobody has hit collects nothing.
	await _until_playing()
	ball.reset_to(f.get_center())
	await _frames(3)
	field_node.spawn(PowerUpKind.FREEZE, f.get_center())
	await _frames(5)
	_check(field_node.item_count() == 1 and effects.get("_active")[0].is_empty() and effects.get("_active")[1].is_empty(), "untouched puck collects nothing")
	field_node.clear()

	# Real hit by the bottom mallet, puck rolls over FREEZE -> bottom collects, TOP freezes.
	_touch(0, _p(0.3, 0.9), true)
	_touch(1, _p(0.8, 0.1), true)
	await _frames(40)
	ball.reset_to(_p(0.3, 0.65))
	await _frames(3)
	_drag(0, _p(0.3, 0.52))
	for i: int in 60:
		await physics_frame
		if ball.last_hitter == Players.BOTTOM:
			break
	_check(ball.last_hitter == Players.BOTTOM, "bottom is last hitter after its mallet hit")
	field_node.spawn(PowerUpKind.FREEZE, ball.global_position + Vector2(0.0, -f.size.y * 0.06))
	await _frames(30)
	_check(field_node.item_count() == 0, "puck rolled over the item -> collected")
	_check(effects.has_effect(Players.TOP, PowerUpKind.FREEZE) and not effects.has_effect(Players.BOTTOM, PowerUpKind.FREEZE), "FREEZE lands on the opponent mallet (top)")
	var top_pos: Vector2 = top.global_position
	_drag(1, _p(0.3, 0.15))
	await _frames(15)
	_check(top.is_frozen() and top.global_position.distance_to(top_pos) < 0.5, "frozen mallet ignores the finger")
	_check(not bottom.is_frozen(), "own mallet not frozen")
	await _frames(70)
	_check(not top.is_frozen() and not effects.has_effect(Players.TOP, PowerUpKind.FREEZE), "FREEZE expires")
	await _frames(40)
	_check(top.global_position.distance_to(_p(0.3, 0.15)) < 3.0, "top mallet follows the finger again")

	# DOUBLE for top: second mallet mirrors the finger through the centre of the top half.
	await _until_playing()
	ball.reset_to(_p(0.5, 0.5))
	await _frames(3)
	await _collect(field_node, PowerUpKind.DOUBLE, Players.TOP)
	_check(effects.has_effect(Players.TOP, PowerUpKind.DOUBLE), "DOUBLE lands on the collector")
	_check(top_extra.active and top_extra.visible and not bottom_extra.active, "only the collector gets a second mallet")
	_check(absf(top_extra.radius - top.radius * cfg.double_mallet_scale) < 0.5, "second mallet radius x%.2f" % cfg.double_mallet_scale)
	_drag(1, _p(0.3, 0.15))
	await _frames(40)
	var expected: Vector2 = top_extra.mirror_point(top.global_position)
	_check(top_extra.global_position.distance_to(expected) < 3.0 and top_extra.global_position.distance_to(top.global_position) > top.radius, "second mallet mirrors the finger (%s ~ %s)" % [top_extra.global_position, expected])
	_check(top_extra.global_position.y < f.get_center().y + 1.0, "second mallet stays in the collector's half")
	var bottom_before: Vector2 = bottom.global_position
	_drag(0, _p(0.7, 0.8))
	await _frames(30)
	_check(top_extra.global_position.distance_to(expected) < 3.0, "the other finger does not move the second mallet")
	_check(bottom.global_position.distance_to(bottom_before) > 20.0 and not bottom_extra.active, "bottom keeps one mallet (ownership intact)")
	# Puck bounces off the second mallet and is attributed to its owner.
	ball.reset_to(top_extra.global_position + Vector2(0.0, top_extra.radius * 4.0))
	await _frames(3)
	ball.launch(Vector2(0.0, -f.size.x * 0.9))
	await _frames(45)
	_check(ball.last_hitter == Players.TOP and ball.linear_velocity.y > 0.0 and ball.global_position.y > top_extra.global_position.y, "puck bounces off the second mallet, top is last hitter")
	await _frames(100)
	_check(not top_extra.active and not top_extra.visible and not effects.has_effect(Players.TOP, PowerUpKind.DOUBLE), "DOUBLE expires, second mallet gone")
	var ghost_hits: int = 0
	ball.reset_to(top_extra.global_position + Vector2(0.0, top_extra.radius * 2.0))
	await _frames(3)
	ball.launch(Vector2(0.0, -f.size.x * 0.5))
	await _frames(10)
	ghost_hits = 1 if ball.linear_velocity.y > 0.0 and ball.global_position.distance_to(top_extra.global_position) < top_extra.radius else 0
	_check(ghost_hits == 0, "inactive second mallet does not hit")

	# SHRINK collected by top -> bottom mallet smaller. GROW collected by bottom -> bigger, stays in bounds.
	await _until_playing()
	var normal: float = bottom.radius
	await _collect(field_node, PowerUpKind.SHRINK, Players.TOP)
	_check(effects.has_effect(Players.BOTTOM, PowerUpKind.SHRINK) and not effects.has_effect(Players.TOP, PowerUpKind.SHRINK), "MINI lands on the opponent")
	_check(absf(bottom.radius - normal * cfg.hockey_shrink_scale) < 0.5, "bottom mallet radius x%.2f (%.0f -> %.0f)" % [cfg.hockey_shrink_scale, normal, bottom.radius])
	_check(absf(top.radius - normal) < 0.5, "collector's mallet unchanged by MINI")
	await _frames(70)
	_check(absf(bottom.radius - normal) < 0.5, "MINI expires")
	await _collect(field_node, PowerUpKind.GROW, Players.BOTTOM)
	_check(absf(bottom.radius - normal * cfg.hockey_grow_scale) < 0.5, "XXL: own mallet radius x%.2f" % cfg.hockey_grow_scale)
	_check(absf(top.radius - normal) < 0.5, "XXL does not change the opponent")
	_drag(0, _p(1.0, 1.0))
	await _frames(30)
	_check(bottom.global_position.x <= f.end.x - bottom.radius + 0.5 and bottom.global_position.y <= f.end.y - bottom.radius + 0.5, "grown mallet stays inside the rails")
	await _frames(70)
	_check(absf(bottom.radius - normal) < 0.5, "XXL expires")
	_drag(0, _p(0.3, 0.9))

	# Effects are shown to both players, as in Pong.
	await _collect(field_node, PowerUpKind.FREEZE, Players.BOTTOM)
	var top_fx: String = (hud.get_node("Root/TopHud/EffectsLabel") as Label).text
	var bottom_fx: String = (hud.get_node("Root/BottomHud/EffectsLabel") as Label).text
	_check(top_fx.begins_with("DU: FREEZE") and bottom_fx.begins_with("GEGNER: FREEZE"), "effect + time shown on both sides (%s | %s)" % [top_fx, bottom_fx])
	_touch(0, _p(0.3, 0.9), false)
	_touch(1, _p(0.8, 0.1), false)

	# Leaving the match clears everything; toggle off = no items in Air Hockey.
	await _to_menu()
	_check(effects.get("_active")[0].is_empty() and effects.get("_active")[1].is_empty() and not top.is_frozen(), "effects cleared on leaving the match")
	await _tap(8, hud.get_option_center(Players.BOTTOM, "power_ups"))
	_check(not main.are_power_ups_on(), "POWER-UPS tile toggles off")
	await _tap(8, hud.get_option_center(Players.TOP, "air_hockey"))
	_check(main.get_mode() == GameMode.AIR_HOCKEY and not field_node.is_enabled(), "no items in Air Hockey with the toggle off")
	await _to_menu()


## Gives `collector` the item by making them the last hitter and dropping it on the ball.
func _collect(field_node: PowerUpField, kind: int, collector: int) -> void:
	await _until_playing()
	ball.last_hitter = collector
	field_node.spawn(kind, ball.global_position)
	await _frames(3)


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
