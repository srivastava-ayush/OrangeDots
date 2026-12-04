# OrangeShell — Animation & Design Philosophy

This document describes how motion works in **OrangeShell**, the vendored
Caelestia fork under `quickshell/caelestia/`, and the design ideas behind it.
It also covers the Hyprland-side compositor animations that share the same
visual language.

Everything below was read from the files in this checkout, not inferred from
setup notes. Where older audit documents disagree with the source, the source
wins — see [Verification note](#verification-note) at the end.

When handing this file to an agent for implementation work, point it at
[Building a new component](#building-a-new-component): that section is the
contract for deriving a new component's look and motion from what is documented
here.

## Contents

- [Two layers of motion](#two-layers-of-motion)
- [Layer 1: Hyprland compositor motion](#layer-1-hyprland-compositor-motion)
- [Layer 2: the shell's token system](#layer-2-the-shells-token-system)
- [Animation primitives in QML](#animation-primitives-in-qml)
- [Signature motion patterns](#signature-motion-patterns)
- [Design philosophy](#design-philosophy)
- [Standardization status](#standardization-status)
- [Building a new component](#building-a-new-component)
- [Where to change things](#where-to-change-things)
- [Validation](#validation)
- [Verification note](#verification-note)

## Two layers of motion

Motion is split by responsibility, and the two layers deliberately use
different vocabularies:

| Layer | Lives in | Animates | Vocabulary |
|---|---|---|---|
| **Compositor** | `hypr/modules/animations.lua` | Workspaces, windows, layers, borders, scratchpads | Named `ayu*`/`mac*` cubic-béziers + Hyprland `speed`/`style` |
| **Shell UI** | `quickshell/caelestia/` (C++ tokens + QML components) | Panels, popouts, cards, lock screen, wallpaper strip, colours | Semantic curve/duration tokens (`standard`, `emphasized`, `expressive*`, `bouncySpatial`, `emphasizedDecelLarge`) |

The compositor layer describes *objects arriving and leaving the screen*. The
shell layer describes *state changes inside a continuously present surface*.
Keeping them separate lets each use the tool that fits: Hyprland's declarative
animation leaves, and Qt's property animations/springs driven by shared tokens.

Both layers share the same high-level intent: directional, quick-to-settle
motion that communicates cause and effect without drawing attention to itself.
Game mode removes the compositor layer entirely — `services/GameMode.qml`
sets `animations:enabled` to `0` along with blur, shadows, gaps, rounding and
tearing — but the shell's own token-driven transitions remain.

## Layer 1: Hyprland compositor motion

Source: [`hypr/modules/animations.lua`](hypr/modules/animations.lua).
The config is Lua (`hl.curve`, `hl.animation`), not classic `.conf` syntax.

### Curve families

Motion uses two named families. `mac*` are the non-overshooting spatial curves
introduced with the macOS pass; `ayu*` are the older names, still declared so
tests and saved overrides keep resolving. `ayuOpen`/`ayuClose` remain in
active use for window open/close (kept by choice), `ayuExit` drives every other
exit, and `ayuMove`/`ayuLinear` are declared only.

| Curve | Control points `(c1, c2)` | Character |
|---|---|---|
| `macOpen` | `(0.16, 1.00)`, `(0.30, 1.00)` | Snappy ease-out for anything entering. |
| `macMove` | `(0.32, 0.72)`, `(0.00, 1.00)` | Standard spatial curve: strong deceleration, no overshoot. |
| `macFade` | `(0.25, 0.10)`, `(0.25, 1.00)` | Near-linear crossfade for fades and the border. |
| `ayuExit` | `(0.30, 0.00)`, `(1.00, 1.00)` | Accelerating exit: dismissals leave quickly instead of settling. |
| `ayuOpen` | `(0.22, 1.00)`, `(0.36, 1.00)` | Window entrance: open pop-in, referenced by `windowsIn`. |
| `ayuClose` | `(0.25, 0.00)`, `(0.35, 1.00)` | Window exit: referenced by `windowsOut`. |
| `ayuMove` | `(0.25, 0.10)`, `(0.25, 1.00)` | Legacy weighted travel; declared, no active leaf. |
| `ayuLinear` | `(0.00, 0.00)`, `(1.00, 1.00)` | True linear; reserved for a value that must track its target 1:1. |

### Animation leaves

| Leaf | Speed | Curve | Style | Purpose |
|---|---|---|---|---|
| `workspacesIn` / `workspacesOut` | 4.5 / 2.5 | `macMove` / `ayuExit` | `slidevert` | Plain vertical workspace slide; no opacity crossfade. |
| `windowsIn` / `windowsOut` | 3.2 / 2.0 | `ayuOpen` / `ayuClose` | `popin 10%` / `popin 60%` | The original ayu pop: opens from 10% of the window size, closes shrinking to 60%. |
| `windowsMove` | 3.6 | `macMove` | — | Continuous repositioning. |
| `fadeIn` / `fadeOut` | 1.8 / 1.4 | `macFade` | — | Appearing/disappearing content. |
| `layersIn` / `layersOut` | 2.2 / 1.5 | `macOpen` / `ayuExit` | `popin 95%` | Shell/overlay surfaces arriving and leaving. |
| `border` | 2.0 | `macFade` | — | Active-window border colour changes. |
| `specialWorkspaceIn` / `Out` | 3.6 / 2.0 | `macMove` / `ayuExit` | `slidefadevert` | Scratchpad (`special:magic`, `special:misc`). |

`speed` is a duration in deciseconds (100 ms each), so 4.5 is 450 ms. The
generic `specialWorkspace` leaf is disabled so it cannot override the
directional pair.

Two rules hold the table together:

- **Exits get out of the way.** Every `Out` leaf except `windowsOut` uses
  `ayuExit` and a shorter duration than its `In` counterpart (layers 220 → 150
  ms, workspaces 450 → 250 ms). Windows keep their ayu pair: 320 ms in, 200 ms
  out.
- **Entrances differ by surface.** Layers grow from `popin 95%`, a 5%
  macOS-style pop. Windows keep the deliberate ayu pop from 10% of their size —
  the one compositor motion that is a full zoom rather than a nudge.

## Layer 2: the shell's token system

The shell does not scatter raw millisecond values through its QML. Motion is
defined as **design tokens** in C++, exposed to QML as `Tokens.anim`, and then
consumed through a small set of wrapper components.

### Curve tokens

`plugin/src/Caelestia/Config/tokens.hpp` defines `AnimCurves`. Each property
is a flat list of cubic-bezier control values; `anim.cpp` groups them in sixes
(`c1x, c1y, c2x, c2y, endX, endY`), calls `addCubicBezierSegment` on a
`QEasingCurve::BezierSpline`, and rebuilds every curve whenever any control
point changes.

| Token | Default control points | Read as |
|---|---|---|
| `standard` | `0.2,0, 0,1, 1,1` | Neutral, Material-style ease. |
| `standardAccel` / `standardDecel` | `0.3,0, 1,1, 1,1` / `0,0, 0,1, 1,1` | Directional variants. |
| `emphasized` | `0.05,0, 0.133,0.06, 0.167,0.4, 0.208,0.82, 0.25,1, 1,1` | Two-segment, attention-seeking curve. |
| `emphasizedAccel` / `emphasizedDecel` | `0.3,0, 0.8,0.15, 1,1` / `0.05,0.7, 0.1,1, 1,1` | Directional variants. |
| `expressiveFastSpatial` | `0.25,1.00, 0.50,1.00, 1,1` | Fast ease-out object motion. |
| `expressiveDefaultSpatial` | `0.32,0.72, 0.00,1.00, 1,1` | Default object motion: strong deceleration. |
| `expressiveSlowSpatial` | `0.16,1.00, 0.30,1.00, 1,1` | Long, deliberate ease-out. |
| `bouncySpatial` | `0.34,1.30, 0.64,1.00, 1,1` | The only overshooting curve (+3.0%), opt-in. |
| `expressiveFastEffects` | `0.31,0.94, 0.34,1, 1,1` | Smooth, non-bouncy opacity/colour change (fast). |
| `expressiveDefaultEffects` | `0.34,0.8, 0.34,1, 1,1` | Default effects change. |
| `expressiveSlowEffects` | `0.34,0.88, 0.34,1, 1,1` | Deliberate effects change. |

The split between **spatial** and **effects** curves remains the core idea, but
it is no longer a licence to bounce: the three spatial curves are 0% overshoot
ease-outs. Overshoot is now a separate, explicitly named token
(`bouncySpatial`, +3.0%) used in exactly one place. Effects curves stay
monotonic because a bouncing opacity reads as a rendering glitch.

### Duration tokens

`AnimDurationTokens` in the same file defines the base durations (ms):

| Token family | Values |
|---|---|
| Graded | `small` 200, `normal` 400, `large` 600, `extraLarge` 1000 |
| Expressive spatial | `expressiveFastSpatial` 300, `expressiveDefaultSpatial` 450, `expressiveSlowSpatial` 600 |
| Special spatial | `bouncySpatial` 450, `emphasizedDecelLarge` 400 |
| Expressive effects | `expressiveFastEffects` 150, `expressiveDefaultEffects` 200, `expressiveSlowEffects` 300 |

`AppearanceConfig.anim.durations.scale` (default `1`) multiplies each base
value at runtime in `appearanceconfig.cpp`, so one setting slows or speeds every
tween. Springs cannot use a duration, so `SpringAnim` scales their oscillator
instead (stiffness `/ t²`, damping `/ t`), which changes speed without changing
the shape of the bounce. The committed preset
`caelestia/shell-tokens.json` overrides only a size token
(`sizes.bar.innerWidth`), so all animation tokens currently run at their
native defaults. Curves and duration scales are global properties: they are
not part of the per-monitor override set.

### How tokens reach QML

```text
shell-tokens.json / built-in defaults
  → TokenConfig (C++, RootConfig, live JSON reload)
  → AnimCurves + AnimDurationTokens
  → AnimTokens rebuilds QEasingCurve objects / applies scale
  → QML: Tokens.anim.emphasized, Tokens.anim.durations.normal, …
  → Anim / AnchorAnim / CAnim / raw Animators
```

Because the native config watches the JSON files, editing a token takes effect
without a shell restart. The trade-off is that the curve/duration *token names*
are part of the compatibility boundary: renaming them would break both the
QML consumers and saved user overrides.

## Animation primitives in QML

All under `quickshell/caelestia/components/`.

| Component | Wraps | Behaviour |
|---|---|---|
| `Anim.qml` | `NumberAnimation` | Token-driven presets selected by `type` (20 types: 4 graded standard, 4 emphasized, 3 spatial + `BouncySpatial`, 3 effects, 4 asymmetric, `EmphasizedDecelLarge`). `Standard*`/`Emphasized*` map to graded durations (`type % 4` → small/normal/large/extraLarge); emphasized types use the `emphasized` curve, standard types use `standard`. Defaults to `Anim.DefaultSpatial`. With `reducedMotion`, every spatial type substitutes its matching effects curve and duration. |
| `AnchorAnim.qml` | `AnchorAnimation` | Same 20 presets as `Anim`, for properties that are positions rather than sizes. Defaults to `DefaultSpatial`, with the same reduced-motion mapping. |
| `CAnim.qml` | `ColorAnimation` | Colour transitions with `FastEffects` / `DefaultEffects` / `SlowEffects` (150/200/300 ms, non-bouncy). Defaults to `SlowEffects`. |
| `SpringAnim.qml` | `SpringAnimation` | Named spring roles (`Surface`, `Anchor`, `Panel`, `PanelClose`, `Snap`, `Launcher`, `LauncherClose`, `Island`, `Dismiss`, `Reveal`, `Card`, `Content`, `Critical`) instead of per-site `spring`/`damping` numbers. `Critical` aliases `Card` for retargeted values. `epsilon` stays at the call site because it is in the animated property's units. Time constant follows `anim.durations.scale`; `reducedMotion` switches to velocity mode so the value lands in the first frame. |
| `AnimLoader.qml` | `Loader` | Cross-fade lifecycle: fade out with `FastEffects`, swap `sourceComponent`, fade in with `DefaultEffects`. Loading is asynchronous. |

A typical usage is a `Behavior` on a property — e.g. `Behavior on
fsTransitionProg { Anim {} }`, `Behavior on surfaceColour { CAnim {} }` in
`modules/desktop/DesktopWindow.qml`. This keeps animation declarative: QML
states *what* value should become, and the token decides *how* it gets there.

## Signature motion patterns

These are the concrete techniques that give the shell its feel.

### 1. One surface, retargetable springs

Popouts, panels, the media island and wallpaper tiles use a retargetable spring
rather than a fixed-duration tween, because the target can change mid-flight.
Each one names a role in `components/SpringAnim.qml` instead of carrying its own
numbers:

- **Popout surface and anchor** (`modules/taskbar/popouts/PopoutWrapper.qml`,
  `PopoutAnchor.qml`): `Behavior on implicitWidth`/`implicitHeight` uses
  `SpringAnim.Surface` (6.0 / 0.60) and the anchor's `offsetScale`/`x`/`y` use
  `SpringAnim.Anchor` (6.0 / 0.62), with `epsilon: 1` for pixels and `0.005`
  for the normalized anchor scale. Sweeping across status icons retargets the
  springs instead of restarting an animation, so panel and anchor flow from one
  menu to the next. The pair was stiffened from 3.2/0.48 so a menu switch keeps
  up with the 60 ms hover dwell instead of trailing the hover pill.
- **Scale-from-anchor popins.** Popouts, launcher, dashboard, session menu and
  emoji picker all render their surface at `0.94 + 0.06 * stage` with
  `transformOrigin` pinned to the owning icon or card centre. A menu now grows
  out of its taskbar icon rather than sliding in from above. Opening and closing
  are separate roles switched *before* retargeting: `Panel` (6.0 / 0.62) →
  `PanelClose` (8.0 / 0.75), `Launcher` (2.2 / 0.22) → `LauncherClose`
  (5.4 / 0.50), `Reveal` → `Dismiss` on the dashboard. Status-menu content also
  gets a focus pull: while a card is in flight its inner layer is blurred
  (up to ~9 px, `blurMax 20 × blur 0.45`) and sharpens as the stage lands, so a
  switch reads as one defocus/refocus. The effect layer only exists
  mid-transition, never at rest.
- **Media island** (`modules/desktop/MediaIsland.qml`): `role:
  SpringAnim.Island` (3.4 / 0.30) opening, `SpringAnim.Dismiss` (4.0 / 0.40)
  closing, `epsilon: 0.002`. Crucially, **one** `revealProgress` value owns the
  whole reveal. Content stage and per-child stagger are *derived* remaps of that
  number. Reversing mid-flight keeps every child exactly where it was instead of
  jumping. The role is switched *before* retargeting, because changing tuning
  and target in the same update makes the first close frame snap.
- **Wallpaper cards** (`modules/wallpaperswitcher/WallpaperSwitcherItem.qml`):
  `role: SpringAnim.Card` (14 / 1.0) for the card morph and its gap
  compensation. This is stiffer and deliberately non-bouncy: a card change is an
  immediate response to a selection, and an overshoot here would make the row
  wobble. `epsilon: 0.25` on the position spring matches the 1px gap check.
  `SpringAnim.Critical` reuses the same tuning for other retargeted values —
  switch thumbs, workspace highlights, hover scales and the session-menu lift.

### 2. Motion as state, not imperative sequences

`modules/lockscreen/LockView.qml` states the principle directly: one
`progress` value owns entrance, curtain and exit instead of imperative resets
across several animations. `contentProgress` is derived from it; the transition
is a single `Anim.StandardDecel` whose duration switches between
`expressiveSlowSpatial` (entrance) and `expressiveFastSpatial` (unlock) — a
decelerating curve that never overshoots; the lock icon's rotation, scale and
opacity are all pure functions of the progress. On sleep/resume the view can
`settle()` straight to the finished state without replaying its entrance.

The same idea appears in the wallpaper strip: entry offsets live in a
`Translate` transform, so the resting geometry is never touched and reopening
always replays from a clean state.

### 3. Direction and intent

Motion carries information about *where something came from*:

- Compositor `slidevert` for workspaces (no fade), `popin 10%`/`60%` for window
  open/close (`ayuOpen`/`ayuClose`), and `popin 95%` for layers; other
  entrances use `macOpen`/`macMove`, exits `ayuExit`.
- The wallpaper strip's highlighted card drops in from above while its
  neighbours sweep in from their own edge of the strip; the exit runs the same
  motion backwards, rebuilt from the strip's *current* state so a changed
  highlight cannot leave stale animation targets behind.
- Popout hover uses a 60 ms dwell — just above the hover pill's 60 ms release
  grace — and a 180 ms close bridge. A quick sweep across status icons resets
  the intent rather than flashing menus; keeping the old surface alive until the
  new target is deliberate avoids a flicker.

### 4. Restraint, with room for one flourish

Everyday motion avoids bounce: the spatial curves are 0% overshoot, card and
critical springs are critically damped, and transient loaders fade out faster
than they fade in. Overshoot is opt-in and confined to three places: the
`Launcher`, `Island` and `Reveal` entrance springs (8.3%, 4.7% and 6.3% peak),
the session-menu buttons' `BouncySpatial` pop (~3% scale overshoot, the one
deliberate UI flourish), and the Nexus `AnimatedLogo.qml` intro — a 750° spin
with settle steps, `OutBack` overshoot at 1.05, and three stars that fade and
bob in on staggered pauses. The logo is a one-shot brand moment, then the stars
continue as a quiet infinite idle animation. `skipIntroAnimation` collapses it
all to the final frame for repeat visits.

### 5. Continuity through change

- Browsing previews the wallpaper on the live background, but only Enter/Space
  or a click commits the file; closing always drops the preview.
- With `dynamic` schemes, applying a wallpaper locks the preview palette until
  the CLI has written the new scheme, so the old colours never flash back.
- Panels are only instantiated while visible and their reveal progress is
  nonzero; shared services keep state alive across view unloads and shell
  reloads (`PersistentProperties`).
- Thumbnail `sourceSize` is held constant while a card morphs, and smoothing
  stays on during `PathView` motion — both choices prevent re-decoding or
  shimmer that would look like a stutter.
- The taskbar notification shade opens in the toast column's top-right slot.
  Hiding a live toast the moment `notifShade` flips made the hand-off a hard
  cut, so `modules/notifications/banners/BannerWrapper.qml` derives
  `shadeProgress` from the shade's `offsetScale` anchor spring and cross-fades
  the toast (and its shared blob background) out over the incoming menu. The
  wrapper sits above the shade only while that fade runs, so the card is visibly
  exchanged instead of being clipped away — one smooth transition in either
  direction.

## Design philosophy

The motion rules above follow a few consistent beliefs:

1. **Name motion by role, not by number.** `FastEffects`, `DefaultSpatial`,
   `BouncySpatial`, `emphasized`, `macOpen`, `SpringAnim.Card` describe intent.
   A component says what kind of change it is; the shared layer decides the
   timing. This makes the desktop change tempo coherently and gives users one
   supported global control for animation speed (`anim.durations.scale`), which
   scales tween durations and spring time constants alike.
2. **Motion is a projection of state.** Prefer one source value plus derived
   properties over several animations that must be kept in sync. This is what
   makes interruptions, reversals and reload-time settling safe.
3. **Continuity beats spectacle.** Surfaces morph and stretch instead of
   popping between windows; springs retarget instead of restarting; the shell
   is one continuous blob-backed surface with panels attached to its edges.
   Motion explains the change of state rather than decorating it.
4. **Feedback is fast; context is slower.** Effects (opacity, colour, small
   fades) resolve in 150–300 ms. Spatial changes take 300–600 ms. Graded
   standard durations top out at 1000 ms for large transitions. Nothing that
   sits under the user's cursor should feel like it is making them wait.
5. **Physicality without toy-like bounce.** The default is 0% overshoot:
   spatial curves are ease-outs, and `Surface`, `Anchor`, `Panel`,
   `PanelClose`, `Snap`, `LauncherClose`, `Card`, `Content` and `Critical`
   springs never pass their target. Overshoot is an explicit choice reserved for
   the launcher/island/dashboard entrance springs and `BouncySpatial`; it is
   never applied to fades, colour or layout gaps. Every spring is stopped at a
   visible-rest epsilon.
6. **Direction is information.** Enter/exit, highlight movement and hover
   intent all have their own timing and travel so the eye can tell what is
   arriving, leaving, or merely being considered.
7. **The panel is one thing.** Popouts, Nexus, dashboard, launcher, sidebar
   and lock content are panels attached to a shared surface, often expanding
   into the same overlay/morph path rather than opening separate windows.
   Animated geometry is part of that identity.
8. **Performance is part of the design.** Fixed image request sizes during
   morphs, lazy/visibility-gated loaders, rest epsilons, and separation of
   live preview from committed state all exist to keep the motion smooth on a
   real desktop with real services running.
9. **macOS informs motion; Material 3 informs colour.** The shell moved away
   from Material's springy spatial curves: entrances are non-overshooting
   ease-outs with a subtle 6% scale popin, exits accelerate, and panels grow out
   of the element that owns them. The compositor's window open/close is the one
   hold-out — it keeps the original ayu pop — while workspaces, layers, fades
   and the border follow the same macOS logic. Palettes, typography and shape
   still come from the Material 3 scheme loaded at runtime from `scheme.json`.

## Standardization status

Motion is standardized in **structure**, not compressed into one uniform feel:
a launcher, a 12 px status pill and a wallpaper card should not move at the
same rate. So each surface names its motion and the shared layer owns the
numbers.

### What is centralized

| Concern | Single source |
|---|---|
| Curves | `Tokens.anim.*` (`AnimCurves` in `plugin/src/Caelestia/Config/tokens.hpp`) |
| Tween durations | `Tokens.anim.durations.*`, all multiplied by `anim.durations.scale` |
| Springs | `components/SpringAnim.qml` roles: `Surface`, `Anchor`, `Panel`, `PanelClose`, `Snap`, `Launcher`, `LauncherClose`, `Island`, `Dismiss`, `Reveal`, `Card`, `Content`, `Critical` |
| Colour transitions | `CAnim` with `FastEffects` / `DefaultEffects` / `SlowEffects` |
| Compositor curves and leaves | `hypr/modules/animations.lua` |

Rules that now hold across the shell:

- **Springs are named, not hand-tuned per file.** No QML outside
  `SpringAnim.qml` sets `spring` or `damping`; open/close differences are a
  `role` switch applied *before* the target moves, so reversal still keeps the
  spring's velocity. `epsilon` stays local because it is in the animated
  property's units.
- **Bespoke timing is a short, documented list.** The former hand-rolled
  `easing`/`duration` sites were migrated to named types; what remains is a
  small set of deliberate scaled timings (the `SessionMenuContent` stagger,
  `SidebarWrapper` tab crossfade, `KbLayout` popout steps, `FilledSlider`,
  `BluetoothStatus`, `LockView`, `SwitcherWindow`, `WallpaperSwitcherItem`,
  `ExtraIndicator`, `TextFieldBase` and `CircularIndicator`), each keeping a
  token curve while multiplying its duration by a hand-picked factor. These are
  listed under [Deliberate exceptions](#deliberate-exceptions).
- **No imperative spring tuning.** No QML sets `spring`, `damping` or `mass`
  outside `SpringAnim.qml`, and there are no raw `SpringAnimation`,
  `ColorAnimation` or `AnchorAnimation` instances outside their wrappers.
- **One shared `Anim`.** `BannerList.qml` no longer shadows the component with a
  local `NumberAnimation`.
- **One speed control.** `anim.durations.scale` multiplies tween durations and
  also scales spring time constants (stiffness `/ t²`, damping `/ t`), so a
  spring keeps its shape and only changes speed. Identity at 100%. Springs speed
  up to 50% and no further, because Qt's fixed 16 ms integrator becomes unstable
  below that; at a setting of 0 tweens are instant while springs run at their
  fastest stable speed, and `LauncherWrapper` additionally disables its spring
  at 0 so the launcher opens instantly.
- **Reduced motion is one shell switch.** `appearance.anim.reducedMotion`
  substitutes effects curves/durations for spatial types and collapses springs
  to velocity mode, so travel disappears while fades remain. It is shell-only;
  the compositor has no reduced-motion toggle in this pass.
- **Compositor direction convention.** Entrances use `macOpen`/`macMove`, exits
  use `ayuExit` — including `workspacesOut`, so nothing decelerates into place
  on the way out.

### Deliberate exceptions

These are bespoke on purpose, not drift:

| Site | Why |
|---|---|
| `modules/switcher/SwitcherWindow.qml`, Alt+Tab pinned to 140 ms `Anim.StandardDecel` | The window switcher must feel immediate; it keeps its own fast duration instead of the spatial token's length. |
| `modules/settings/common/AnimatedLogo.qml` | One-shot brand intro with an explicit storyboard (spin, settle steps, `OutBack` overshoot, staggered stars). |
| `components/widgets/CoverArt.qml` rotation, `modules/desktop/MediaIslandEq.qml`, `components/controls/LoadingIndicator.qml`, `components/controls/CircularProgress.qml`, `modules/dashboard/media/ClickWheel.qml` | Functional loops: record rotation, audio visualiser, indeterminate progress, 33⅓ RPM platter. The duration *is* the behaviour. |
| `components/controls/TextFieldBase.qml` | Caret travel uses `Anim.FastSpatial` with the 150 ms effects duration so it keeps up with typing instead of taking the spatial token's 300 ms. |
| `modules/taskbar/popouts/TrayMenu.qml`, `component NoAnim` with `duration: 0` | Explicitly disables a stacking transition; zero is the intent. |
| `modules/sessionmenu/SessionMenuContent.qml` | Buttons cascade on a factored stagger and pop with `BouncySpatial` (~3%); entrance/exit still use named standard types. The bounce is the one intentional UI flourish. |
| `EmojiPicker`, `WallpaperSwitcher*`, `Wallpaper` zoom, `SidebarWrapper`, `Clock`, `StateLayer`, `FilledSlider`, `KbLayout`, `LockView`, `BluetoothStatus`, `ExtraIndicator`, `CircularIndicator` | Token durations/easings multiplied by hand-picked factors, or a raw `Easing.*` where an exact curve matters. Motion still follows the global speed setting; only the factor is bespoke. |

### Remaining drift

A scan of all 324 QML files found ~609 animation objects: 415 `Anim`, 36
`CAnim`, 36 `SpringAnim`, 5 `AnchorAnim`, 40 `NumberAnimation`, 47
`SequentialAnimation`, 26 `ParallelAnimation`, one `PropertyAnimation`, and one
each of the raw `SpringAnimation`/`ColorAnimation`/`AnchorAnimation` wrappers.
So the shared primitives cover the overwhelming majority, but **the shell is
not literally 100% uniform**:

- **53 numeric `duration:` literals in 9 files.** Of these, 34 are the
  `AnimatedLogo` storyboard and 9 are `KbLayout`'s 70/100/140/160/180/220 ms
  steps. The other ten are functional or intentional: the four
  `MediaIslandEq` visualiser staggers, `CoverArt` rotation,
  `LoadingIndicator`, `CircularProgress`, the `ClickWheel` platter,
  `SwitcherWindow` (Alt+Tab, deliberately fast) and `TrayMenu`'s `duration: 0`.
- **46 `Easing.*` references in 12 files.** Thirty are inside `AnimatedLogo` and
  four are the `MediaIslandEq` keyframes; the rest are the bespoke interaction
  curves listed under exceptions.
- **Roughly a dozen call sites in 11 files** pin a token `type` but scale its
  `duration` (the exceptions above). They keep the token's curve and only the
  factor is hand-picked.
- **40 raw `NumberAnimation` objects** outside the primitives, almost all in
  `AnimatedLogo` and functional loops.
- Spring values live in QML rather than the C++ token system, so they cannot be
  overridden from `shell-tokens.json` yet; changing them means editing
  `SpringAnim.qml`.

## Building a new component

This is the contract for an agent or person asked to add UI: derive the look and
the motion from the rules above, do not invent new values.

### Look

- **Colour:** `Colours.palette.m3*` for foreground roles (`m3onSurface`,
  `m3onSurfaceVariant`, `m3primary`, `m3outline`, …) and `Colours.tPalette.m3*`
  for translucent surfaces. No hardcoded hex values — palettes come from the
  runtime scheme, so a literal would not follow a theme change.
- **Primitives:** build on `StyledRect`, `StyledClippingRect` and `StyledText`
  under `components/`. They already animate colour through `CAnim`.
- **Space, shape, type:** `Tokens.padding.*`, `Tokens.spacing.*`,
  `Tokens.rounding.*` and `Tokens.font.*` (e.g. `font.body.small`, `font.icon`).
  Monitor-stable panel geometry goes through `Tokens.sizes.*`. These share the
  native config with the animation tokens and reload live from
  `shell-tokens.json`.

### Motion

| What changes | Use |
|---|---|
| Opacity or colour | `Anim.FastEffects` / `DefaultEffects` / `SlowEffects`; colour inside a `Behavior on color` uses `CAnim` (and `StyledRect`/`StyledText` already do) |
| Position or size on a predictable timeline | `Anim.Standard*`, `Emphasized*` or `Fast/Default/SlowSpatial`. Use `*Decel`/`macOpen` when arriving, `*Accel`/`ayuExit` when leaving |
| A panel or menu that should feel attached to its trigger | Scale it `0.94 + 0.06 * stage` with `transformOrigin` on the trigger edge, and drive `stage` with a `SpringAnim` role |
| A surface whose target can change mid-flight | `SpringAnim` with an existing role; add a role only if no current feel fits, and say why |
| A deliberate flourish | `Anim.BouncySpatial` (the only overshooting token), and only where documented |
| Anchors that move with layout | `AnchorAnim` (same type list as `Anim`) |
| Loader content swap | `AnimLoader` |

Rules:

1. No raw `duration:` or `easing.type:` for ordinary UI motion — those belong
   only to the [deliberate exceptions](#deliberate-exceptions).
2. Never declare `type: Anim.X` and then override its `easing`; if a site must
   scale its duration, keep the token curve and list the site under
   [Deliberate exceptions](#deliberate-exceptions).
3. Never set `spring` or `damping` outside `SpringAnim.qml`. For
   direction-specific feel, switch `role` **before** retargeting the value.
4. Keep `epsilon` at the call site: ~0.25–1 for pixel properties, ~0.001–0.005
   for normalized 0..1 properties.
5. Drive related properties from one state value plus derived properties, not
   parallel animations that have to be kept in sync.
6. Do not reimplement the speed setting — `Anim` and `SpringAnim` already honour
   `anim.durations.scale`.
7. Use `Anim`/`AnchorAnim` rather than raw animators so `reducedMotion` is
   honoured automatically; a hand-rolled animation silently ignores it.
8. If a deviation is unavoidable, add it to
   [Deliberate exceptions](#deliberate-exceptions) with a reason rather than
   leaving an unexplained literal.

### Minimal skeleton

```qml
pragma ComponentBehavior: Bound

import QtQuick
import Caelestia.Config
import qs.components
import qs.services

StyledRect {
    id: root

    property real reveal: 0

    color: Colours.tPalette.m3surfaceContainer
    radius: Tokens.rounding.medium
    opacity: root.reveal

    Behavior on reveal {
        Anim { type: Anim.DefaultSpatial }
    }

    // colour is already handled by StyledRect's CAnim behaviour

    StyledText {
        anchors.fill: parent
        anchors.margins: Tokens.padding.medium
        text: qsTr("Example")
    }
}
```

### Acceptance checks

```bash
qmllint <new-file>.qml
python3 scripts/check-layout.py
python3 -m unittest discover -s tests
python3 quickshell/caelestia/tests/integration.py   # needs Wayland/native modules
```

Compositor changes also need `hyprctl reload` and an empty `hyprctl configerrors`;
shell changes need a shell reload. If the new motion cannot be expressed with an
existing `Anim` type or `SpringAnim` role, that is a design decision to discuss,
not a reason to scatter literals.

## Where to change things

| Goal | File |
|---|---|
| Change a compositor curve or window/workspace animation | `hypr/modules/animations.lua` |
| Change compositor rounding, blur, gaps, shadows | `hypr/modules/appearance.lua` |
| Change a default shell easing curve | `AnimCurves` in `quickshell/caelestia/plugin/src/Caelestia/Config/tokens.hpp` |
| Change a default shell duration | `AnimDurationTokens` in the same file |
| Change global motion speed | `appearance.anim.durations.scale` in `~/.config/caelestia/shell.json` |
| Enable reduced motion | `appearance.anim.reducedMotion` in the same file |
| Override tokens without code changes | `caelestia/shell-tokens.json` (first-install preset) or `~/.config/caelestia/shell-tokens.json` (live) |
| Change timing of a generic QML transition | `components/Anim.qml`, `AnchorAnim.qml`, `CAnim.qml`, `AnimLoader.qml` |
| Change how stiff/bouncy a surface spring is | `components/SpringAnim.qml` (the role table) |
| Change a specific panel's motion | The panel wrapper/content or `Behavior` in `modules/<area>/`, choosing an `Anim` type or a `SpringAnim` role |
| Disable compositor effects for games | `quickshell/caelestia/services/GameMode.qml` (driven by the dashboard Game mode card and `orangeos shell gameMode toggle`) |
| Adjust theme palette that colours animated surfaces | `hypr/scheme/current.lua` plus the runtime Material 3 scheme consumed by `services/Colours.qml` |

Remember the compatibility boundary from `docs/STRUCTURE.md`: native
`Caelestia.*` imports, config/state paths, JSON keys, IPC targets and persistent
identities must stay stable. The QML is interpreted, but the native plugin
(including the curve-building code) must be rebuilt after Qt upgrades.

## Validation

```bash
python3 scripts/check-layout.py
python3 -m unittest discover -s tests -v
python3 quickshell/caelestia/tests/integration.py   # requires Wayland/native modules
```

The Lua animation assertions live in `tests/test_hypr_modules.py` and check the
declared `ayu*`/`ayuExit`/`mac*` curve points and every leaf setting directly.

## Verification note

Earlier audit notes (`AUDIT.md`, `REPORT.md`) claim the active config defines
`MacOpen`/`MacClose` curves and that a test expects `ShellPanel` curves. Both
statements are stale, but the config has since grown a lowercase `mac*` family:
`hypr/modules/animations.lua` now defines `ayuOpen`, `ayuClose`, `ayuMove`,
`ayuLinear`, `ayuExit`, `macOpen`, `macMove` and `macFade`. There is no
`MacClose` curve — exits use `ayuExit` — and the tests assert the lower-case
names and exact leaf values listed above. The document follows the current
source.
