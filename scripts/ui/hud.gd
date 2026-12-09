class_name Hud
extends CanvasLayer
## Owns both player panels and translates game events into text for each side.
## Every message, menu and button exists once per player (top one rotated 180°).

## A menu tile or the pause button was tapped. Ids: see Main.
signal option_chosen(option_id: String)

@export_range(0.0, 1.0, 0.01) var flash_alpha: float = 0.28
@export_range(0.05, 2.0, 0.01) var flash_seconds: float = 0.35
@export var player_colors: Array[Color] = [Color(0.2, 0.75, 1.0), Color(1.0, 0.4, 0.35)]

var _flash_tween: Tween

@onready var _panels: Array[PlayerHud] = [$Root/BottomHud, $Root/TopHud]
@onready var _flash: ColorRect = $Root/Flash


func layout(field: Rect2) -> void:
	var cy: float = field.get_center().y
	_panels[Players.BOTTOM].layout(Rect2(field.position.x, cy, field.size.x, field.end.y - cy))
	_panels[Players.TOP].layout(Rect2(field.position.x, field.position.y, field.size.x, cy - field.position.y))


func show_scores(bottom_score: int, top_score: int) -> void:
	_panels[Players.BOTTOM].show_score(bottom_score, top_score)
	_panels[Players.TOP].show_score(top_score, bottom_score)


func show_point(scorer: int, mode: int) -> void:
	var word: String = "PUNKT!" if mode == GameMode.PONG else "TOR!"
	_panels[scorer].show_message(word)
	_panels[Players.opponent(scorer)].show_message("Punkt für Gegner" if mode == GameMode.PONG else "Gegentor")
	flash(player_colors[scorer])


func show_time(seconds_left: float) -> void:
	var total: int = int(ceil(seconds_left))
	var text: String = "%d:%02d" % [floori(total / 60.0), total % 60]
	for panel: PlayerHud in _panels:
		panel.show_timer(text)


func show_sudden_death() -> void:
	for panel: PlayerHud in _panels:
		panel.show_timer("SUDDEN DEATH")
		panel.show_message("Nächster Punkt gewinnt!", 1.5)
	flash(Color(1, 1, 1))


func hide_time() -> void:
	for panel: PlayerHud in _panels:
		panel.show_timer("")


## Pickup feedback for both players.
func show_pickup(kind: int, collector: int, target: int) -> void:
	var label_text: String = PowerUpKind.display_name(kind)
	var other: int = Players.opponent(collector)
	if target == collector:
		_panels[collector].show_message(label_text + "!", 1.2)
		_panels[other].show_message("Gegner: " + label_text, 1.2)
	else:
		_panels[collector].show_message(label_text + " für Gegner!", 1.2)
		_panels[other].show_message(label_text + "!", 1.2)
	flash(PowerUpKind.color(kind))


## `effects_by_player[p]` = Array of {kind, remaining}. Each player sees their
## own effects first, then the opponent's.
func show_effects(effects_by_player: Array) -> void:
	for panel: PlayerHud in _panels:
		var own: String = _effect_text(effects_by_player[panel.player_id])
		var theirs: String = _effect_text(effects_by_player[Players.opponent(panel.player_id)])
		var lines: PackedStringArray = []
		if own != "":
			lines.append("DU: " + own)
		if theirs != "":
			lines.append("GEGNER: " + theirs)
		panel.show_effects("\n".join(lines))


func _effect_text(effects: Array) -> String:
	var parts: PackedStringArray = []
	for effect: Dictionary in effects:
		parts.append("%s %.1fs" % [PowerUpKind.display_name(effect["kind"]), maxf(effect["remaining"], 0.0)])
	return "  ·  ".join(parts)


func show_serve(receiving_player: int) -> void:
	_panels[receiving_player].show_message("Ball kommt zu dir")
	_panels[Players.opponent(receiving_player)].show_message("")


func clear_messages() -> void:
	for panel: PlayerHud in _panels:
		panel.show_message("")


func set_in_game(value: bool) -> void:
	for panel: PlayerHud in _panels:
		panel.set_score_visible(value)
		panel.set_pause_visible(value)


## Same options for both players; `titles`/`subtitles` may differ per player.
func show_menu(titles: Array[String], subtitles: Array[String], options: Array) -> void:
	clear_messages()
	for panel: PlayerHud in _panels:
		panel.set_pause_visible(false)
		panel.set_score_visible(false)
		panel.show_menu(titles[panel.player_id], subtitles[panel.player_id], options)


func hide_menu() -> void:
	for panel: PlayerHud in _panels:
		panel.hide_menu()


func is_menu_visible() -> bool:
	return _panels[Players.BOTTOM].is_menu_visible()


## Called with every new finger press. Returns true if it hit a tile/button.
func press_at(world_position: Vector2) -> bool:
	for panel: PlayerHud in _panels:
		var option_id: String = panel.hit_test(world_position)
		if option_id != "":
			option_chosen.emit(option_id)
			return true
	return false


func get_option_center(player_id: int, option_id: String) -> Vector2:
	return _panels[player_id].get_option_center(option_id)


func flash(color: Color) -> void:
	if _flash_tween:
		_flash_tween.kill()
	_flash.color = Color(color, flash_alpha)
	_flash_tween = create_tween()
	_flash_tween.tween_property(_flash, "color:a", 0.0, flash_seconds)
