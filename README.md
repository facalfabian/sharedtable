# SharedTable

Lokales **Shared-Screen-Multiplayer-Arcade** fürs iPad: **Classic Pong** (Standard) und **Air Hockey** (Option im Startbildschirm).
Ein iPad liegt flach zwischen zwei Spielern (Hochformat, fixiert). Jeder steuert mit einem Finger seinen Schläger in seiner Hälfte.

Gebaut mit **Godot 4.3+** (aktuell exportiert mit Godot 4.7.2) in typisiertem GDScript.

## ▶️ Jetzt testen

**Live-Testlink (iPad/iPhone, Safari):** https://facalfabian.github.io/sharedtable/

Der Link wird bei jedem Push auf `main` automatisch neu gebaut (GitHub Actions → Branch `gh-pages`). Nach einem Push dauert es ca. 2–3 Minuten, bis die neue Version online ist.

## So testest du auf dem iPad

1. Link oben in **Safari** öffnen. Beim ersten Laden ca. 40 MB (Godot-Engine) – kurz warten. **Stummschalter/Lautlos aus**, sonst bleibt der Ton auf iOS stumm.
2. Hochformat-Sperre im Kontrollzentrum einschalten und das iPad **flach auf den Tisch** legen.
3. **Spieler Blau** sitzt unten, **Spieler Rot** gegenüber oben. Alles, was Rot lesen muss, steht für ihn richtig herum (um 180° gedreht).
4. **Startbildschirm** (für beide sichtbar): **PONG** (Standard, hervorgehoben) oder **AIR HOCKEY** antippen. Die Format-Kachel schaltet BIS 5 / 7 / 11 PUNKTE → 1 / 2 / 3 MINUTEN um. **POWER-UPS: AN/AUS** schaltet den Power-up-Modus (Pong und Air Hockey).
   - **Zeitspiel:** Countdown für beide sichtbar. Bei 0:00 gewinnt, wer führt; bei Gleichstand **SUDDEN DEATH** – der nächste Punkt gewinnt.
   - **Power-ups:** Items liegen rund um die Mittellinie. Wer den Ball **zuletzt berührt** hat und ihn über ein Item spielt, bekommt es (frisch aufgeschlagener Ball sammelt nichts). FREEZE ❄ (Gegner 1 s eingefroren), DOPPEL (zweiter Balken 8 s), MINI (Gegner-Balken ×0,6 für 6 s), XXL (eigener Balken ×1,5 für 6 s). Aktive Effekte stehen bei beiden mit Restzeit.
   - **Power-ups im Air Hockey:** gleiche Regel (der Puck, den du zuletzt berührt hast, sammelt). FREEZE: Gegner-Schläger 1 s eingefroren; DOPPEL: zweiter, kleinerer Schläger (×0,85) für 8 s, der den Finger durch die Mitte deiner Hälfte spiegelt (links/rechts und vorne/hinten); MINI: Gegner-Schläger Radius ×0,65 für 6 s; XXL: eigener Schläger Radius ×1,4 für 6 s. Items erscheinen nie vor den Toren.
   - **Spannung:** Ab dem 4. Treffer im Ballwechsel werden beide Balken pro Treffer 2 % kürzer (min. 70 %), der Ball wird pro Treffer 5 % schneller.
5. **Pong:** Finger irgendwo in die eigene Hälfte – der Balken an deinem Ende folgt nur links/rechts. Ball verpasst = Punkt für den Gegner.
6. **Air Hockey:** Schläger folgt dem Finger frei in der eigenen Hälfte. Puck ins gegnerische Tor = Punkt.
7. **II** (auf jeder Seite) = Pause → WEITER / NEUSTART / MODUS WÄHLEN.
8. Siegerbildschirm: **REVANCHE** oder **MODUS WÄHLEN**. Die Serie (gewonnene Matches) wird mitgezählt.
9. Tipp: Über „Teilen → Zum Home-Bildschirm" läuft es fast im Vollbild ohne Safari-Leisten.

Falls nach einem Update noch die alte Version erscheint: Seite neu laden (ggf. Tab schließen und neu öffnen).

