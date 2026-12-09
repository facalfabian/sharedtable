> **ENTWURF / DRAFT** – automatisch erstellt von GameDev am 9.12.2026. Das Original dieser Datei wurde nicht mitgeliefert; dieser Entwurf ist nur aus den Regeln in `AGENTS.md` abgeleitet. **Fabian: bitte prüfen oder durch dein Original ersetzen.**

# SharedTable – Tech Stack

- **Engine:** Godot 4.3+ (project currently built and exported with **Godot 4.7.2 stable**).
- **Language:** GDScript, fully typed (`var x: float`, typed arrays, typed signals).
- **Renderer:** Compatibility (OpenGL ES 3 / WebGL 2) – required for the web build and fine for 2D.
- **Target:** iPad, portrait locked, two players opposite each other.
- **Test build:** Web export (single-threaded, no SharedArrayBuffer / cross-origin isolation needed) hosted on GitHub Pages, opened in Safari on the iPad.
- **CI:** GitHub Actions downloads Godot + web export templates, exports the web build and publishes it to the `gh-pages` branch.
- **Later:** native iOS export via Xcode (needs a Mac + Apple developer account).
- **Physics:** Godot 2D physics; ball = `RigidBody2D` with continuous collision detection; physics tick 120 Hz.
- **Assets:** procedural drawing (`_draw()`) for now – no image assets.
