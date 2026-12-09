class_name Haptics
extends Node
## Haptic feedback on hits and points via Input.vibrate_handheld().
## Works on Android (native + Chrome web) and in a native iPhone build.
## Does NOT work in Safari on iPhone/iPad (no Vibration API on iOS), and iPads
## have no vibration motor at all – there it is silently a no-op.

@export var enabled: bool = true
@export_range(1, 200, 1) var hit_ms: int = 12
@export_range(1, 400, 1) var score_ms: int = 60
@export_range(1, 800, 1) var win_ms: int = 180
## Amplitude for platforms that support it (0..1, -1 = platform default).
@export_range(-1.0, 1.0, 0.05) var amplitude: float = -1.0


func hit(_strength: float) -> void:
	_buzz(hit_ms)


func score() -> void:
	_buzz(score_ms)


func win() -> void:
	_buzz(win_ms)


func _buzz(ms: int) -> void:
	# Skipped on iOS Safari, where it can never work and would only log warnings.
	if enabled and (OS.has_feature("mobile") or OS.has_feature("web_android")):
		Input.vibrate_handheld(ms, amplitude)
