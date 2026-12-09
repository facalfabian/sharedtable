> **ENTWURF / DRAFT** – automatisch erstellt von GameDev am 9.12.2026. Das Original dieser Datei wurde nicht mitgeliefert; dieser Entwurf ist nur aus den Regeln in `AGENTS.md` abgeleitet. **Fabian: bitte prüfen oder durch dein Original ersetzen.**

# SharedTable – Game Design

## Setup
- One iPad lies flat between two players, **portrait locked**.
- **Bottom player** (blue) reads the screen normally; **top player** (red) sits opposite and sees all of their text rotated 180°.

## Flow
1. **Start screen** (shown to both players, top copy rotated): big tiles **PONG** (default, highlighted), **AIR HOCKEY**, and **BIS 7 PUNKTE (ändern)** which cycles 5 → 7 → 11. Tapping a mode starts the match.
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

## Common
- First to **5 / 7 / 11** (default 7) wins.
- Feedback: big score per player, PUNKT!/TOR! message + colour flash, hit rings, ball trail, procedural sounds (hit, wall, point, win, tap). Haptics where the platform supports it (not iPad Safari).

## Touch rules
- A finger belongs to the player whose half it **first touched**; this never changes until the finger lifts.
- One finger per player; additional fingers on an already-owned side are ignored.

## Not yet
Power-ups, online play, AI opponent, themes, timed/multi-ball modes.
