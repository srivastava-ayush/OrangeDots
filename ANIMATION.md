# Animation curves

Reference for every motion curve used in OrangeShell (`quickshell/caelestia`) and the Hyprland compositor. Shell motion is split into three layers, with compositor motion covered separately:

1. **Design-token curves** — the Material 3 system, defined once in C++ and exposed as `Tokens.anim.*`.
2. **Hardcoded Qt easing types** — direct `Easing.*` values in QML where the token system isn't used.
3. **Custom splines** — hand-built béziers for the indeterminate progress indicators.
4. **Compositor curves** — the Hyprland béziers that animate windows and workspaces.

---

## 1. Design-token curves — `Tokens.anim.*`

Defined as cubic-bézier control points in `quickshell/caelestia/plugin/src/Caelestia/Config/tokens.hpp` (`AnimCurves`), built into `QEasingCurve::BezierSpline` in `anim.cpp`. They are global config properties, so they can be overridden from `~/.config/caelestia/shell-tokens.json`.

| Token | Cubic-bézier control points | Direct token uses |
|---|---|---|
| `emphasized` | 2 segments: (0.05, 0) (0.1333, 0.06) (0.1667, 0.4) → (0.2083, 0.82) (0.25, 1) (1, 1) | 2 |
| `emphasizedAccel` | (0.3, 0) (0.8, 0.15) (1, 1) | 2 |
| `emphasizedDecel` | (0.05, 0.7) (0.1, 1) (1, 1) | 4 |
| `standard` | (0.2, 0) (0, 1) (1, 1) | 3 |
| `standardAccel` | (0.3, 0) (1, 1) (1, 1) | 2 |
| `standardDecel` | (0, 0) (0, 1) (1, 1) | 2 |
| `expressiveFastSpatial` | (0.25, 1.00) (0.50, 1.00) (1, 1) | 2 |
| `expressiveDefaultSpatial` | (0.32, 0.72) (0.00, 1.00) (1, 1) | 2 |
| `expressiveSlowSpatial` | (0.16, 1.00) (0.30, 1.00) (1, 1) | 2 |
| `bouncySpatial` | (0.34, 1.30) (0.64, 1.00) (1, 1) | 2 |
| `expressiveFastEffects` | (0.31, 0.94) (0.34, 1) (1, 1) | 6 |
| `expressiveDefaultEffects` | (0.34, 0.8) (0.34, 1) (1, 1) | 8 |
| `expressiveSlowEffects` | (0.34, 0.88) (0.34, 1) (1, 1) | 5 |

> Counts are direct `Tokens.anim.*` references. Curves reached through the `Anim.*` / `AnchorAnim.*` types are counted in the wrapper table below.

> The three spatial curves **do not overshoot** (0%): `FastSpatial` is a fast ease-out, `DefaultSpatial` a strong decelerating ease-out, `SlowSpatial` a long ease-out. Overshoot lives only in `bouncySpatial`, which peaks at +3.0% and is used in one place (session menu buttons).

### Durations

From `AnimDurationTokens` in the same file. All values are multiplied by a global `durations.scale` (default `1`).

| Token | ms |
|---|---|
| `small` / `normal` / `large` / `extraLarge` | 200 / 400 / 600 / 1000 |
| `expressiveFastSpatial` / `DefaultSpatial` / `SlowSpatial` | 300 / 450 / 600 |
| `bouncySpatial` / `emphasizedDecelLarge` | 450 / 400 |
| `expressiveFastEffects` / `DefaultEffects` / `SlowEffects` | 150 / 200 / 300 |

### Wrapper components

These pair a curve with its duration so QML doesn't pick them by hand:

| Component | Base type | Types | Default |
|---|---|---|---|
| `components/Anim.qml` | `NumberAnimation` | 20 (4 standard, 4 emphasized, 3 spatial, 3 effects, 4 asymmetric, `BouncySpatial`, `EmphasizedDecelLarge`) | `DefaultSpatial` |
| `components/CAnim.qml` | `ColorAnimation` | `FastEffects` / `DefaultEffects` / `SlowEffects` | `SlowEffects` |
| `components/AnchorAnim.qml` | `AnchorAnimation` | same 20 as `Anim` | `DefaultSpatial` |
| `components/SpringAnim.qml` | `SpringAnimation` | 13 roles | `Surface` |

Type mapping in `Anim` / `AnchorAnim`:

