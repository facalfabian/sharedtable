> **ENTWURF / DRAFT** – automatisch erstellt von GameDev am 9.12.2026. Das Original dieser Datei wurde nicht mitgeliefert; dieser Entwurf ist nur aus den Regeln in `AGENTS.md` abgeleitet. **Fabian: bitte prüfen oder durch dein Original ersetzen.**

# Skill: Dual Touch

- Raw touch (`InputEventScreenTouch` / `InputEventScreenDrag`) is read **only** in `scripts/input/touch_controller.gd`.
- Ownership is decided **once, at press**, from the half the finger lands in (`y >= split_y` → bottom). It never changes until release, even if the finger crosses the centre line.
- One finger per player; extra fingers on an owned side are ignored. Release/cancel/focus-loss frees ownership.
- UI: `screen_pressed` is emitted before ownership is assigned; a listener may call `consume_press()` – that finger then controls nothing until lifted.
- Pong: only the finger's x is used (paddle stays on its end line). Air Hockey: the full position, clamped to the own half.
- Other systems only receive `player_touch_started/moved/ended(player_id, world_position)`.
- Project settings: `emulate_touch_from_mouse = true` (desktop testing with one "finger"), `emulate_mouse_from_touch = false` (no duplicate mouse events on iPad).
- Automated check: `godot --headless --path . --script res://tests/dual_touch_sim.gd` (injects two simultaneous touches).
- Manual check on iPad (always required): both players move at the same time; slide one finger across the centre line → mallet stays in its half and the other mallet is unaffected; put a second finger down on one side → ignored.
