return function(settings)

    hl.config({
        dwindle = {
            preserve_split = true,
        },
    })

 
    hl.config({
        master = {
            new_status = "master",
        },
    })

    hl.config({
        scrolling = {
            fullscreen_on_one_column = true,
            explicit_column_widths   = "0.33,0.5,0.67,1",
            -- Center the focused column instead of just fitting it on screen.
            focus_fit_method         = 1, 

            -- Require full visibility before soft focus (hover) moves the tape,
            -- so hovering a visible window doesn't trigger recentering.
            follow_min_visible       = 1.0,
        },
    })

    for _, ws in ipairs({ "1", "2", "3" }) do
        hl.workspace_rule({ workspace = ws, layout = "scrolling" })
    end

end
