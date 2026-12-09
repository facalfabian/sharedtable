class_name PlayerHud
extends Control
## Score + message panel for ONE player, laid out from that player's point of
## view. The top player's panel is rotated 180° so it reads correctly from the
## opposite side of the iPad.

@export var player_id: int = Players.BOTTOM

@onready var _score_label: Label = $Layout/ScoreLabel
@onready var _message_label: Label = $Layout/MessageLabel


## Positions the panel centred at `center` with the given size (all derived from the field).
func layout(center: Vector2, panel_size: Vector2, font_px: int) -> void:
	size = panel_size
	position = center - panel_size * 0.5
	pivot_offset = panel_size * 0.5
	rotation = PI if player_id == Players.TOP else 0.0
	_score_label.add_theme_font_size_override("font_size", font_px)
	_message_label.add_theme_font_size_override("font_size", int(font_px * 0.55))


## Score shown as "own : opponent".
func show_score(own: int, opponent: int) -> void:
	_score_label.text = "%d : %d" % [own, opponent]


func show_message(text: String) -> void:
	_message_label.text = text
