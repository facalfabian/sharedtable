extends SceneTree
## Headless smoke test: injects two simultaneous touches and checks ownership,
## clamping, ball hits and scoring. Run with:
##   godot --headless --path . --script res://tests/dual_touch_sim.gd

var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(10)
	var table: Table = main.get_node("Table")
	var touch: TouchController = main.get_node("TouchController")
	var ball: Ball = main.get_node("Ball")
	var bottom: Mallet = main.get_node("MalletBottom")
	var top: Mallet = main.get_node("MalletTop")
	var score: ScoreManager = main.get_node("ScoreManager")
	var f: Rect2 = table.field
	print("field=", f, " ball_r=", ball.radius, " mallet_r=", bottom.radius)

	# 1) Two simultaneous presses, one per half.
	_touch(0, _p(f, 0.5, 0.85), true)
	_touch(1, _p(f, 0.5, 0.15), true)
	await _frames(2)
	_check(touch.is_player_touching(Players.BOTTOM), "bottom owns finger 0")
	_check(touch.is_player_touching(Players.TOP), "top owns finger 1")

	# 2) Both fingers move at the same time, independently.
	_drag(0, _p(f, 0.2, 0.8))
	_drag(1, _p(f, 0.8, 0.2))
	await _frames(40)
	_check(bottom.global_position.distance_to(_p(f, 0.2, 0.8)) < 3.0, "bottom mallet follows finger 0 (%s)" % bottom.global_position)
	_check(top.global_position.distance_to(_p(f, 0.8, 0.2)) < 3.0, "top mallet follows finger 1 (%s)" % top.global_position)

	# 3) Finger 0 slides into the TOP half: ownership must not change, mallet clamps at centre line.
	_drag(0, _p(f, 0.5, 0.1))
	await _frames(40)
	_check(bottom.global_position.y >= f.get_center().y - 0.5, "bottom mallet stays in own half (y=%.1f, centre=%.1f)" % [bottom.global_position.y, f.get_center().y])
	_check(top.global_position.distance_to(_p(f, 0.8, 0.2)) < 3.0, "top mallet unaffected by finger 0")

	# 4) A third finger in the bottom half is ignored while finger 0 is held.
	_touch(2, _p(f, 0.9, 0.9), true)
	_drag(2, _p(f, 0.9, 0.95))
	await _frames(20)
	_check(absf(bottom.global_position.x - f.get_center().x) < 3.0, "extra finger 2 ignored")
	_touch(2, _p(f, 0.9, 0.95), false)

	# 5) Release finger 0 – it frees the bottom side; a new press there is accepted.
	_touch(0, _p(f, 0.5, 0.1), false)
	await _frames(2)
	_check(not touch.is_player_touching(Players.BOTTOM), "bottom released")
	_check(touch.is_player_touching(Players.TOP), "top still held after bottom release")
	_touch(1, _p(f, 0.8, 0.2), false)

	# 6) Mallet hit: ball at rest in bottom half, bottom mallet sweeps up through it.
	_touch(3, _p(f, 0.5, 0.92), true)
	await _frames(40)
	ball.reset_to(_p(f, 0.5, 0.65))
	await _frames(3)
	_drag(3, _p(f, 0.5, 0.52))
	await _frames(12)
	print("ball velocity after hit: ", ball.linear_velocity)
	_check(ball.linear_velocity.y < -100.0, "ball shot upward by mallet hit")
	_touch(3, _p(f, 0.5, 0.52), false)

	# 7) Scoring: push the ball into the top goal (after any goal pause has ended).
	await _frames(150)
	var before: int = score.get_score(Players.BOTTOM)
	ball.reset_to(_p(f, 0.5, 0.3))
	await _frames(3)
	ball.linear_velocity = Vector2(0.0, -1500.0)
	await _frames(90)
	_check(score.get_score(Players.BOTTOM) == before + 1, "bottom scores into top goal (%d -> %d)" % [before, score.get_score(Players.BOTTOM)])

	# 8) Fast ball never tunnels through a side rail (CCD).
	ball.reset_to(_p(f, 0.5, 0.4))
	await _frames(3)
	ball.linear_velocity = Vector2(6000.0, 300.0)
	var escaped: bool = false
	for i: int in 120:
		await physics_frame
		if ball.global_position.x > f.end.x + 1.0 or ball.global_position.x < f.position.x - 1.0:
			escaped = true
	_check(not escaped, "ball stays inside side rails at max speed")

	print("RESULT: ", "PASS" if _failures == 0 else "FAIL (%d)" % _failures)
	quit(1 if _failures > 0 else 0)


func _p(f: Rect2, x: float, y: float) -> Vector2:
	return f.position + f.size * Vector2(x, y)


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
