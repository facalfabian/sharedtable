> **ENTWURF / DRAFT** – automatisch erstellt von GameDev am 9.12.2026. Das Original dieser Datei wurde nicht mitgeliefert; dieser Entwurf ist nur aus den Regeln in `AGENTS.md` abgeleitet. **Fabian: bitte prüfen oder durch dein Original ersetzen.**

# Skill: Physics Feel

- All feel-related numbers live in `config/physics_config.tres` (`PhysicsConfig`). Never hard-code them in scripts.
- Lengths are ratios of the field width, speeds are field widths per second → same feel on every iPad.
- Ball: `RigidBody2D`, `continuous_cd = CCD_MODE_CAST_SHAPE`, gravity 0, rotation locked, friction 0.
- Rails have bounce 0; the ball carries `wall_bounce` (Godot adds both bounce values).
- **Pong paddle hit** (default mode): swept test of the ball front against the paddle face. Outgoing angle = `hit_offset (-1..1) × pong_max_bounce_angle_deg`; speed = `max(|v|, serve speed) × pong_rally_speedup + |paddle.vx| × pong_paddle_speed_boost`, capped at `pong_ball_max_speed_ratio`; then `paddle.vx × pong_paddle_velocity_transfer` is added sideways and the speed re-normalised. Ball always keeps ≥ `pong_min_vertical_ratio` of its speed toward an end.
- Rail bounces (both modes) get a random ±`wall_angle_variance_deg` so rallies never repeat forever.
- Progressive difficulty (Pong): paddle length × `max(1 − max(hits − rally_shrink_after_hits, 0) × rally_shrink_per_hit, rally_min_paddle_scale)`, reset on serve. Power-up effects multiply on top (`grow_scale`, `shrink_scale`; Air Hockey scales the mallet radius with `hockey_grow_scale`, `hockey_shrink_scale`).
- Pong: no damping, `pong_wall_bounce` = 1.0 (classic, no energy loss).
- **Air Hockey** mallet hit = circle vs. circle with infinite mallet mass:
  `v_rel = v_ball - v_mallet`; if approaching: `v_rel -= (1 + mallet_restitution) * dot(v_rel, n) * n`; `v_ball = v_rel + v_mallet * mallet_power`; then clamp to `ball_max_speed_ratio`.
- Mallet follows the finger with exponential smoothing (`mallet_follow_sharpness`) and a speed cap (`mallet_max_speed_ratio`).
- Physics runs at 120 Hz (Project Settings → Physics → Common).
- When reporting a physics change: list each exported variable with old → new value and why.
- Tuning checklist on device: (1) does the mallet feel glued to the finger? (2) can a hard flick score from your own half? (3) does a soft touch keep the ball controllable? (4) no tunnelling through rails at max speed.
