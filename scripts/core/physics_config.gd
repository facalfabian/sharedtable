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

@export_group("Walls")
## Random angle (degrees, ±) added on every side-rail bounce so rallies never
## lock into a perfectly repeating loop.
@export_range(0.0, 15.0, 0.1) var wall_angle_variance_deg: float = 3.0

@export_group("Pong")
## Pong ball radius as a fraction of the field width.
@export_range(0.01, 0.1, 0.001) var pong_ball_radius_ratio: float = 0.028
## Bounce against the side rails in Pong (1.0 = classic, no energy loss).
@export_range(0.0, 1.0, 0.01) var pong_wall_bounce: float = 1.0
## Paddle length as a fraction of the field width.
@export_range(0.05, 0.6, 0.005) var pong_paddle_width_ratio: float = 0.24
## Paddle thickness as a fraction of the field width.
@export_range(0.005, 0.1, 0.001) var pong_paddle_thickness_ratio: float = 0.03
## Distance of the paddle centre from its own end line, as a fraction of the field height.
@export_range(0.02, 0.3, 0.005) var pong_paddle_offset_ratio: float = 0.07
## How tightly the paddle follows the finger (higher = less lag).
@export_range(1.0, 200.0, 0.5) var pong_paddle_follow_sharpness: float = 60.0
## Maximum paddle speed in field widths per second.
@export_range(1.0, 30.0, 0.1) var pong_paddle_max_speed_ratio: float = 10.0
## Ball speed on serve, in field widths per second.
@export_range(0.1, 5.0, 0.05) var pong_serve_speed_ratio: float = 0.9
## Max. random serve angle away from straight (degrees, ±).
@export_range(0.0, 60.0, 0.5) var pong_serve_angle_deg: float = 25.0
## Outgoing angle when the ball hits the very end of the paddle (degrees from straight).
@export_range(10.0, 75.0, 0.5) var pong_max_bounce_angle_deg: float = 60.0
## Speed multiplier on every paddle hit (rally speed-up).
@export_range(1.0, 1.3, 0.005) var pong_rally_speedup: float = 1.05
## Fraction of the paddle's sideways speed added to the ball's speed ("harder swing = harder shot").
@export_range(0.0, 1.0, 0.01) var pong_paddle_speed_boost: float = 0.15
## Fraction of the paddle's sideways velocity added to the ball's sideways velocity ("english").
@export_range(0.0, 1.0, 0.01) var pong_paddle_velocity_transfer: float = 0.3
## Maximum Pong ball speed in field widths per second.
@export_range(0.5, 10.0, 0.05) var pong_ball_max_speed_ratio: float = 2.6
## Minimum share of the ball speed that must point toward an end (stops endless side-to-side bouncing).
@export_range(0.0, 0.9, 0.01) var pong_min_vertical_ratio: float = 0.35

@export_group("Progression")
## Pong: paddle length lost per paddle hit in the current rally (fraction of full length).
@export_range(0.0, 0.2, 0.005) var rally_shrink_per_hit: float = 0.02
## Pong: shortest the rally shrink can make a paddle (fraction of full length).
@export_range(0.3, 1.0, 0.01) var rally_min_paddle_scale: float = 0.7
## Paddle hits before the rally shrink starts.
@export_range(0, 50, 1) var rally_shrink_after_hits: int = 4

@export_group("Power-ups")
## Seconds between spawns while a rally is running.
@export_range(0.5, 60.0, 0.5) var powerup_spawn_interval: float = 5.0
## Seconds before the first item appears after the match starts.
@export_range(0.0, 30.0, 0.5) var powerup_first_spawn_delay: float = 3.0
## Max items lying on the field at once.
@export_range(1, 8, 1) var powerup_max_items: int = 2
## An uncollected item disappears after this many seconds.
@export_range(1.0, 60.0, 0.5) var powerup_item_lifetime: float = 12.0
## Item radius as a fraction of the field width.
@export_range(0.02, 0.15, 0.005) var powerup_item_radius_ratio: float = 0.055
## Items spawn only inside this vertical band around the centre line
## (fraction of the field height on each side): equally far from both players.
@export_range(0.05, 0.4, 0.01) var powerup_spawn_band_ratio: float = 0.2
## Items keep this distance from the side rails (fraction of field width),
## so they never hide under the pause buttons.
@export_range(0.0, 0.4, 0.01) var powerup_side_margin_ratio: float = 0.18
## FREEZE: opponent's paddle cannot move (seconds).
@export_range(0.1, 10.0, 0.1) var freeze_seconds: float = 1.0
## DOUBLE: collector gets a second paddle (seconds).
@export_range(0.5, 30.0, 0.5) var double_seconds: float = 8.0
## DOUBLE: distance of the second paddle from its own end line (fraction of field height).
@export_range(0.05, 0.45, 0.005) var double_paddle_offset_ratio: float = 0.24
## DOUBLE: length of the second paddle relative to the main one.
@export_range(0.3, 1.5, 0.05) var double_paddle_scale: float = 0.8
## SHRINK: opponent's paddle length multiplier and duration.
@export_range(0.2, 1.0, 0.05) var shrink_scale: float = 0.6
@export_range(0.5, 30.0, 0.5) var shrink_seconds: float = 6.0
## GROW: own paddle length multiplier and duration.
@export_range(1.0, 3.0, 0.05) var grow_scale: float = 1.5
@export_range(0.5, 30.0, 0.5) var grow_seconds: float = 6.0
## Power-ups, Air Hockey: items stay this far from each end line in front of the
## goal mouth (fraction of the field height), so the puck heading into a goal never picks one up.
@export_range(0.0, 0.5, 0.01) var powerup_goal_clearance_ratio: float = 0.25
## Air Hockey XXL: collector's mallet radius multiplier (duration: grow_seconds).
@export_range(1.0, 2.0, 0.05) var hockey_grow_scale: float = 1.4
## Air Hockey MINI: opponent's mallet radius multiplier (duration: shrink_seconds).
@export_range(0.3, 1.0, 0.05) var hockey_shrink_scale: float = 0.65
## Air Hockey DOUBLE: radius of the second mallet relative to the main one.
@export_range(0.3, 1.5, 0.05) var double_mallet_scale: float = 0.85
## Air Hockey DOUBLE: true = second mallet mirrors the finger left/right AND front/back
## (point mirror through the centre of the half); false = left/right only.
@export var double_mallet_mirror_y: bool = true
