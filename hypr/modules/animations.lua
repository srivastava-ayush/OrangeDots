return function(settings)

    -----------------------------------------------------------------------
    -- BEZIER CURVES
    -----------------------------------------------------------------------

    hl.curve("macOut", {
        type = "bezier",
        points = { { 0.32, 0.72 }, { 0.00, 1.00 } },
    })

  
    hl.curve("macEase", {
        type = "bezier",
        points = { { 0.25, 0.10 }, { 0.25, 1.00 } },
    })


    hl.curve("macIn", {
        type = "bezier",
        points = { { 0.42, 0.00 }, { 1.00, 1.00 } },
    })


    hl.curve("macLinear", {
        type = "bezier",
        points = { { 0.00, 0.00 }, { 1.00, 1.00 } },
    })

    -----------------------------------------------------------------------
    -- ANIMATIONS  (speed in 100ms units: higher = slower)
    -----------------------------------------------------------------------

    -- Workspaces: full-width slide like Spaces
    hl.animation({ leaf = "workspacesIn",  enabled = true, speed = 4.5, bezier = "macOut", style = "slidevert" })
    hl.animation({ leaf = "workspacesOut", enabled = true, speed = 4.5, bezier = "macOut", style = "slidevert" })

    -- Windows: open scales up from ~90%, close shrinks to ~95%
    hl.animation({ leaf = "windowsIn",   enabled = true, speed = 3.5, bezier = "macOut", style = "popin 0%" })
    hl.animation({ leaf = "windowsOut",  enabled = true, speed = 2.0, bezier = "macIn",  style = "popin 45%" })
    hl.animation({ leaf = "windowsMove", enabled = true, speed = 3.5, bezier = "macOut" })

    -- Fades
    hl.animation({ leaf = "fadeIn",  enabled = true, speed = 3.0, bezier = "macEase" })
    hl.animation({ leaf = "fadeOut", enabled = true, speed = 2.0, bezier = "macEase" })

    -- Layer surfaces (Quickshell, Waybar, etc.)
    hl.animation({ leaf = "layersIn",  enabled = true, speed = 3.0, bezier = "macOut", style = "slidefade 8%" })
    hl.animation({ leaf = "layersOut", enabled = true, speed = 2.0, bezier = "macIn",  style = "slidefade 8%" })

    -- Border
    hl.animation({ leaf = "border", enabled = true, speed = 3.0, bezier = "macLinear" })

    -- Special workspace / scratchpad
    hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 4.0, bezier = "macOut", style = "slidefadevert 10%" })

end