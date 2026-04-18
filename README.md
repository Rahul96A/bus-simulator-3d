# Bus Simulator 3D

A modular bus-driving game in two flavours that share the same design vocabulary
(yellow / high-contrast marketing look, arcade-but-grounded physics, modular
world):

1. **`/preview/index.html`** &mdash; a **playable 3D browser game** built with
   **Three.js** (WebGL2). Runs in any modern browser, no build step, no Flutter
   toolchain required. This is the "open it and drive" version.
2. **`/lib` + `/assets` + `pubspec.yaml`** &mdash; the original **Flutter + Flame
   + Forge2D** scaffold for the native mobile/desktop build. Drop it into
   `flutter create`, `flutter pub get`, `flutter run`, and you have a
   physics-driven bus game on Android/iOS/desktop/web.

Both builds share the same routing / HUD / input philosophy so you can swap
between them as you iterate.

---

## The 3D browser build (recommended starting point)

![tech](https://img.shields.io/badge/three.js-0.160-000?logo=three.js)
![webgl](https://img.shields.io/badge/WebGL-2-990000)
![license](https://img.shields.io/badge/license-MIT-43A047)

### Run it locally

```bash
# from the repo root
python -m http.server 5577 --directory preview
# then open http://localhost:5577/
```

Or use any static server (`npx serve preview`, `http-server`, nginx&hellip;).
No bundler, no npm install &mdash; Three.js is pulled from an `<script
type="importmap">` CDN.

### Features

* **Full 3D world** &mdash; Three.js + WebGL2, ACES filmic tone mapping,
  PCF shadow map.
* **Environment toggle** &mdash; **City** (instanced skyscrapers, shops,
  streetlights, traffic cones) or **Country** (grass plains, distant hills,
  pine forest, farmhouses, wooden fences).
* **Time of day** &mdash; **Day** (warm sun, blue sky) or **Night** (dim
  ambient, warm horizon glow from streetlights, dark navy fog).
* **Procedural ambient music** &mdash; 3-voice sine pad + triangle arpeggio
  with delay feedback, cycling through Cmaj / Amin / Fmaj / Gmaj / Emin /
  Dmin. Toggleable in the main menu and in-game.
* **Bicycle-model vehicle physics** &mdash; gear direction (D/R/N), rolling
  friction, yaw from steering, drift-free at standstill.
* **Chase camera** that snaps on respawn and lerps to target during play.
* **HUD** &mdash; analog speedo dial, gear indicator, passenger counter,
  stop counter, mini-map with route polyline, bus dot, and stop pins.
* **Procedural audio** &mdash; sawtooth engine with lowpass filter that
  responds to throttle and speed; square-wave horn; triangle arpeggio for
  music. No audio assets needed.
* **Keyboard + touch controls** &mdash; WASD / arrows on desktop, on-screen
  pedal strip on mobile (auto-landscape on touch devices).

### Controls

| Action               | Keyboard            | Touch                    |
|----------------------|---------------------|--------------------------|
| Throttle             | `W` / `↑`           | GAS pedal (hold)         |
| Brake / Reverse      | `S` / `↓`           | BRAKE pedal (hold)       |
| Steer                | `A`/`D` or `←`/`→`  | Steering strip           |
| Horn                 | `H`                 | Horn button              |
| Gear (D &rarr; R &rarr; N)  | `F`          | Gear button              |
| Handbrake            | `Space`             | &mdash;                  |
| Pause                | `Esc` / `P`         | Pause chip (top right)   |

### Performance notes

The 3D build is tuned for mid-range hardware:

* **InstancedMesh everything** &mdash; buildings, trees, streetlight poles
  and heads, fence posts, hills, and cones all render as a single
  `THREE.InstancedMesh` per kind. Total scene is roughly 8 draw calls
  instead of 1400+ if every prop were a separate mesh.
* **Zero PointLights at night** &mdash; streetlights, shop windows, and
  horizon glow are pure emissive materials plus a baked warm-fog tint.
  Adding per-light PointLights tanks the framerate by ~60% on integrated
  GPUs; the illusion works fine without them.
* **Antialiasing off**, DPR capped at `1.5`, shadow map `1024&times;1024`,
  `PCFShadowMap` instead of `PCFSoftShadowMap`.
* **Custom sky shader** with a single `uMode` uniform mixes day/night
  palettes; swapping modes is one uniform write, zero re-uploads.
* **`preserveDrawingBuffer: true`** for headless screenshotting &mdash; safe
  to keep on in production, cost is negligible on modern drivers.

### Debug hooks

The 3D build exposes a few module-scope handles on `window` for debugging
and automated screenshotting:

* `window.__three` &mdash; `{ renderer, scene, camera, state, settings }`
* `window.__renderOnce()` &mdash; render one frame without advancing the
  game clock
* `window.__paused` &mdash; boolean; set `true` to freeze the render loop
* `window.__applyTimeOfDay('day' | 'night')`
* `window.__addEnv('city' | 'country')`
* `window.__startMusic()` / `window.__stopMusic()`
* `window.__audioProbe()` &mdash; returns `{ctxState, musicOn, padVoices,
  masterGain, step, schedulerActive}` for verifying the music engine
* `window.__errs` &mdash; array of any uncaught errors (installed before
  the main module so we never lose stack traces)

---

## The Flutter + Flame build

A production-grade starter for the native game: physics-driven bus,
procedural / JSON-defined routes, a Flutter-widget HUD, audio + haptics,
and a clean separation between rendering, physics, state, and UI.

### Quick start

```bash
flutter pub get
flutter run -d <device>
```

* **Mobile** (Android/iOS) &mdash; full touch + haptics. Landscape enforced.
* **Desktop / Web** &mdash; keyboard controls out of the box.

Runs at a locked **60 FPS** with a fixed-step physics loop.

### Controls (native build)

| Action              | Touch                   | Keyboard           | Gamepad             |
|---------------------|-------------------------|--------------------|---------------------|
| Throttle            | **GAS** pedal (hold)    | `W` / `↑`          | R2 / D-pad ↑        |
| Brake               | **BRAKE** pedal (hold)  | `S` / `↓`          | L2 / D-pad ↓        |
| Steer               | Steering strip          | `A`/`D` or `← / →` | D-pad ← / →         |
| Horn                | Horn button             | `H`                | A / Cross           |
| Gear cycle (D→R→N)  | Gear selector           | `F` / `N` / `R`    | B / Circle          |
| Handbrake           | &mdash;                 | `Space`            | &mdash;             |
| Pause               | Pause chip (top right)  | &mdash;            | &mdash;             |

### Folder structure

```
bus_simulator/
├─ README.md
├─ preview/
│  └─ index.html            # 3D browser build (Three.js, self-contained)
├─ pubspec.yaml
├─ assets/
│  ├─ images/
│  │  ├─ bus/               bus_side.png, bus_shadow.png
│  │  ├─ environment/       sky, mountains, hills, trees
│  │  ├─ ui/                HUD atlases (optional)
│  │  └─ effects/           smoke, dust particles
│  ├─ audio/
│  │  ├─ sfx/               engine_loop.ogg, brake.ogg, horn.ogg, ...
│  │  └─ music/             optional bgm
│  ├─ fonts/                DigitalDash, Urbanist
│  └─ routes/               route_01.json ...
└─ lib/
   ├─ main.dart                    # app entry, boots SplashScreen
   ├─ core/
   │  ├─ app_theme.dart            # shared colours / text styles
   │  └─ game_config.dart          # all tunable magic numbers
   ├─ state/
   │  ├─ game_state.dart           # GameState + enums
   │  ├─ game_providers.dart       # Riverpod StateNotifier
   │  └─ input_state.dart          # shared InputState
   ├─ screens/
   │  ├─ splash_screen.dart
   │  ├─ main_menu_screen.dart
   │  ├─ game_screen.dart
   │  └─ route_editor_screen.dart
   ├─ game/
   │  └─ bus_simulator_game.dart   # Forge2DGame subclass + fixed-step loop
   ├─ components/
   │  ├─ bus/                      # physics + visuals
   │  ├─ route/                    # roads, stops, signs, obstacles
   │  ├─ effects/                  # parallax, particles
   │  └─ ui/                       # Flame overlays (Flutter widgets)
   ├─ input/
   │  ├─ keyboard_input.dart
   │  ├─ gamepad_input.dart
   │  └─ touch_controls.dart
   ├─ audio/
   │  └─ audio_manager.dart
   └─ utils/
      └─ math_utils.dart
```

### Architecture at a glance

```
┌──────────── Flutter widgets (HUD / menus) ────────────┐
│  Dashboard  Pause  GameOver  TouchControls            │
│           ▲                             │             │
│           │ Riverpod (gameStateProvider)│             │
│           │                             ▼             │
├──────────── Flame canvas (BusSimulatorGame) ──────────┤
│  Forge2DWorld                                         │
│    ├─ RouteManager                                    │
│    │    ├─ RoadSegment  (static bodies + visuals)     │
│    │    ├─ StopMarker   (sensor fixtures)             │
│    │    ├─ Obstacle     (dynamic / static bodies)     │
│    │    └─ TrafficSign  (purely visual)               │
│    └─ Bus                                             │
│         └─ BusController (forces, torque, grip)       │
│  Camera follows Bus; ParallaxEnvironment fakes depth  │
├───────────── AudioManager + Haptics ──────────────────┤
└───────────── InputState (shared by touch/kbd/pad) ────┘
```

**Why Riverpod?** The Flame world and the Flutter HUD are two different
widget trees. A shared `StateNotifier` is the cleanest way to keep them in
sync without threading callbacks everywhere.

**Why Forge2D?** Writing your own tire model is fun for an evening and
painful for a year. Box2D (via Forge2D) gives us momentum, collisions,
sleep-state optimisation, and a contact-listener pipeline for free.

### Implementation phases

#### Phase 1 &mdash; Bootable loop

1. `flutter create bus_simulator` &rarr; drop this `lib/`, `assets/`, and
   `pubspec.yaml` in place.
2. `flutter pub get`.
3. `flutter run`. The game should boot with the parallax fallback (no
   assets needed yet) and let you drive a yellow rectangle bus around a
   procedural road.

#### Phase 2 &mdash; Art + audio pass

1. Drop real sprites into `assets/images/bus/`. The vector fallback
   automatically turns off.
2. Add parallax layers in `assets/images/environment/`.
3. Record or license short `.ogg` files for each entry in
   `AudioManager.preload()`. Keep the engine loop under 2 s and perfectly
   loopable.
4. Tune `GameConfig` until the bus *feels* right.

#### Phase 3 &mdash; Route authoring

1. Edit `assets/routes/route_01.json`: path points, stops, signs,
   obstacles.
2. Add more route files and a route picker overlay.
3. Optionally wire waypoint-based traffic AI.

#### Phase 4 &mdash; Polish (already scaffolded)

* Splash + main menu, route editor (tap-to-place with JSON export),
  particle FX (`BusParticleEmitter` &mdash; exhaust, brake dust, speed
  lines), gamepad (`GamepadInputComponent`).

Still to do for a shippable v1: high scores via `shared_preferences`,
screen shake via `flame_noise`, analytics hook-up, route-editor save/load,
true analog stick support via `gamepads`.

### Performance notes (native build)

* **Fixed-step physics** with `maxSubSteps = 5` prevents spiral-of-death on
  slow devices.
* **Fallback renderers** (vector bus, flat-gradient sky) keep FPS up while
  asset loading isn't blocking the main thread.
* **Riverpod telemetry gate** &mdash; `updateTelemetry` bails early when
  the delta is sub-perceptual, so the HUD doesn't rebuild 60&times; per
  second at a stand-still.
* **Parallax velocity** is scaled by `speedKmh / maxSpeed`, so layers stop
  repainting when the bus is stationary.
* **No per-frame allocations** inside `BusController.step`.
* **Audio** uses `ReleaseMode.loop` + `PlayerMode.lowLatency` so there's no
  restart gap between frames.

### Testing

```bash
flutter test
```

Unit tests live in `test/`. `bus_controller_test.dart` exercises the pure
controller logic in isolation (no Flame, no widgets). For end-to-end
snapshots, wrap `BusSimulatorGame` in a
`testWidgets(GameWidget<BusSimulatorGame>(...))` and pump frames.

---

## Extending

| I want to&hellip;                           | Touch&hellip;                                                          |
|---------------------------------------------|------------------------------------------------------------------------|
| Add a new vehicle                           | `components/bus/bus.dart` &rarr; parameterise body dims via `GameConfig` |
| Add a second player / AI bus                | Mirror `Bus` into `AiBus` reading a path follower instead of input     |
| Add weather / day-night (native)            | `components/effects/` + a colour-overlay component on the camera       |
| Add weather / day-night (3D web)            | Extend `applyTimeOfDay()` in `preview/index.html`                      |
| Add missions / score tiers                  | Extend `GameState` with a `Mission` field, read in `RouteManager`      |
| Support gamepad                             | `GamepadInputComponent` writes into `inputStateProvider`               |
| Save progress                               | `GameStateController.endRun` &rarr; `shared_preferences`               |
| Swap to a tile-based map                    | Replace `RoadSegment` with a `TiledComponent`                          |
| Add a new city prop (3D web)                | New `InstancedMesh` in `buildCity()` inside `preview/index.html`       |

---

## Roadmap

- [ ] Save high scores (native: `shared_preferences`, web: `localStorage`)
- [ ] Day/night cycle animation (interpolate `uMode` over in-game time)
- [ ] Weather shader (rain droplets, wet-road reflection in 3D web build)
- [ ] Multiple selectable bus liveries
- [ ] Route editor saved routes in the 3D web build via `localStorage`
- [ ] Procedural traffic AI sharing the same `InstancedMesh` pool

---

## License

MIT &mdash; do whatever you want, just don't sue.

## Credits

* **Three.js** &mdash; [threejs.org](https://threejs.org/)
* **Flame** + **Forge2D** &mdash; [flame-engine.org](https://flame-engine.org/)
* **Barlow Condensed** + **Inter** fonts via Google Fonts
* Design language heavily inspired by the visual vocabulary of arcade
  bus-sim marketing pages (yellow/black, dashboard-as-hero).
