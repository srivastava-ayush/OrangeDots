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
| `emphasized` | 2 segments: (0.05, 0) (0.1333, 0.06) (0.1667, 0.4) → (0.2083, 0.82) (0.25, 1) (1, 1) | 3 |
| `emphasizedAccel` | (0.3, 0) (0.8, 0.15) (1, 1) | 2 |
| `emphasizedDecel` | (0.05, 0.7) (0.1, 1) (1, 1) | 4 |
| `standard` | (0.2, 0) (0, 1) (1, 1) | 4 |
| `standardAccel` | (0.3, 0) (1, 1) (1, 1) | 11 |
| `standardDecel` | (0, 0) (0, 1) (1, 1) | 26 |
| `expressiveFastSpatial` | (0.42, 1.67) (0.21, 0.9) (1, 1) | 6 |
| `expressiveDefaultSpatial` | (0.38, 1.21) (0.22, 1) (1, 1) | 2 |
| `expressiveSlowSpatial` | (0.39, 1.29) (0.35, 0.98) (1, 1) | 2 |
| `expressiveFastEffects` | (0.31, 0.94) (0.34, 1) (1, 1) | 3 |
| `expressiveDefaultEffects` | (0.34, 0.8) (0.34, 1) (1, 1) | 6 |
| `expressiveSlowEffects` | (0.34, 0.88) (0.34, 1) (1, 1) | 3 |

> Counts are direct `Tokens.anim.*` references. Curves reached through the `Anim.*` / `AnchorAnim.*` types are counted in the wrapper table below.

> The expressive-spatial curves **overshoot** (y > 1): `expressiveFastSpatial` peaks at +9.2%, `SlowSpatial` at +1.9%, `DefaultSpatial` at +1.4%. This is what gives the shell its bouncy feel.

### Durations

From `AnimDurationTokens` in the same file. All values are multiplied by a global `durations.scale` (default `1`).

| Token | ms |
|---|---|
| `small` / `normal` / `large` / `extraLarge` | 200 / 400 / 600 / 1000 |
| `expressiveFastSpatial` / `DefaultSpatial` / `SlowSpatial` | 350 / 500 / 650 |
| `expressiveFastEffects` / `DefaultEffects` / `SlowEffects` | 150 / 200 / 300 |

### Wrapper components

These pair a curve with its duration so QML doesn't pick them by hand:

| Component | Base type | Types | Default |
|---|---|---|---|
| `components/Anim.qml` | `NumberAnimation` | 18 (4 standard, 4 emphasized, 3 spatial, 3 effects, 4 asymmetric) | `DefaultSpatial` |
| `components/CAnim.qml` | `ColorAnimation` | `FastEffects` / `DefaultEffects` / `SlowEffects` | `SlowEffects` |
| `components/AnchorAnim.qml` | `AnchorAnimation` | same 18 as `Anim` | `DefaultSpatial` |

Type mapping in `Anim` / `AnchorAnim`:

- `StandardSmall..StandardExtraLarge` → `standard` curve + graded duration (`small`/`normal`/`large`/`extraLarge`)
- `EmphasizedSmall..EmphasizedExtraLarge` → `emphasized` curve + graded duration
- `Fast/Default/SlowSpatial` → `expressive*Spatial` curve + duration
- `Fast/Default/SlowEffects` → `expressive*Effects` curve + duration
- `StandardAccel` / `StandardDecel` → `standardAccel` / `standardDecel`, `durations.small` (200 ms)
- `EmphasizedAccel` / `EmphasizedDecel` → `emphasizedAccel` / `emphasizedDecel`, `durations.small` (200 ms)

The four asymmetric types are for M3's entrance/exit split: entrances decelerate, exits accelerate. Use `*Accel` when a surface is leaving and `*Decel` when it is arriving. `StandardAccel`/`StandardDecel` currently drive the launcher list transitions (`modules/launcher/AppList.qml`).

Explicit type usage today:

| Type | Uses |
|---|---|
| `Anim.DefaultEffects` | 176 |
| `Anim.SlowEffects` | 28 |
| `Anim.FastEffects` | 21 |
| `Anim.FastSpatial` | 17 |
| `Anim.Emphasized` | 15 |
| `CAnim.FastEffects` | 14 |
| `Anim.StandardSmall` | 7 |
| `Anim.StandardLarge` | 5 |
| `Anim.StandardAccel` / `StandardDecel` | 2 / 2 |
| `Anim.StandardExtraLarge` | 2 |
| `Anim.DefaultSpatial` | 1 |