- `StandardSmall..StandardExtraLarge` → `standard` curve + graded duration (`small`/`normal`/`large`/`extraLarge`)
- `EmphasizedSmall..EmphasizedExtraLarge` → `emphasized` curve + graded duration
- `Fast/Default/SlowSpatial` → `expressive*Spatial` curve + duration
- `Fast/Default/SlowEffects` → `expressive*Effects` curve + duration
- `StandardAccel` / `StandardDecel` → `standardAccel` / `standardDecel`, `durations.small` (200 ms)
- `EmphasizedAccel` / `EmphasizedDecel` → `emphasizedAccel` / `emphasizedDecel`, `durations.small` (200 ms)
- `BouncySpatial` → `bouncySpatial` curve + 450 ms (2.99% overshoot)
- `EmphasizedDecelLarge` → `emphasizedDecel` curve + 400 ms, for large arriving panels

The asymmetric types are for the entrance/exit split: entrances decelerate, exits accelerate. Use `*Accel` when a surface is leaving and `*Decel` when it is arriving.

Explicit type usage today:

| Type | Uses |
|---|---|
| `Anim.DefaultEffects` | 185 |
| `Anim.SlowEffects` | 28 |
| `Anim.FastEffects` | 25 |
| `Anim.StandardDecel` | 23 |
| `Anim.Emphasized` | 14 |
| `Anim.FastSpatial` | 11 |
| `Anim.StandardAccel` | 9 |
| `Anim.StandardSmall` | 7 |
| `Anim.StandardLarge` | 6 |
| `Anim.StandardExtraLarge` | 2 |
| `Anim.BouncySpatial` / `EmphasizedDecel` / `DefaultSpatial` | 1 each |

There are 415 `Anim` blocks: 319 pin a type, 92 rely on the default, and 4 keep a hand-set `easing`/`duration` on purpose (the documented exceptions below). `CAnim` has 36 blocks (14 `FastEffects`, 22 default) and `AnchorAnim` has 5 (all default).

### Defaults and non-spatial motion

`Anim` still defaults to `DefaultSpatial`, because most `Anim {}` uses are genuinely spatial (`scale`, `implicitHeight`, `x`, `y`, `rotation`). The default spatial curve is now a non-overshooting ease-out, so hover/list motion stays smooth without bounce. Non-spatial or direct-manipulation properties pin a non-overshooting type explicitly:

- `Anim.FastEffects` — slider fill, scrollbar position, text-field outline, live selection geometry, switch checkmark path points.
- `Anim.DefaultEffects` — radii, progress/graph values, banner height, margins, spacing, opacity, `shapeMorphExpansion`.

`CAnim` defaults to `SlowEffects` (300 ms) for palette-driven colour shifts (`StyledRect`, `StyledText`, backgrounds). Interactive state colours — switch/radio/text-field outlines, dialog rows, workspace pills, file selection, password dots — pin `CAnim.FastEffects` (150 ms).

### Springs — `SpringAnim`

`SpringAnim` holds the named spring presets. Roles: `Surface`, `Anchor`, `Panel`, `PanelClose`, `Snap`, `Launcher`, `LauncherClose`, `Island`, `Dismiss`, `Reveal`, `Card`, `Content`, and `Critical`.

