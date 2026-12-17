return function(settings)
    ---- MONITORS ----
    ------------------

    hl.monitor({
        output   = "eDP-1",
        mode     = "1920x1080@144",
        position = "auto",
        scale    = "1",
    })

    for _, ws in ipairs({ 1, 2, 3, 4, 10 }) do
        hl.workspace_rule({ workspace = tostring(ws), monitor = "eDP-1", persistent = true })
    end
end