**Haptik:** Safari auf iPhone/iPad unterstützt keine Vibration, und iPads haben keinen Vibrationsmotor. Der Code ist vorbereitet (`scripts/feedback/haptics.gd`) und wirkt auf Android und in einer späteren nativen iPhone-App.

## Code vom iPhone/iPad reviewen

- **GitHub-App** (iOS): Repo `facalfabian/sharedtable` → *Code* (Dateien lesen), *Commits* (was hat sich geändert, mit Diff), *Actions* (läuft der Web-Build?).
- **Im Browser:** https://github.com/facalfabian/sharedtable – Taste `.` bzw. `github.dev` funktioniert auf dem iPad mit Tastatur für eine Editor-Ansicht.
- **Im Grok-Chat:** Frag mich einfach („Zeig mir die Änderung an der Ballphysik“) – ich fasse Änderungen zusammen und liste geänderte Dateien.

## Werte tunen (Physik)

Alle Physik-Werte liegen zentral in [`config/physics_config.tres`](config/physics_config.tres) (Script: `scripts/core/physics_config.gd`). Längen sind Anteile der Spielfeldbreite, Geschwindigkeiten in Spielfeldbreiten pro Sekunde – dadurch fühlt es sich auf jedem iPad gleich an.

**Pong (Standard-Modus)**

