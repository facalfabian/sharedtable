class_name ScoreManager
extends Node
## Holds the match score and decides when a match is won. Nothing else.

signal score_changed(bottom_score: int, top_score: int)
signal match_won(winner: int)

@export_range(1, 99) var points_to_win: int = 7

var _scores: Array[int] = [0, 0]
var _match_over: bool = false


func reset() -> void:
	_scores = [0, 0]
	_match_over = false
	score_changed.emit(_scores[Players.BOTTOM], _scores[Players.TOP])


func add_point(player_id: int) -> void:
	if _match_over:
		return
	_scores[player_id] += 1
	score_changed.emit(_scores[Players.BOTTOM], _scores[Players.TOP])
	if _scores[player_id] >= points_to_win:
		_match_over = true
		match_won.emit(player_id)


func get_score(player_id: int) -> int:
	return _scores[player_id]


func is_match_over() -> bool:
	return _match_over
