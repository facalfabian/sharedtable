class_name PlayerHud
extends Control
## Everything ONE player reads, laid out from that player's point of view:
## score, match timer, point/goal messages, active power-up effects, a pause
## button and simple tap menus.
## The panel covers the player's half; the top player's panel is rotated 180°
## so it reads correctly from the opposite side of the iPad.
## Local frame: y = 0 is the centre line, y = size.y is this player's end.

@export var player_id: int = Players.BOTTOM
@export var accent: Color = Color(0.2, 0.75, 1.0)

var _font_px: int = 64
var _tiles: Array[Control] = []  # option tiles, each has meta "option_id"
var _message_token: int = 0

@onready var _score_label: Label = $ScoreLabel
@onready var _message_label: Label = $MessageLabel
@onready var _timer_label: Label = $TimerLabel
@onready var _effects_label: Label = $EffectsLabel
@onready var _pause_button: PanelContainer = $PauseButton
@onready var _menu: VBoxContainer = $Menu
@onready var _title: Label = $Menu/Title
@onready var _subtitle: Label = $Menu/Subtitle
@onready var _options: VBoxContainer = $Menu/Options


func _ready() -> void:
	_pause_button.add_theme_stylebox_override("panel", _tile_style(false))


## `half` = this player's half of the field (screen space). Everything else is
## derived from its size – no hard-coded pixels.
func layout(half: Rect2) -> void:
	size = half.size
	position = half.position
	pivot_offset = half.size * 0.5
	rotation = PI if player_id == Players.TOP else 0.0
	var w: float = half.size.x
	var h: float = half.size.y
	_font_px = int(w * 0.16)
	_score_label.add_theme_font_size_override("font_size", _font_px)
	_timer_label.add_theme_font_size_override("font_size", int(_font_px * 0.38))
	_timer_label.position = Vector2(w * 0.2, h * 0.015)
	_timer_label.size = Vector2(w * 0.6, h * 0.1)
	_score_label.position = Vector2(0.0, h * 0.11)
	_score_label.size = Vector2(w, h * 0.2)
	_message_label.add_theme_font_size_override("font_size", int(_font_px * 0.5))
	_message_label.position = Vector2(w * 0.05, h * 0.31)
	_message_label.size = Vector2(w * 0.9, h * 0.19)
	# Effects sit between the DOUBLE paddle (~0.52 h) and the main paddle (~0.86 h).
	_effects_label.add_theme_font_size_override("font_size", int(_font_px * 0.24))
	_effects_label.position = Vector2(w * 0.05, h * 0.62)
	_effects_label.size = Vector2(w * 0.9, h * 0.16)
	var pause_side: float = w * 0.12
	_pause_button.position = Vector2(w - pause_side * 1.25, h * 0.04)
	_pause_button.size = Vector2(pause_side, pause_side)
	_pause_button.custom_minimum_size = Vector2(pause_side, pause_side)
	($PauseButton/Label as Label).add_theme_font_size_override("font_size", int(pause_side * 0.45))
	_menu.position = Vector2(w * 0.1, h * 0.04)
	_menu.size = Vector2(w * 0.8, h * 0.92)
	_menu.add_theme_constant_override("separation", int(h * 0.02))
	_options.add_theme_constant_override("separation", int(h * 0.025))
	_title.add_theme_font_size_override("font_size", int(_font_px * 0.55))
	_subtitle.add_theme_font_size_override("font_size", int(_font_px * 0.3))
	for tile: Control in _tiles:
		_size_tile(tile)


## Score shown as "own : opponent".
func show_score(own: int, opponent: int) -> void:
	_score_label.text = "%d : %d" % [own, opponent]


func set_score_visible(value: bool) -> void:
	_score_label.visible = value
	_effects_label.visible = value
	_timer_label.visible = value and _timer_label.text != ""


## `seconds` > 0: the message clears itself after that time.
func show_message(text: String, seconds: float = 0.0) -> void:
	_message_token += 1
	_message_label.text = text
	if seconds <= 0.0:
		return
	var token: int = _message_token
	await get_tree().create_timer(seconds, false).timeout
	if token == _message_token:
		_message_label.text = ""


## "" hides the timer.
func show_timer(text: String) -> void:
	_timer_label.text = text
	_timer_label.visible = text != ""


func show_effects(text: String) -> void:
	_effects_label.text = text


func set_pause_visible(value: bool) -> void:
	_pause_button.visible = value


## Shows a simple tap menu. `options` = [{id, text, highlight}].
func show_menu(title: String, subtitle: String, options: Array) -> void:
	_title.text = title
	_subtitle.text = subtitle
	_subtitle.visible = subtitle != ""
	for tile: Control in _tiles:
		tile.queue_free()
	_tiles.clear()
	for option: Dictionary in options:
		var tile := _make_tile(option.get("text", ""), option.get("highlight", false))
		tile.set_meta("option_id", option.get("id", ""))
		_options.add_child(tile)
		_tiles.append(tile)
	_menu.visible = true


func hide_menu() -> void:
	_menu.visible = false


func is_menu_visible() -> bool:
	return _menu.visible


## Returns the id of the tile/button under `point` (screen space), or "".
func hit_test(point: Vector2) -> String:
	if _menu.visible:
		for tile: Control in _tiles:
			if _contains(tile, point):
				return tile.get_meta("option_id")
	elif _pause_button.visible and _contains(_pause_button, point):
		return "pause"
	return ""


## Screen-space centre of a tile ("pause" = pause button); Vector2.INF if not shown.
func get_option_center(option_id: String) -> Vector2:
	var target: Control = null
	if option_id == "pause":
		target = _pause_button if _pause_button.visible else null
	elif _menu.visible:
		for tile: Control in _tiles:
			if tile.get_meta("option_id") == option_id:
				target = tile
	if target == null:
		return Vector2.INF
	return target.get_global_transform() * (target.size * 0.5)


func _contains(control: Control, point: Vector2) -> bool:
	var local: Vector2 = control.get_global_transform().affine_inverse() * point
	return Rect2(Vector2.ZERO, control.size).has_point(local)


func _make_tile(text: String, highlight: bool) -> PanelContainer:
	var tile := PanelContainer.new()
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_theme_stylebox_override("panel", _tile_style(highlight))
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tile.add_child(label)
	_size_tile(tile)
	return tile


func _size_tile(tile: Control) -> void:
	tile.custom_minimum_size = Vector2(0.0, size.y * 0.125)
	var label: Label = tile.get_child(0)
	label.add_theme_font_size_override("font_size", int(_font_px * 0.36))


func _tile_style(highlight: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(accent.darkened(0.45), 0.95) if highlight else Color(0.13, 0.16, 0.23, 0.95)
	style.border_color = Color(accent, 1.0) if highlight else Color(1, 1, 1, 0.35)
	var border: int = maxi(int(size.x * 0.008), 2)
	style.set_border_width_all(border)
	style.set_corner_radius_all(maxi(int(size.x * 0.03), 6))
	return style
