class_name GameMode
extends RefCounted
## Identifiers for the selectable game modes. Pong is the default.

const PONG: int = 0
const AIR_HOCKEY: int = 1
const DEFAULT: int = PONG


static func display_name(mode: int) -> String:
	return "AIR HOCKEY" if mode == AIR_HOCKEY else "PONG"