`Critical` is an alias of the `Card` tuning (spring 14.0, damping 1.0) and is used for retargeted values — switch thumb travel, workspace highlights, hover scales, session-menu lift — where an interrupted tween would visibly jump. Measured peak overshoot at `durations.scale = 1` (Qt's fixed 16 ms integrator):

| Role | Peak | Overshoot |
|---|---|---|
| `Launcher` | 1.083 | 8.26% |
| `Reveal` | 1.063 | 6.33% |
| `Island` | 1.047 | 4.65% |
| `Dismiss` | 1.002 | 0.22% |
| `Snap` | 1.000 | 0.01% |
| `Card` / `Critical` | 1.000 | 0.00% |
| `Surface`, `Anchor`, `Panel`, `PanelClose`, `LauncherClose`, `Content` | 1.000 | 0.00% |

At `scale = 4` overshoot rises slightly (Island 6.5%, Reveal 8.4%, Launcher 9.8%). The `0.5` floor is a stability limit: below it the stiffest roles diverge in Qt's explicit integrator.

The popout-only roles were later stiffened so menu-to-menu switches track the hover pill instead of lagging: `Surface` 6.0/0.60, `Anchor` and `Panel` 6.0/0.62, `PanelClose` 8.0/0.75. They stay at 0% overshoot and settle to within 1% in ~384–400 ms (previously 400–624 ms). `statusHoverDelay` in `PopoutWrapper` is 60 ms, just above the pill's release grace.

### Reduced motion

`Config.appearance.anim.reducedMotion` (default `false`) is a shell-only switch:

- `Anim` / `AnchorAnim`: every spatial type substitutes its matching effects curve and duration (`FastSpatial → FastEffects`, `DefaultSpatial → DefaultEffects`, `SlowSpatial → SlowEffects`, `BouncySpatial → DefaultEffects`).
- `SpringAnim`: switches to Qt's velocity mode (`spring: 0`, high `velocity`), so the value lands within the first frame instead of travelling. Springs have no tween to shorten, and `enabled` belongs to `Behavior`, not to the animation.

Hyprland motion is independent; there is no compositor reduced-motion toggle in this pass.

### Conventions when adding motion

1. **Use a wrapper type, not a raw `Easing.*`.** `Anim` / `CAnim` / `AnchorAnim` keep the curve and duration paired and globally tunable.
2. **Only spatial properties may use spatial types.** `scale`, `x`/`y`, `width`/`height` and `rotation` can use `DefaultSpatial`/`FastSpatial`. Values that are not positions or sizes — opacity, progress, radii, stroke widths, margins, spacing, selection geometry — must use an `*Effects` type or a `Standard*` type.
3. **Match the direction.** Arriving surfaces use `*Decel`; leaving surfaces use `*Accel` and the shorter `small` duration.
4. **Direct manipulation stays crisp.** Drag, resize and selection use `FastEffects`; if a value is retargeted mid-flight, prefer `SpringAnim` (it preserves velocity).
5. **Continuous data uses `Linear`.** Progress bars, clocks and spinners should not ease; keep the duration in step with the data update interval.
6. **Bounce is opt-in.** Only `BouncySpatial` overshoots, and only the session menu uses it. Do not add overshoot to `DefaultSpatial` or `FastSpatial`.

---

## 2. Hardcoded Qt easing types in QML

Used directly as `easing.type: Easing.X` where the token system isn't used.

| Curve | Count | Notable places |
|---|---|---|
| `Easing.InOutQuad` | 22 | `modules/settings/common/AnimatedLogo.qml` (the whole logo animation) |
| `Easing.Linear` | 8 | progress bars/sliders, CircularProgress, LoadingIndicator, CoverArt, NetworkCard, StateMessage |
| `Easing.OutQuad` | 4 | AnimatedLogo |
| `Easing.OutCubic` | 4 | AnimatedLogo, `modules/background/Wallpaper.qml` (image zoom) |
| `Easing.InOutSine` | 4 | `modules/desktop/MediaIslandEq.qml` (deterministic EQ keyframes) |
| `Easing.InOutCubic` | 3 | SidebarWrapper (tab crossfade), Clock, Wallpaper |
| `Easing.OutBack` | 1 | AnimatedLogo (overshoot 1.05) |

`InCubic`, `InQuad`, `OutQuint` and the session-menu `OutBack` are no longer used: exits go through `standardAccel` and entrances through `standardDecel`, and the session menu now uses `BouncySpatial`.

### Remaining intentional exceptions

These still use raw easings or hand-set timing on purpose; don't migrate them mechanically:

- `modules/settings/common/AnimatedLogo.qml` — illustration, not UI (`InOutQuad`, `OutQuad`, `OutCubic`, `OutBack`).
- `modules/desktop/MediaIslandEq.qml` — deterministic synthetic keyframes, not audio (`InOutSine`). The real cava strip (`modules/dashboard/media/EqBars.qml`) already uses `Anim.FastEffects`.
- `modules/background/Wallpaper.qml` — image zoom (`OutCubic`) and crossfade (`InOutCubic`).
- `Clock.hideProgress` and the sidebar tab crossfade (`SidebarWrapper.transitionProgress`) — symmetric `InOutCubic`, deliberately mirroring a reverse.
- `FilledSlider` and `BluetoothStatus` — hand-set accel/decel durations for looping or half-length sequences.

---

## 3. Custom splines for indeterminate indicators (C++)

- **Linear indeterminate progress** — `plugin/src/Caelestia/Internal/linearindicatormanager.cpp`, four bézier segments matching the Android reference:
  (0.2, 0)(0.8, 1), (0.4, 0)(1, 1), (0, 0)(0.65, 1), (0.1, 0)(0.45, 1) → end (1, 1).
- **Circular indeterminate progress** — `circularindicatormanager.cpp`: classic Material "fast out slow in" (0.4, 0)(0.2, 1)(1, 1).

---

## 4. Compositor curves (Hyprland, not the shell)

Defined in `hypr/modules/animations.lua` and used by window/workspace animations:

| Curve | Control points |
|---|---|
| `ayuOpen` | (0.22, 1.00)(0.36, 1.00) |
| `ayuClose` | (0.25, 0.00)(0.35, 1.00) |
| `ayuMove` | (0.25, 0.10)(0.25, 1.00) |
| `ayuExit` | (0.30, 0.00)(1.00, 1.00) |
| `ayuLinear` | (0.00, 0.00)(1.00, 1.00) |
| `macOpen` | (0.16, 1.00)(0.30, 1.00) |
| `macMove` | (0.32, 0.72)(0.00, 1.00) |
| `macFade` | (0.25, 0.10)(0.25, 1.00) |

`macOpen` is a snappy ease-out for entrances, `macMove` the standard non-overshooting spatial curve, and `macFade` a near-linear crossfade for fades and borders. `ayuExit` is the M3 standard-accelerating shape used for dismissals so closes don't decelerate into place. `ayuOpen`/`ayuClose` are back on window open/close by choice — that pair gives a much bigger pop than the macOS curves.

Hyprland `speed` is deciseconds (1 = 100 ms), so the current durations are:

| Animation | Curve | Duration | Style |
|---|---|---|---|
| workspacesIn / Out | `macMove` / `ayuExit` | 450 / 250 ms | `slidefadevert` |
| windowsIn / Out | `ayuOpen` / `ayuClose` | 320 / 200 ms | `popin 10%` / `popin 60%` |
| windowsMove | `macMove` | 360 ms | — |
| fadeIn / Out | `macFade` / `macFade` | 180 / 140 ms | — |
| layersIn / Out | `macOpen` / `ayuExit` | 220 / 150 ms | `popin 95%` |
| border | `macFade` | 200 ms | — |
| specialWorkspaceIn / Out | `macMove` / `ayuExit` | 360 / 200 ms | `slidefadevert` |

The generic `specialWorkspace` leaf is disabled so the directional `specialWorkspaceIn`/`specialWorkspaceOut` values are the ones that apply. Bezier curves are used throughout; Hyprland 0.57 also supports spring curves, but they are intentionally not used yet.

---

## Tuning motion

The highest-leverage knobs are the 13 curves and 12 durations in `tokens.hpp` (or their config overrides). Everything using `Anim` / `CAnim` / `AnchorAnim` and the `Tokens.anim.*` bindings follows automatically.

| Want to change… | Edit |
|---|---|
| Global motion feel | `plugin/src/Caelestia/Config/tokens.hpp` → `AnimCurves` / `AnimDurationTokens` |
| Base curve/duration tokens | `~/.config/caelestia/shell-tokens.json` |
| Motion speed only | `appearance.anim.durations.scale` in `~/.config/caelestia/shell.json` |
| Reduced motion | `appearance.anim.reducedMotion` in the same file |
| One-off easing in a specific widget | the `easing` / `type` in that QML file |
| Window / workspace motion | `hypr/modules/animations.lua` |

## Manual verification checklist

After changing motion, run `hyprctl reload` before judging the compositor, then check:

1. Open and close a taskbar popout — it should scale from ~0.94 and fade from its anchor, with no vertical lift, and its content should pull into focus from a slight blur. Sweeping across status icons should feel like one continuous defocus/refocus.
2. Interrupt the sidebar while it is closing and reopen it — the spring should reverse without a jump.
3. Drag a slider — the fill should track directly; only the release/knob should ease.
4. Rapid-switch workspaces 1–5 — entrance 450 ms, exit 250 ms, no visible snap.
5. Toggle `appearance.anim.reducedMotion` — spatial travel and bounce should disappear while opacity fades remain.
6. Set `appearance.anim.durations.scale = 4` — the shape (including overshoot) should stay the same, only slower; `Card`/`Critical` springs must not oscillate.
7. Open the session menu — buttons fade in and scale with a small (~3%) bounce; hover lift should not jump.
8. Open and close the launcher and dashboard — scale-up entrance, faster accelerating exit.
