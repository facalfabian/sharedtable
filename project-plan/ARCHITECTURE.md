> **ENTWURF / DRAFT** – automatisch erstellt von GameDev am 9.12.2026. Das Original dieser Datei wurde nicht mitgeliefert; dieser Entwurf ist nur aus den Regeln in `AGENTS.md` abgeleitet. **Fabian: bitte prüfen oder durch dein Original ersetzen.**

# SharedTable – Architecture

One responsibility per script. Major systems talk via **signals**; `main.gd` only wires them and runs the game flow.

```
Main (scripts/game/main.gd)          game flow: serve → play → goal → serve, restart
├── Table (scripts/game/table.gd)    field geometry from viewport, rails, goal sensors, drawing
├── Ball (scenes/ball.tscn)          RigidBody2D + CCD, mallet-hit response, speed cap
├── MalletBottom / MalletTop         follow a finger target, clamped to own half
├── TouchController                  ONLY place that reads raw touch input; ownership at press
├── ScoreManager                     score + win condition
└── Hud (CanvasLayer)                two PlayerHud panels, top one rotated 180°
config/physics_config.tres            central PhysicsConfig resource (all tuning values)
```

## Signal flow
- `TouchController.player_touch_started/moved/ended(player_id, pos)` → Main → `Mallet.grab/move_target/release`
- `TouchController.screen_pressed` → Main (tap to restart after a match)
- `Table.goal_entered(defending_player)` → Main → `ScoreManager.add_point(scorer)`
- `ScoreManager.score_changed` → `Hud.show_scores`; `ScoreManager.match_won` → Main → `Hud.show_winner`
- `Table.layout_changed(field)` → Main → configures mallets, ball, HUD, touch split line
- `Ball.mallet_hit(player_id, impact_speed)` – reserved for sound/haptics

## Layout rules
- No hard-coded pixel positions: everything is derived from the visible viewport rect
  (`stretch mode = canvas_items`, `aspect = expand`), and sizes are ratios of the field width.
- Layout is rebuilt on every `size_changed`.

## Collision layers
1 = rails (StaticBody2D), 2 = ball. Goal sensors (Area2D) watch layer 2. Mallets are not physics bodies; the ball resolves mallet contacts itself (circle vs. circle) so the response is fully tunable.
