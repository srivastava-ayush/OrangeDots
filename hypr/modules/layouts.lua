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
            fullscreen_on_one_column = false, 
            column_width             = 0.5,
            explicit_column_widths   = "0.33,0.5,0.67,1",
            direction                = "right",
            focus_fit_method         = 1,
            follow_focus             = 1,
            follow_min_visible       = 1.0,
            wrap_focus               = true,
            wrap_swapcol             = true,
        },
    })

    for _, ws in ipairs({ "1", "2", "3" }) do
        hl.workspace_rule({ workspace = ws, layout = "scrolling" })
    end

end
