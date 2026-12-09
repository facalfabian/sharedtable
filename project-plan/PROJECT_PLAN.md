> **ENTWURF / DRAFT** – automatisch erstellt von GameDev am 9.12.2026. Das Original dieser Datei wurde nicht mitgeliefert; dieser Entwurf ist nur aus den Regeln in `AGENTS.md` abgeleitet. **Fabian: bitte prüfen oder durch dein Original ersetzen.**

# SharedTable – Project Plan

## Vision
A local, shared-screen multiplayer arcade game for iPad: **Classic Pong first** (default mode), **Air Hockey** as a selectable second mode.
Two players sit opposite each other around one iPad lying flat (portrait, locked).

## Priorities (in this order)
1. **Feel** – instant, precise response to the finger.
2. **Physics** – believable, tunable ball/mallet behaviour.
3. **Fun** – short, intense rallies.
4. **Graphics** – simple, readable, procedural until the core is fun.
5. **Features** – only after 1–4 are solid.

## Phases
| Phase | Goal | Status |
|---|---|---|
| 0 – Core loop | Table, two mallets with independent touches, ball physics, goals, score, restart | done |
| 0b – Pong first | Classic Pong as default mode, Air Hockey as option, start/pause/win screens, sounds, hit feedback | **done (needs iPad feel test)** |
| 0c – Formats & power-ups | Timed matches + sudden death, power-up mode (Pong + Air Hockey), rally paddle shrink | **done (needs iPad feel test)** |
| 1 – Feel pass | Tune PhysicsConfig on real iPads (both modes) | next |
| 2 – Readability | Better dual-side UI (goal/win feedback per side), serve indicator | planned |
| 3 – Polish | Visual style, audio, juice | planned |
| 4 – Features | Only after approval (power-ups are explicitly *not yet* allowed) | later |

## Out of scope (for now)
Online multiplayer, complex menus, power-ups, hard-coded pixel layouts.

## Definition of Done (every change)
- Runs without script errors (headless import + smoke test).
- Two simultaneous, independent touches work (one per player).
- Scores/feedback readable from both ends (one side rotated 180°).
- Physics constants live in `PhysicsConfig` / exported vars.
- Changed files listed + exact iPad test steps in the report.
