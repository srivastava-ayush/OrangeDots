
return function(settings)

    -----------------------------------------------------------------------
    -- BEZIER CURVES
    -----------------------------------------------------------------------

    hl.curve("ayuOpen", {
        type = "bezier",
        points = { { 0.22, 1.00 }, { 0.36, 1.00 } },
    })

    hl.curve("ayuClose", {
        type = "bezier",
        points = { { 0.25, 0.00 }, { 0.35, 1.00 } },
    })

    hl.curve("ayuMove", {
        type = "bezier",
        points = { { 0.25, 0.10 }, { 0.25, 1.00 } },
    })

    hl.curve("ayuLinear", {
        type = "bezier",
        points = { { 0.00, 0.00 }, { 1.00, 1.00 } },
    })

    -- Exit curve: accelerates into the end (M3 standard accelerating) so
    -- dismissals feel crisp. ayuClose decelerates, which reads as floaty.
    hl.curve("ayuExit", {
        type = "bezier",
        points = { { 0.30, 0.00 }, { 1.00, 1.00 } },
    })

    -- macOS family: strong ease-out with no overshoot. `macMove` is the
    -- standard spatial curve, `macOpen` the snappier entrance, `macFade` the
    -- near-linear crossfade used for fades and borders.
    hl.curve("macOpen", {
        type = "bezier",
        points = { { 0.16, 1.00 }, { 0.30, 1.00 } },
    })

    hl.curve("macMove", {
        type = "bezier",
        points = { { 0.32, 0.72 }, { 0.00, 1.00 } },
    })

    hl.curve("macFade", {
        type = "bezier",
        points = { { 0.25, 0.10 }, { 0.25, 1.00 } },
    })

    -----------------------------------------------------------------------
    -- ANIMATIONS
    -----------------------------------------------------------------------

    -- Workspaces: a plain vertical slide, no opacity crossfade, 450 ms in /
    -- 250 ms out. `slidevert` (not `slidefadevert`) so switching workspaces
    -- does not flash every window through a fade.
    hl.animation({ leaf = "workspacesIn",  enabled = true, speed = 4.5, bezier = "macMove", style = "slidevert" })
    hl.animation({ leaf = "workspacesOut", enabled = true, speed = 2.5, bezier = "ayuExit", style = "slidevert" })

    -- Windows: kept on the original ayu entrance/exit by choice: a deliberate
    -- big pop on open (from 10% of the window size) and a shrink to 60% on
    -- close. Workspaces, layers, fades and the border still follow the macOS
    -- set below.
    hl.animation({
        leaf = "windowsIn",
        enabled = true,
        speed = 3.2,
        bezier = "ayuOpen",
        style = "popin 10%"
    })

    hl.animation({
        leaf = "windowsOut",
        enabled = true,
        speed = 2.0,
        bezier = "ayuClose",
        style = "popin 60%"
    })

    hl.animation({
        leaf = "windowsMove",
        enabled = true,
        speed = 3.6,
        bezier = "macMove"
    })

    -- Window fading
    hl.animation({
        leaf = "fadeIn",
        enabled = true,
        speed = 1.8,
        bezier = "macFade"
    })

    hl.animation({
        leaf = "fadeOut",
        enabled = true,
        speed = 1.4,
        bezier = "macFade"
    })

    -- Layer surfaces (Quickshell, Waybar, etc.)
    hl.animation({
        leaf = "layersIn",
        enabled = true,
        speed = 2.2,
        bezier = "macOpen",
        style = "popin 95%"
    })

    hl.animation({
        leaf = "layersOut",
        enabled = true,
        speed = 1.5,
        bezier = "ayuExit",
        style = "popin 95%"
    })

    -- Border
    hl.animation({
        leaf = "border",
        enabled = true,
        speed = 2.0,
        bezier = "macFade"
    })

    -- Special workspace / scratchpad. The generic leaf would override the
    -- directional ones, so it is disabled and In/Out are set explicitly.
    hl.animation({ leaf = "specialWorkspace", enabled = false, bezier = "ayuOpen" })

    hl.animation({
        leaf = "specialWorkspaceIn",
        enabled = true,
        speed = 3.6,
        bezier = "macMove",
        style = "slidefadevert"
    })

    hl.animation({
        leaf = "specialWorkspaceOut",
        enabled = true,
        speed = 2.0,
        bezier = "ayuExit",
        style = "slidefadevert"
    })

    -----------------------------------------------------------------------

end
