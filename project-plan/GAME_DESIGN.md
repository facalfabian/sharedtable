> **ENTWURF / DRAFT** – automatisch erstellt von GameDev am 9.12.2026. Das Original dieser Datei wurde nicht mitgeliefert; dieser Entwurf ist nur aus den Regeln in `AGENTS.md` abgeleitet. **Fabian: bitte prüfen oder durch dein Original ersetzen.**

# SharedTable – Game Design

## Setup
- One iPad lies flat between two players, **portrait locked**.
- **Bottom player** (blue) reads the screen normally; **top player** (red) sits opposite and sees all of their text rotated 180°.

## Core loop
1. Ball (puck) starts at rest on the receiving player's side.
2. Each player controls one mallet with one finger, only inside their own half (the mallet can reach the centre line).
3. Hitting the ball transfers the mallet's motion (air-hockey feel); rails bounce the ball (Pong feel).
4. Ball fully crossing a goal line in a goal mouth = point for the opponent.
5. After a goal: short pause, then the ball is served to the player who conceded.
6. First to **7** wins (`ScoreManager.points_to_win`). Tap anywhere to start a new match.

## Touch rules
- A finger belongs to the player whose half it **first touched**; this never changes until the finger lifts.
- One finger per player; additional fingers on an already-owned side are ignored.

## Not yet
Power-ups, online play, menus, AI opponent.