There are 418 `Anim` blocks: 276 pin a type, 107 rely on the default, and 35 set `easing`/`duration` by hand. `CAnim` has 36 blocks (14 `FastEffects`, 22 default) and `AnchorAnim` has 5 (all default).

### Defaults and non-spatial motion

`Anim` still defaults to `DefaultSpatial`, because most `Anim {}` uses are genuinely spatial (`scale`, `implicitHeight`, `x`, `y`, `rotation`). Non-spatial or direct-manipulation properties pin a non-overshooting type explicitly:

- `Anim.FastEffects` — slider fill, scrollbar position, text-field outline, live selection geometry.
- `Anim.DefaultEffects` — radii, progress/graph values, banner height, margins, spacing, opacity.

`CAnim` defaults to `SlowEffects` (300 ms) for palette-driven colour shifts (`StyledRect`, `StyledText`, backgrounds). Interactive state colours — switch/radio/text-field outlines, dialog rows, workspace pills, file selection, password dots — pin `CAnim.FastEffects` (150 ms).

### Conventions when adding motion

1. **Use a wrapper type, not a raw `Easing.*`.** `Anim` / `CAnim` / `AnchorAnim` keep the curve and duration paired and globally tunable.
2. **Only spatial properties may overshoot.** `scale`, `x`/`y`, `width`/`height` and `rotation` can use `DefaultSpatial`/`FastSpatial`. Values that are not positions or sizes — opacity, progress, radii, stroke widths, margins, spacing, selection geometry — must use an `*Effects` type or a `Standard*` type.
3. **Match the direction.** Arriving surfaces use `*Decel`; leaving surfaces use `*Accel` and the shorter `small` duration.
4. **Direct manipulation stays crisp.** Drag, resize and selection use `FastEffects`; if a value is retargeted mid-flight, prefer `SpringAnim` (it preserves velocity).
5. **Continuous data uses `Linear`.** Progress bars, clocks and spinners should not ease; keep the duration in step with the data update interval.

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
| `Easing.OutBack` | 2 | SessionMenuContent (overshoot 0.65), AnimatedLogo (overshoot 1.05) |

`InCubic`, `InQuad` and `OutQuint` are no longer used: exits now go through `standardAccel` and entrances through `standardDecel`.

### Remaining intentional exceptions

These still use raw easings on purpose; don't migrate them mechanically:

- `modules/settings/common/AnimatedLogo.qml` — illustration, not UI (`InOutQuad`, `OutQuad`, `OutCubic`, `OutBack`).
- `modules/desktop/MediaIslandEq.qml` — deterministic synthetic keyframes, not audio (`InOutSine`). The real cava strip (`modules/dashboard/media/EqBars.qml`) already uses `Anim.FastEffects`.
- `modules/background/Wallpaper.qml` — image zoom (`OutCubic`) and crossfade (`InOutCubic`).
- `Clock.hideProgress` and the sidebar tab crossfade — symmetric `InOutCubic`, deliberately mirroring a reverse.
- `SessionMenuContent` (`OutBack`, overshoot 0.65) and `AnimatedLogo` (`OutBack`, overshoot 1.05) — hand-tuned overshoot well below the 10% default.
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

`ayuExit` is the M3 standard-accelerating shape used for dismissals so closes don't decelerate into place. `workspacesOut` uses it at 200 ms.

Hyprland `speed` is deciseconds (1 = 100 ms), so the current durations are:

| Animation | Duration |
|---|---|
| workspacesIn / Out | 350 / 200 ms |
| windowsIn / Out | 320 / 200 ms |
| windowsMove | 320 ms |
| fadeIn / Out | 240 / 200 ms |
| layersIn / Out | 260 / 180 ms |
| border | 320 ms |
| specialWorkspace | 360 ms |

---

## Tuning motion

The highest-leverage knobs are the 12 curves and 10 durations in `tokens.hpp` (or their config overrides). Everything using `Anim` / `CAnim` / `AnchorAnim` and the `Tokens.anim.*` bindings follows automatically.

| Want to change… | Edit |
|---|---|
| Global motion feel | `plugin/src/Caelestia/Config/tokens.hpp` → `AnimCurves` / `AnimDurationTokens` |
| Base curve/duration tokens | `~/.config/caelestia/shell-tokens.json` |
| Motion speed only | `appearance.anim.durations.scale` in `~/.config/caelestia/shell.json` |
| One-off easing in a specific widget | the `easing` / `type` in that QML file |
| Window / workspace motion | `hypr/modules/animations.lua` |
