class_name HitFx
extends Node2D
## Cheap "juice": expanding rings where the ball hits something.
## Pure drawing, no physics, nothing that could slow input.

@export_range(0.05, 1.0, 0.01) var ring_seconds: float = 0.28
@export_range(0.01, 0.3, 0.005) var ring_radius_ratio: float = 0.09
@export_range(1, 32, 1) var max_rings: int = 12

var _field_width: float = 768.0
var _rings: Array = []  # each: [position: Vector2, age: float, color: Color, scale: float]


func configure(field: Rect2) -> void:
	_field_width = field.size.x


func burst(at: Vector2, color: Color, strength: float) -> void:
	_rings.append([at, 0.0, color, 0.6 + strength])
	if _rings.size() > max_rings:
		_rings.pop_front()


func _process(delta: float) -> void:
	if _rings.is_empty():
		return
	for ring: Array in _rings:
		ring[1] += delta
	_rings = _rings.filter(func(ring: Array) -> bool: return ring[1] < ring_seconds)
	queue_redraw()


func _draw() -> void:
	for ring: Array in _rings:
		var k: float = float(ring[1]) / ring_seconds
		var r: float = ring_radius_ratio * _field_width * float(ring[3]) * (0.3 + k)
		var c: Color = ring[2]
		draw_arc(ring[0], r, 0.0, TAU, 32, Color(c, 1.0 - k), _field_width * 0.008 * (1.0 - k) + 1.0)
