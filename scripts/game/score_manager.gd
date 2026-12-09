class_name ScoreManager
extends Node
## Holds the match score, the series (matches won) and decides when a match is won.

signal score_changed(bottom_score: int, top_score: int)
signal match_won(winner: int)

@export_range(1, 99) var points_to_win: int = 7

var _scores: Array[int] = [0, 0]
var _match_wins: Array[int] = [0, 0]
var _match_over: bool = false


func reset() -> void:
	_scores = [0, 0]
	_match_over = false
	score_changed.emit(_scores[Players.BOTTOM], _scores[Players.TOP])


## Clears the series (e.g. when the mode or target changes).
func reset_series() -> void:
	_match_wins = [0, 0]


func add_point(player_id: int) -> void:
	if _match_over:
		return
	_scores[player_id] += 1
	score_changed.emit(_scores[Players.BOTTOM], _scores[Players.TOP])
	if _scores[player_id] >= points_to_win:
		_match_over = true
		_match_wins[player_id] += 1
		match_won.emit(player_id)


func get_score(player_id: int) -> int:
	return _scores[player_id]


func get_match_wins(player_id: int) -> int:
	return _match_wins[player_id]


func is_match_over() -> bool:
	return _match_over
