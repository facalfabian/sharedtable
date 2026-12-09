> **ENTWURF / DRAFT** – automatisch erstellt von GameDev am 9.12.2026. Das Original dieser Datei wurde nicht mitgeliefert; dieser Entwurf ist nur aus den Regeln in `AGENTS.md` abgeleitet. **Fabian: bitte prüfen oder durch dein Original ersetzen.**

# Skill: Dual UI

- Every piece of player-facing text exists **twice**: one panel per player.
- The top player's panel is rotated 180° (`rotation = PI` around its centre) so it reads correctly from the opposite end.
- Scores are shown from each player's perspective: "own : opponent".
- Panels sit in their owner's half, near the centre line, low opacity, and never block input (`mouse_filter = ignore`; touch is handled in `_input` anyway).
- Positions and font sizes are computed from the field rect – no hard-coded pixels.
- Timer, SUDDEN DEATH, pickup messages and active effects ("DU: …" / "GEGNER: …" + seconds) exist per player like the score. Power-up icons are 180°-symmetric shapes, not text.
- Keep UI minimal: one start screen (PONG / AIR HOCKEY / points), a pause button per player, a win screen with REVANCHE. Each menu is shown to both players as big tap tiles; either player can use their own copy.
- UI taps are hit-tested by `Hud.press_at()` (rotation-aware) and consumed in TouchController, so they never move a paddle.
