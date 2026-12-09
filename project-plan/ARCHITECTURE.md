> **ENTWURF / DRAFT** – automatisch erstellt von GameDev am 9.12.2026. Das Original dieser Datei wurde nicht mitgeliefert; dieser Entwurf ist nur aus den Regeln in `AGENTS.md` abgeleitet. **Fabian: bitte prüfen oder durch dein Original ersetzen.**

# SharedTable – Architecture

One responsibility per script. Major systems talk via **signals**; `main.gd` only wires them and runs the game flow.

```
Main (scripts/game/main.gd)          game flow: menu → serve → play → point → … → win → rematch; pause; mode switch
├── Table (scripts/game/table.gd)    field geometry from viewport, rails + goal sensors per mode, drawing
├── HitFx (scripts/feedback/hit_fx.gd)   expanding rings at hits (pure drawing)
├── PaddleBottom / PaddleTop         Pong: horizontal bar at own end, follows finger x
├── MalletBottom / MalletTop         Air Hockey: follow finger, clamped to own half
├── Ball (scenes/ball.tscn)          RigidBody2D + CCD; paddle (Pong) and mallet (Air Hockey) hit response, rail angle variance, trail
├── PaddleBottomExtra / PaddleTopExtra   DOUBLE power-up (Pong): second bar, inactive by default
├── MalletBottomExtra / MalletTopExtra   DOUBLE power-up (Air Hockey): second mallet mirroring the finger, inactive by default
├── PowerUpField (scripts/game/power_up_field.gd)  spawns/draws items, pickup by Ball.last_hitter
├── EffectTracker (scripts/game/effect_tracker.gd) active effects + remaining time per player
├── MatchClock (scripts/game/match_clock.gd)       countdown for timed matches
├── TouchController                  ONLY place that reads raw touch input; ownership at press; UI can consume a press
├── ScoreManager                     score, first-to-N or timed format, sudden death, series
├── Sfx (scripts/feedback/sfx.gd)        procedural sound effects (AudioStreamWAV built at startup)
├── Haptics (scripts/feedback/haptics.gd) Input.vibrate_handheld where supported
└── Hud (CanvasLayer)                flash overlay + two PlayerHud panels (top one rotated 180°): score, messages, pause button, tap menus
config/physics_config.tres            central PhysicsConfig resource (all tuning values, incl. Pong group)
scripts/core/game_mode.gd             GameMode.PONG (default) / GameMode.AIR_HOCKEY
scripts/core/power_up_kind.gd         PowerUpKind.FREEZE / DOUBLE / SHRINK ("MINI") / GROW ("XXL")
```

## Signal flow
- `TouchController.screen_pressed(pos)` → Main → `Hud.press_at(pos)`; if a tile/button was hit Main calls `TouchController.consume_press()` so that finger controls nothing.
- `TouchController.player_touch_started/moved/ended(player_id, pos)` → Main → paddle (Pong) or mallet (Air Hockey) `grab/move_target/release`
- `Hud.option_chosen(id)` → Main (`pong`, `air_hockey`, `points`, `pause`, `resume`, `restart`, `rematch`, `menu`)
- `Table.goal_entered(defending_player)` → Main → `ScoreManager.add_point(scorer)`
- `ScoreManager.score_changed` → `Hud.show_scores`; `ScoreManager.match_won` → Main → win screen
- `Ball.paddle_hit(player_id, strength, at)` / `Ball.wall_hit(strength, at)` → Main → Sfx, Haptics, HitFx
- `MatchClock.time_changed` → `Hud.show_time`; `MatchClock.time_up` → `ScoreManager.time_expired()` → `match_won` or `sudden_death_started` → `Hud.show_sudden_death`
- `PowerUpField.collected(kind, collector, at)` → Main → `EffectTracker.apply()` → `effects_changed(player, effects)` → Main sets paddle/mallet frozen / effect scale / extra bar or mallet, `Hud.show_effects`
- `Ball.paddle_hit` also counts the rally → Main → `Paddle.set_rally_scale()` (progressive shrink)
- `Table.layout_changed(field)` → Main → configures paddles, mallets, ball, HUD, FX, touch split line

## Pause
`get_tree().paused = true`. Main (and with it TouchController, Hud, Sfx) runs with `process_mode = ALWAYS`; Table, Ball, paddles, mallets and HitFx are `PAUSABLE`. Game timers are created with `process_always = false`, so serves and point pauses wait too.

## Layout rules
- No hard-coded pixel positions: everything is derived from the visible viewport rect
  (`stretch mode = canvas_items`, `aspect = expand`), and sizes are ratios of the field width/height.
- Layout is rebuilt on every `size_changed` and on every mode change.

## Collision layers
1 = rails (StaticBody2D), 2 = ball. Goal sensors (Area2D) watch layer 2. Paddles and mallets are not physics bodies; the ball resolves those contacts itself so the response is fully tunable.
