class_name Hud
extends CanvasLayer
## Owns both player panels and translates game events into text for each side.

@onready var _panels: Array[PlayerHud] = [$Root/BottomHud, $Root/TopHud]


func layout(field: Rect2) -> void:
	var panel_size := Vector2(field.size.x * 0.8, field.size.y * 0.16)
	var font_px: int = int(field.size.x * 0.11)
	# Each panel sits in its owner's half, just beside the centre line, so both
	# players can glance at it without it covering the area in front of their goal.
	var offset: float = field.size.y * 0.12
	var center: Vector2 = field.get_center()
	_panels[Players.BOTTOM].layout(center + Vector2(0.0, offset), panel_size, font_px)
	_panels[Players.TOP].layout(center - Vector2(0.0, offset), panel_size, font_px)


func show_scores(bottom_score: int, top_score: int) -> void:
	_panels[Players.BOTTOM].show_score(bottom_score, top_score)
	_panels[Players.TOP].show_score(top_score, bottom_score)


func show_goal(scorer: int) -> void:
	_panels[scorer].show_message("TOR!")
	_panels[Players.opponent(scorer)].show_message("Gegentor")


func show_winner(winner: int) -> void:
	_panels[winner].show_message("Gewonnen! Tippen für neues Spiel")
	_panels[Players.opponent(winner)].show_message("Verloren. Tippen für neues Spiel")


func show_ready() -> void:
	for panel: PlayerHud in _panels:
		panel.show_message("")
