class_name PowerUpKind
extends RefCounted
## Power-up identifiers. "target" = who the effect lands on.

const FREEZE: int = 0  # power-down for the opponent
const DOUBLE: int = 1  # power-up for the collector
const SHRINK: int = 2  # power-down for the opponent
const GROW: int = 3    # power-up for the collector
const ALL: Array[int] = [FREEZE, DOUBLE, SHRINK, GROW]


static func hits_opponent(kind: int) -> bool:
	return kind == FREEZE or kind == SHRINK


static func display_name(kind: int) -> String:
	match kind:
		FREEZE:
			return "FREEZE"
		DOUBLE:
			return "DOPPEL"
		SHRINK:
			return "MINI"
		GROW:
			return "XXL"
	return "?"


static func color(kind: int) -> Color:
	match kind:
		FREEZE:
			return Color(0.55, 0.9, 1.0)
		DOUBLE:
			return Color(1.0, 0.82, 0.25)
		SHRINK:
			return Color(0.85, 0.45, 1.0)
		GROW:
			return Color(0.45, 1.0, 0.5)
	return Color.WHITE
