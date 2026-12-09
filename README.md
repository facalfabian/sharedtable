# SharedTable

Lokales **Shared-Screen-Multiplayer-Arcade** fürs iPad: eine Mischung aus **Pong und Air Hockey**.
Ein iPad liegt flach zwischen zwei Spielern (Hochformat, fixiert). Jeder steuert mit einem Finger seinen Schläger in seiner Hälfte und versucht, den Puck ins gegnerische Tor zu schießen.

Gebaut mit **Godot 4.3+** (aktuell exportiert mit Godot 4.7.2) in typisiertem GDScript.

## ▶️ Jetzt testen

**Live-Testlink (iPad/iPhone, Safari):** https://facalfabian.github.io/sharedtable/

Der Link wird bei jedem Push auf `main` automatisch neu gebaut (GitHub Actions → Branch `gh-pages`). Nach einem Push dauert es ca. 2–3 Minuten, bis die neue Version online ist.

## So testest du auf dem iPad

1. Link oben in **Safari** öffnen. Beim ersten Laden ca. 40 MB (Godot-Engine) – kurz warten, bis das Spielfeld erscheint.
2. Hochformat-Sperre im Kontrollzentrum einschalten und das iPad **flach auf den Tisch** legen.
3. **Spieler Blau** sitzt unten (normale Leserichtung), **Spieler Rot** sitzt gegenüber oben. Rots Anzeigen stehen für ihn richtig herum (um 180° gedreht).
4. Jeder legt **einen Finger in seine Hälfte** – der Schläger folgt dem Finger. Beide können gleichzeitig spielen.
5. Puck ins gegnerische Tor (farbiger Balken am Rand) = Punkt. Wer zuerst **7 Punkte** hat, gewinnt.
6. Nach Spielende: **irgendwo tippen** → neues Spiel.
7. Tipp: Über „Teilen → Zum Home-Bildschirm" läuft es fast im Vollbild ohne Safari-Leisten.

Falls nach einem Update noch die alte Version erscheint: Seite neu laden (ggf. Tab schließen und neu öffnen).

## Code vom iPhone/iPad reviewen

- **GitHub-App** (iOS): Repo `facalfabian/sharedtable` → *Code* (Dateien lesen), *Commits* (was hat sich geändert, mit Diff), *Actions* (läuft der Web-Build?).
- **Im Browser:** https://github.com/facalfabian/sharedtable – Taste `.` bzw. `github.dev` funktioniert auf dem iPad mit Tastatur für eine Editor-Ansicht.
- **Im Grok-Chat:** Frag mich einfach („Zeig mir die Änderung an der Ballphysik“) – ich fasse Änderungen zusammen und liste geänderte Dateien.

## Werte tunen (Physik)

Alle Physik-Werte liegen zentral in [`config/physics_config.tres`](config/physics_config.tres) (Script: `scripts/core/physics_config.gd`). Längen sind Anteile der Spielfeldbreite, Geschwindigkeiten in Spielfeldbreiten pro Sekunde – dadurch fühlt es sich auf jedem iPad gleich an.

| Variable | Startwert | Bedeutung |
|---|---|---|
| `ball_radius_ratio` | 0.035 | Puck-Radius (× Feldbreite) |
| `ball_mass` | 1.0 | Masse des Pucks |
| `wall_bounce` | 0.92 | Abprallen an den Banden (1 = kein Energieverlust) |
| `ball_linear_damp` | 0.25 | „Luftkissen-Reibung“, bremst den Puck langsam ab |
| `ball_max_speed_ratio` | 3.2 | Max. Puck-Tempo (Feldbreiten/s) |
| `mallet_radius_ratio` | 0.075 | Schläger-Radius (× Feldbreite) |
| `mallet_max_speed_ratio` | 8.0 | Max. Schläger-Tempo (Feldbreiten/s) |
| `mallet_follow_sharpness` | 40.0 | Wie direkt der Schläger dem Finger folgt (höher = weniger Verzögerung) |
| `mallet_restitution` | 0.85 | Abprallen Puck ↔ Schläger |
| `mallet_power` | 1.0 | Anteil der Schlägerbewegung, der auf den Puck übertragen wird |
| `border_ratio` | 0.03 | Breite der sichtbaren Bande (× Bildschirmbreite) |
| `goal_width_ratio` | 0.38 | Torbreite (× Feldbreite) |
| `wall_thickness_ratio` | 0.25 | Dicke der unsichtbaren Kollisionswände |
| `serve_offset_ratio` | 0.18 | Abstand des Anstoßpunkts von der Mittellinie (× Feldhöhe) |

Spielablauf (in `scenes/main.tscn` / `scripts/game/main.gd`): `goal_pause_seconds = 0.9`, `restart_lock_seconds = 0.8`, `points_to_win = 7` (ScoreManager). Physik-Takt: 120 Hz.

## Projektstruktur

```
AGENTS.md                  Regeln & Kontext für die KI-Agenten (Quelle der Wahrheit)
project.godot              Projekt: Hochformat, Stretch canvas_items/expand, Multitouch-Einstellungen
export_presets.cfg         Web-Export (single-threaded → läuft auf GitHub Pages ohne Spezial-Header)
config/physics_config.tres zentrale Physik-Werte (PhysicsConfig)
scenes/                    main, ball, mallet, hud, player_hud (.tscn, textfreundlich)
scripts/core/              PhysicsConfig, Players (IDs)
scripts/game/              main (Spielablauf), table (Feld/Banden/Tore), ball, mallet, score_manager
scripts/input/             touch_controller (EINZIGER Ort für rohe Touch-Eingaben)
scripts/ui/                hud, player_hud (Anzeige pro Spieler, oben um 180° gedreht)
tests/dual_touch_sim.gd    Headless-Test: zwei gleichzeitige Touches, Besitz, Treffer, Tore
project-plan/              Plan, Tech-Stack, Architektur, Game-Design (aktuell ENTWÜRFE)
skills/                    physics-feel, dual-touch, dual-ui (aktuell ENTWÜRFE)
.github/workflows/web.yml  baut den Web-Export und veröffentlicht ihn auf GitHub Pages
```

## Workflow

1. **Du** beschreibst im Grok-Chat, was du willst (Idee, Bug, „Puck zu langsam“).
2. **Ich (GameDev)** schreibe den Code, teste ihn headless (Import + Dual-Touch-Test) und pushe auf `main`.
3. GitHub Actions baut automatisch die Web-Version → Testlink ist nach ein paar Minuten aktuell.
4. **Du** testest auf dem iPad (am besten zu zweit) und reviewst bei Bedarf in der GitHub-App.
5. Feedback im Chat → nächste Runde. Bei jeder Änderung bekommst du: geänderte Dateien, exakte Testschritte, und bei Physik-Änderungen die Variablen mit alten/neuen Werten.

## Lokal entwickeln (optional, Mac/PC)

Godot 4.3+ installieren → `project.godot` öffnen → F5. Mit der Maus wird ein Finger simuliert.
Test: `godot --headless --path . --script res://tests/dual_touch_sim.gd`
