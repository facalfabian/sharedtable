> **ENTWURF / DRAFT** – automatisch erstellt von GameDev am 9.12.2026. Das Original dieser Datei wurde nicht mitgeliefert; dieser Entwurf ist nur aus den Regeln in `AGENTS.md` abgeleitet. **Fabian: bitte prüfen oder durch dein Original ersetzen.**

# Skill: Dual UI

- Every piece of player-facing text exists **twice**: one panel per player.
- The top player's panel is rotated 180° (`rotation = PI` around its centre) so it reads correctly from the opposite end.
- Scores are shown from each player's perspective: "own : opponent".
- Panels sit in their owner's half, near the centre line, low opacity, and never block input (`mouse_filter = ignore`; touch is handled in `_input` anyway).
- Positions and font sizes are computed from the field rect – no hard-coded pixels.
- Keep UI minimal: no complex menus. Restart = tap after a match ends.
