class_name Players
extends RefCounted
## Shared player identifiers. Bottom player reads the screen normally,
## top player sits opposite and reads everything rotated by 180°.

const BOTTOM: int = 0
const TOP: int = 1
const COUNT: int = 2


static func opponent(player_id: int) -> int:
	return TOP if player_id == BOTTOM else BOTTOM