| Variable | Startwert | Bedeutung |
|---|---|---|
| `pong_ball_radius_ratio` | 0.028 | Ball-Radius (× Feldbreite) |
| `pong_wall_bounce` | 1.0 | Abprallen an den Seiten (1 = klassisch, kein Energieverlust) |
| `pong_paddle_width_ratio` | 0.24 | Balkenlänge (× Feldbreite) |
| `pong_paddle_thickness_ratio` | 0.03 | Balkendicke (× Feldbreite) |
| `pong_paddle_offset_ratio` | 0.07 | Abstand Balken ↔ eigene Endlinie (× Feldhöhe) |
| `pong_paddle_follow_sharpness` | 60.0 | Wie direkt der Balken dem Finger folgt |
| `pong_paddle_max_speed_ratio` | 10.0 | Max. Balken-Tempo (Feldbreiten/s) |
| `pong_serve_speed_ratio` | 0.9 | Aufschlag-Tempo (Feldbreiten/s) |
| `pong_serve_angle_deg` | 25.0 | Max. Zufallswinkel beim Aufschlag (±°) |
| `pong_max_bounce_angle_deg` | 60.0 | Abprallwinkel bei Treffer an der Balkenkante |
| `pong_rally_speedup` | 1.05 | Tempo-Faktor pro Treffer (Ballwechsel wird schneller) |
| `pong_paddle_speed_boost` | 0.15 | Anteil des Balken-Tempos, der den Schlag härter macht |
| `pong_paddle_velocity_transfer` | 0.3 | Anteil der Balkenbewegung, der seitlich mitgegeben wird („Effet") |
| `pong_ball_max_speed_ratio` | 2.6 | Max. Ball-Tempo (Feldbreiten/s) |
| `pong_min_vertical_ratio` | 0.35 | Mindestanteil Richtung Endlinie (kein endloses Seiten-Pingpong) |
| `wall_angle_variance_deg` | 3.0 | Zufälliger Zusatzwinkel bei jedem Banden-Abpraller (beide Modi) |
| `rally_shrink_after_hits` | 4 | Treffer im Ballwechsel, bevor die Balken schrumpfen |
| `rally_shrink_per_hit` | 0.02 | Längenverlust pro weiterem Treffer |
| `rally_min_paddle_scale` | 0.7 | Mindestlänge durch Schrumpfen |

**Power-ups (Pong und Air Hockey)**

| Variable | Startwert | Bedeutung |
|---|---|---|
| `powerup_first_spawn_delay` | 3.0 | Sekunden bis zum ersten Item |
| `powerup_spawn_interval` | 5.0 | Sekunden zwischen Items |
| `powerup_max_items` | 2 | Max. Items gleichzeitig |
| `powerup_item_lifetime` | 12.0 | Sekunden, bis ein Item verschwindet |
| `powerup_item_radius_ratio` | 0.055 | Item-Radius (× Feldbreite) |
| `powerup_spawn_band_ratio` | 0.2 | Items nur ± so weit von der Mittellinie (× Feldhöhe) |
| `powerup_side_margin_ratio` | 0.18 | Abstand der Items zu den Seiten (× Feldbreite) |
| `powerup_goal_clearance_ratio` | 0.25 | Air Hockey: Streifen vor den Toren ohne Items (× Feldhöhe) |
| `hockey_grow_scale` | 1.4 | Air Hockey XXL: Schläger-Radius (Dauer `grow_seconds`) |
| `hockey_shrink_scale` | 0.65 | Air Hockey MINI: Gegner-Radius (Dauer `shrink_seconds`) |
| `double_mallet_scale` | 0.85 | Air Hockey DOPPEL: Radius des zweiten Schlägers |
| `double_mallet_mirror_y` | true | zweiter Schläger spiegelt auch vorne/hinten (false = nur links/rechts) |
| `freeze_seconds` | 1.0 | FREEZE-Dauer |
| `double_seconds` | 8.0 | DOPPEL-Dauer |
| `double_paddle_offset_ratio` | 0.24 | Abstand des zweiten Balkens zur eigenen Endlinie (× Feldhöhe) |
| `double_paddle_scale` | 0.8 | Länge des zweiten Balkens |
| `shrink_scale` / `shrink_seconds` | 0.6 / 6.0 | MINI für den Gegner |
| `grow_scale` / `grow_seconds` | 1.5 / 6.0 | XXL für dich |

**Air Hockey (Option)**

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
| `goal_width_ratio` | 0.38 | Torbreite (× Feldbreite) |
| `serve_offset_ratio` | 0.18 | Abstand des Anstoßpunkts von der Mittellinie (× Feldhöhe) |

**Allgemein:** `border_ratio` 0.03 (sichtbare Bande), `wall_thickness_ratio` 0.25 (unsichtbare Kollisionswände).

Spielablauf (`scripts/game/main.gd`): `goal_pause_seconds = 0.9`, `serve_delay_seconds = 0.8`, `restart_lock_seconds = 0.8`; Formate im Startbildschirm: bis 5/7/11 Punkte oder 1/2/3 Minuten (`FORMATS` in `main.gd`). Sound (`Sfx`): `volume_db = -6`, `hit_pitch_min/max = 0.9/1.5`. Haptik (`Haptics`): `hit_ms = 12`, `score_ms = 60`, `win_ms = 180`. Physik-Takt: 120 Hz.

## Projektstruktur

```
AGENTS.md                  Regeln & Kontext für die KI-Agenten (Quelle der Wahrheit)
project.godot              Projekt: Hochformat, Stretch canvas_items/expand, Multitouch-Einstellungen
export_presets.cfg         Web-Export (single-threaded → läuft auf GitHub Pages ohne Spezial-Header)
config/physics_config.tres zentrale Physik-Werte (PhysicsConfig)
scenes/                    main, ball, paddle, mallet, hud, player_hud (.tscn, textfreundlich)
scripts/core/              PhysicsConfig, Players (IDs), GameMode (PONG / AIR_HOCKEY), PowerUpKind
scripts/game/              main (Spielablauf), table (Feld/Banden/Tore), ball, paddle (Pong), mallet (Air Hockey), score_manager,
                           match_clock (Zeitspiel), power_up_field (Items), effect_tracker (aktive Effekte)
scripts/feedback/          sfx (prozedurale Sounds), haptics, hit_fx (Treffer-Ringe)
scripts/input/             touch_controller (EINZIGER Ort für rohe Touch-Eingaben)
scripts/ui/                hud, player_hud (Anzeige + Menüs pro Spieler, oben um 180° gedreht)
tests/dual_touch_sim.gd    Headless-Test beider Modi: Menü, zwei gleichzeitige Touches, Besitz, Grenzen, Treffer, Punkte, Pause, Modus-Wechsel, Revanche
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

Godot 4.3+ installieren → `project.godot` öffnen → F5. Mit der Maus wird ein Finger simuliert. Taste `R` = Neustart.
Test: `godot --headless --path . --script res://tests/dual_touch_sim.gd`
