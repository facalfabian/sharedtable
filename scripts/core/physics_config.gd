class_name PhysicsConfig
extends Resource
## Central tuning resource for everything that affects game feel.
## All lengths are ratios of the playing-field width so the game scales to
## every iPad size without hard-coded pixel values.
## Edit values in res://config/physics_config.tres (Inspector or text editor).

@export_group("Ball")
## Ball radius as a fraction of the field width.
@export_range(0.01, 0.1, 0.001) var ball_radius_ratio: float = 0.035
## Ball mass (only relevant for future body-to-body interactions).
@export_range(0.1, 10.0, 0.05) var ball_mass: float = 1.0
## Bounciness against the side and end rails (1.0 = no energy loss).
@export_range(0.0, 1.0, 0.01) var wall_bounce: float = 0.92
## Linear damping ("air cushion friction"). 0 = never slows down.
@export_range(0.0, 5.0, 0.01) var ball_linear_damp: float = 0.25
## Maximum ball speed in field widths per second.
@export_range(0.5, 10.0, 0.05) var ball_max_speed_ratio: float = 3.2

@export_group("Mallet")
## Mallet radius as a fraction of the field width.
@export_range(0.02, 0.15, 0.001) var mallet_radius_ratio: float = 0.075
## Maximum mallet speed in field widths per second (caps finger flicks).
@export_range(1.0, 20.0, 0.1) var mallet_max_speed_ratio: float = 8.0
## How tightly the mallet follows the finger (higher = less lag).
@export_range(1.0, 120.0, 0.5) var mallet_follow_sharpness: float = 40.0
## Bounciness of ball vs. mallet (relative to the mallet's motion).
@export_range(0.0, 1.0, 0.01) var mallet_restitution: float = 0.85
## How much of the mallet's own velocity is added to the ball on a hit (1.0 = physical).
@export_range(0.0, 2.0, 0.01) var mallet_power: float = 1.0

@export_group("Table")
## Width of the visible rail around the field, as a fraction of the screen width.
@export_range(0.0, 0.1, 0.001) var border_ratio: float = 0.03
## Goal mouth width as a fraction of the field width.
@export_range(0.1, 0.9, 0.01) var goal_width_ratio: float = 0.38
## Thickness of the invisible collision walls outside the field (fraction of field width).
@export_range(0.05, 1.0, 0.01) var wall_thickness_ratio: float = 0.25
## Distance of the serve spot from the centre line, as a fraction of the field height.
@export_range(0.0, 0.45, 0.01) var serve_offset_ratio: float = 0.18
