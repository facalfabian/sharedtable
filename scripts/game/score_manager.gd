class_name ScoreManager
extends Node
## Holds the match score, the series (matches won) and decides when a match is won.
## Two formats: first to `points_to_win`, or timed (`timed = true`): when the
## clock runs out the leader wins; on a tie the next point wins (sudden death).

signal score_changed(bottom_score: int, top_score: int)
signal match_won(winner: int)
signal sudden_death_started

@export_range(1, 99) var points_to_win: int = 7
## Timed format: points never end the match, the clock does (see time_expired()).
@export var timed: bool = false

var _scores: Array[int] = [0, 0]
var _match_wins: Array[int] = [0, 0]
var _match_over: bool = false
var _sudden_death: bool = false


func reset() -> void:
	_scores = [0, 0]
	_match_over = false
	_sudden_death = false
	score_changed.emit(_scores[Players.BOTTOM], _scores[Players.TOP])


## Clears the series (e.g. when the mode or format changes).
func reset_series() -> void:
	_match_wins = [0, 0]


func add_point(player_id: int) -> void:
	if _match_over:
		return
	_scores[player_id] += 1
	score_changed.emit(_scores[Players.BOTTOM], _scores[Players.TOP])
	if _sudden_death or (not timed and _scores[player_id] >= points_to_win):
		_win(player_id)


## Called when the match clock reaches zero.
func time_expired() -> void:
	if _match_over or _sudden_death:
		return
	var bottom: int = _scores[Players.BOTTOM]
	var top: int = _scores[Players.TOP]
	if bottom == top:
		_sudden_death = true
		sudden_death_started.emit()
	else:
		_win(Players.BOTTOM if bottom > top else Players.TOP)


func get_score(player_id: int) -> int:
	return _scores[player_id]


func get_match_wins(player_id: int) -> int:
	return _match_wins[player_id]


func is_match_over() -> bool:
	return _match_over


func is_sudden_death() -> bool:
	return _sudden_death


func _win(player_id: int) -> void:
	_match_over = true
	_match_wins[player_id] += 1
	match_won.emit(player_id)
