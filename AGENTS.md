# Agent Rules & Context Engineering — SharedTable (Expanded)

This file is the primary instruction set for any AI coding agent working on this project.  
Reference it at the start of every session. Place a copy or symlink as `AGENTS.md` in the Godot project root.

## Project Identity
- Name: SharedTable
- Type: Local shared-screen multiplayer arcade (Pong + Air Hockey hybrid)
- Engine: Godot 4.3+ (GDScript)
- Platform: iPad (portrait locked, two players opposite each other)
- Priority order: Feel → Physics → Fun → Graphics → Features

## Absolute Rules
1. **Feel first.** Never sacrifice responsiveness or physics satisfaction for features or visuals.
2. **Zone ownership is sacred.** Touch ownership is decided only at press and never changes until release. No cross-control.
3. **Both players must see everything clearly.** Scores and feedback work when one side is rotated 180°.
4. **All physics constants must be tunable.** Use exported variables or a central PhysicsConfig Resource. No magic numbers.
5. **Keep scenes text-friendly.** Clear node names and hierarchy in `.tscn` files.
6. **One responsibility per script.**
7. **Signals over direct node references** between major systems.
8. **Always describe dual-touch test steps** after input or physics changes.

## Coding Standards
- GDScript with clear names and type hints on public methods/signals
- Comments only for non-obvious physics math or ownership logic
- Prefer signals and `await`
- Ball = RigidBody2D with continuous CD unless a documented reason exists
- Raw touch events only inside TouchController

## Required Reading Before Coding
1. project-plan/PROJECT_PLAN.md
2. project-plan/TECH_STACK.md
3. project-plan/ARCHITECTURE.md
4. project-plan/GAME_DESIGN.md
5. Relevant skill: physics-feel.md, dual-touch.md, or dual-ui.md

## Harness / Workflow
- Restate the requirement and affected system before writing code.
- After changes: list modified files + exact dual-touch / physics test steps.
- Physics work: show the exported variable names and starting values used.
- Leave the project in a playable state after every meaningful change.
- Prefer small, focused commits.

## Forbidden in Early Phases
- Online multiplayer
- Complex menus before the core loop is fun
- Hard-coded pixel positions that break on different iPad sizes
- Ignoring portrait lock
- Power-ups before juice and basic modes exist

## Definition of Done
- Works with two simultaneous independent touches
- Readable and fair from both ends of the table
- Physics constants exposed
- No regression in frame rate or input latency
- Clear test steps provided