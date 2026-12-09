> **ENTWURF / DRAFT** – automatisch erstellt von GameDev am 9.12.2026. Das Original dieser Datei wurde nicht mitgeliefert; dieser Entwurf ist nur aus den Regeln in `AGENTS.md` abgeleitet. **Fabian: bitte prüfen oder durch dein Original ersetzen.**

# SharedTable – Game Design

## Setup
- One iPad lies flat between two players, **portrait locked**.
- **Bottom player** (blue) reads the screen normally; **top player** (red) sits opposite and sees all of their text rotated 180°.

## Flow
1. **Start screen** (shown to both players, top copy rotated): big tiles **PONG** (default, highlighted), **AIR HOCKEY**, a **format** tile cycling BIS 5 / 7 / 11 PUNKTE → 1 / 2 / 3 MINUTEN, and **POWER-UPS: AN/AUS** (both modes). Tapping a mode starts the match.
2. Match → after every point a short pause and a new serve to the player who conceded.
3. **Pause**: each player has a small **II** button on their side → WEITER / NEUSTART / MODUS WÄHLEN.
4. **Win screen** per player: GEWONNEN! / VERLOREN, final score, series score (matches won in this mode) → **REVANCHE** or **MODUS WÄHLEN**. Taps are ignored for a short moment so a last hit doesn't skip it.
5. Taps on tiles/buttons never move a paddle (the finger is "used up" by the UI until lifted).

## Mode 1 – Classic Pong (default)
- Each player has a horizontal **paddle** near their own end line. It only moves **left/right**; the finger can be anywhere in the player's own half (only its x matters).
- Side rails bounce the ball without energy loss, with a tiny random angle so rallies never loop.
- **Miss the ball = point for the opponent** (ball fully passes your end line).
- Where the ball hits the paddle sets the outgoing angle (centre = straight, edge = up to 60°).
- Every hit speeds the ball up a little (rally speed-up); a **fast-moving paddle** hits harder and adds sideways spin ("english").
- Serve: ball waits in the centre, then flies toward the player who conceded at a random angle.

## Mode 2 – Air Hockey (option)
- Each player controls a round **mallet** freely inside their own half (can reach the centre line).
- Hitting the puck transfers the mallet's motion; low friction air-cushion feel.
- Puck fully crossing the line inside a **goal mouth** = point; the end rails beside the goal bounce.
- Serve: puck at rest on the side of the player who conceded.

## Match formats
- First to **5 / 7 / 11** points (default 7), or **timed 1 / 2 / 3 minutes**.
- Timed: a countdown is shown to both players (top copy rotated). Points never end a timed match. At 0:00 the leader wins; on a tie it's **SUDDEN DEATH** – the next point wins.
- The clock runs during serves and point pauses and stops with the pause menu.

## Progressive difficulty (Pong)
- Every paddle hit speeds the ball up ×1.05 (`pong_rally_speedup`) up to the max speed.
- After 4 hits in a rally both paddles lose 2 % of their length per hit, down to 70 %. Full length again on every serve.

## Power-up mode (Pong and Air Hockey, toggle on the start screen)
- Items appear in a band around the centre line (equally far from both players, away from the side rails), at most 2 at once, one every 5 s, each lasts 12 s.
- **Attribution:** the item goes to the player whose paddle touched the ball last. A freshly served ball nobody has hit yet collects nothing.
- **FREEZE** (snowflake, power-down): opponent's paddle frozen 1.0 s.
- **DOPPEL** (two bars, power-up): collector gets a second, slightly shorter bar between their paddle and the centre line for 8 s; the same finger moves both bars. The ball passes the front bar from behind and only bounces when it comes from the opponent.
- **MINI** (arrows in, power-down): opponent's paddle ×0.6 for 6 s.
- **XXL** (arrows out, power-up): own paddle ×1.5 for 6 s.
- Picking an active effect again refreshes its timer; XXL and MINI multiply. Both players always see "DU: …" / "GEGNER: …" with the remaining seconds.
- Icons are drawn 180°-symmetric so both ends read them the same way.
- **Air Hockey** uses the same four kinds, same durations, same attribution (the puck's last hitter) and the same HUD, adapted to round mallets:
  - FREEZE: opponent's mallet ignores the finger for `freeze_seconds` (still blocks the puck).
  - DOPPEL: collector gets a second mallet (radius ×0.85) for 8 s. It mirrors the finger through the centre of the collector's half (left/right and front/back, `double_mallet_mirror_y`), so it never leaves that half; the same finger drives both and nobody else can touch it.
  - MINI: opponent's mallet radius ×0.65 (`hockey_shrink_scale`) for 6 s. XXL: own mallet radius ×1.4 (`hockey_grow_scale`) for 6 s. The mallet stays fully inside the rails while it grows.
  - Items never spawn in the strips in front of the goal mouths (`powerup_goal_clearance_ratio`), so a puck heading into a goal cannot collect one.

## Common
- Feedback: big score per player, PUNKT!/TOR! message + colour flash, hit rings, ball trail, procedural sounds (hit, wall, point, win, tap). Haptics where the platform supports it (not iPad Safari).

## Touch rules
- A finger belongs to the player whose half it **first touched**; this never changes until the finger lifts.
- One finger per player; additional fingers on an already-owned side are ignored.

## Not yet
Online play, AI opponent, themes, multi-ball (replaced by the power-up mode).
