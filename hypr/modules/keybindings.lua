return function(settings)
    local terminal = settings.terminal
    local fileManager = settings.fileManager
    local ide = settings.ide
    local browser = settings.browser
    local configHome = settings.configHome
    local hyprScript = settings.hyprScript

    ---------------------
    ---- KEYBINDINGS ----
    ---------------------

    local mainMod = "SUPER"

    -- Overview / shell toggles
    -- hl.bind(mainMod .. " + Escape", hl.plugin.scrolloverview.overview("toggle all"))
    hl.bind(mainMod .. " + Delete", hl.dsp.exec_cmd(hyprScript("toggle-shell.sh")))
    -- Shell toggles use the shell's registered global shortcuts instead of
    -- spawning the orangeos CLI; Python startup added ~200-600ms before the
    -- UI reacted and made quick presses race each other.
    hl.bind(mainMod .. " + L",       hl.dsp.global("caelestia:lock"))
    hl.bind(mainMod .. " + SUPER_L", hl.dsp.global("caelestia:launcher"), { release = true })
    hl.bind(mainMod .. " + D",       hl.dsp.global("caelestia:dashboard"), { repeating = false })
    hl.bind(mainMod .. " + I",       hl.dsp.global("caelestia:rightSidebar"))
    hl.bind(mainMod .. " + U",       hl.dsp.global("caelestia:leftSidebar"))
    hl.bind(mainMod .. " + space",   hl.dsp.global("caelestia:session"), { repeating = false })
    -- Blackout: SUPER+ALT+B turns the panels off (music/network keep running
    -- with the lid closed). Any key press or mouse move wakes them again, and
    -- this chord is the explicit fallback that also clears the blackout state.
    hl.bind(mainMod .. " + ALT + B", hl.dsp.global("caelestia:blackout"))
    -- Game mode: squares off the shell, disables compositor effects and allows
    -- tearing. No repeat so holding the chord cannot rapidly toggle it.
    hl.bind(mainMod .. " + G", hl.dsp.global("caelestia:gameMode"), { repeating = false })

    -- Dashboard: tap SUPER+ALT to toggle it (either Alt key; release-triggered,
    -- same trick as the SUPER+SUPER_L launcher bind so it won't fire after a
    -- chord like SUPER+ALT+2). Held down, ALT acts as a chord mod, so
    -- SUPER+ALT+[1-4] jumps straight to a tab (opens the dashboard if closed).
    -- Tab order follows modules/dashboard/DashboardContent.qml, skipping disabled tabs:
    -- 1=Media 2=Dashboard 3=Performance 4=Phone
    local dashToggle = hl.dsp.global("caelestia:dashboard")
    hl.bind(mainMod .. " + ALT_L", dashToggle, { release = true })
    hl.bind(mainMod .. " + ALT_R", dashToggle, { release = true })

    -- Tap SUPER+SHIFT to toggle the left-side taskbar's Always visible setting.
    local barToggle = hl.dsp.global("caelestia:barPersistent")
    -- Cycle taskbar styles: Unified -> Three notches -> Center notch (saved by the shell).
    hl.bind(mainMod .. " + SHIFT + T", hl.dsp.global("caelestia:barStyle"), { release = true })
    -- Hold SUPER+SHIFT+T, then press O to switch Left <-> Top without cycling style.
    hl.bind(mainMod .. " + SHIFT + T + O", hl.dsp.global("caelestia:barOrientation"))
    hl.bind(mainMod .. " + SHIFT_L", barToggle, { release = true })
    hl.bind(mainMod .. " + SHIFT_R", barToggle, { release = true })

    local dashTabs = {
        { "media", "caelestia:dashboardTabMedia" },
        { "dashboard", "caelestia:dashboardTabDashboard" },
        { "performance", "caelestia:dashboardTabPerformance" },
        { "phone", "caelestia:dashboardTabPhone" },
    }
    for i, tab in ipairs(dashTabs) do
        hl.bind(mainMod .. " + ALT + " .. i, hl.dsp.global(tab[2]), { release = true })
    end

    -- Apps / window management
    --hl.bind(mainMod .. " + Q", hl.dsp.exec_cmd(terminal))
    hl.bind(
        mainMod .. " + Q",
        hl.dsp.exec_cmd(
            terminal .. " " .. string.format("%q", configHome .. "/quickshell/caelestia/assets/wrap_term_launch.sh") .. " " .. os.getenv("SHELL")
        )
    )
    hl.bind(
        mainMod .. " + A",
        hl.dsp.exec_cmd(
            terminal .. " " .. string.format("%q", configHome .. "/quickshell/caelestia/assets/wrap_term_launch.sh") .. " yazi"
        )
    )
    hl.bind(mainMod .. " + E", hl.dsp.exec_cmd(ide))
    hl.bind(mainMod .. " + C", hl.dsp.window.close())
    hl.bind(mainMod .. " + V", hl.dsp.window.float({ action = "toggle" }))
    -- Float the focused window (if it is tiled), then pin/unpin it.
    -- Hyprland can only pin floating windows, so the float step is conditional
    -- to keep the pin state a pure toggle on repeated presses.
    hl.bind(mainMod .. " + P", function()
        local win = hl.get_active_window()
        if not win then return end
        if not win.floating then
            hl.dispatch(hl.dsp.window.float({ action = "toggle" }))
        end
        hl.dispatch(hl.dsp.window.pin())
    end)
    hl.bind(mainMod .. " + F", hl.dsp.layout("colresize +conf"))
    hl.bind(mainMod .. " + SHIFT + F", hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" }))

    local swapDirection = "right"

    hl.bind(
        mainMod .. " + J",
        function()
            hl.dispatch(hl.dsp.window.swap({ direction = swapDirection }))

            if swapDirection == "right" then
                swapDirection = "left"
            else
                swapDirection = "right"
            end
        end
    )
    hl.bind(mainMod .. " + SHIFT + R", hl.dsp.exec_cmd(hyprScript("toggle-refresh-rate.sh")))
    hl.bind(mainMod .. " + W", hl.dsp.exec_cmd(browser))

    -- OrangeShell's MRU window switcher. Compositor shortcuts keep working
    -- while the overlay owns keyboard focus; Alt release commits the selection.
    hl.bind("ALT + TAB", hl.dsp.global("caelestia:switcherNext"))
    hl.bind("ALT + SHIFT + TAB", hl.dsp.global("caelestia:switcherPrevious"))
    hl.bind("ALT_L", hl.dsp.global("caelestia:switcherAccept"), { release = true, ignore_mods = true, non_consuming = true })
    hl.bind("ALT_R", hl.dsp.global("caelestia:switcherAccept"), { release = true, ignore_mods = true, non_consuming = true })

    -- Move focus with mainMod + arrow keys (hold to repeat)
    hl.bind(mainMod .. " + left",  hl.dsp.focus({ direction = "left" }),  { repeating = true })
    hl.bind(mainMod .. " + right", hl.dsp.focus({ direction = "right" }), { repeating = true })
    hl.bind(mainMod .. " + up",    hl.dsp.focus({ direction = "up" }),    { repeating = true })
    hl.bind(mainMod .. " + down",  hl.dsp.focus({ direction = "down" }),  { repeating = true })

    -- Move windows with mainMod + SHIFT + arrow keys
    hl.bind(mainMod .. " + SHIFT + left",  hl.dsp.window.move({ direction = "left" }),{ repeating = true})
    hl.bind(mainMod .. " + SHIFT + right", hl.dsp.window.move({ direction = "right" }),{ repeating = true})
    hl.bind(mainMod .. " + SHIFT + up",    hl.dsp.window.move({ direction = "up" }),{ repeating = true})
    hl.bind(mainMod .. " + SHIFT + down",  hl.dsp.window.move({ direction = "down" }),{ repeating = true})

    -- Resize windows with mainMod + SHIFT + ALT + arrow keys (hold to resize)
    hl.bind(mainMod .. " + SHIFT + ALT + left",  hl.dsp.window.resize({ x = -20, y = 0,   relative = true }), { repeating = true })
    hl.bind(mainMod .. " + SHIFT + ALT + right", hl.dsp.window.resize({ x = 20,  y = 0,   relative = true }), { repeating = true })
    hl.bind(mainMod .. " + SHIFT + ALT + up",    hl.dsp.window.resize({ x = 0,   y = -20, relative = true }), { repeating = true })
    hl.bind(mainMod .. " + SHIFT + ALT + down",  hl.dsp.window.resize({ x = 0,   y = 20,  relative = true }), { repeating = true })

    -- Switch workspaces with mainMod + [0-9]
    -- Move active window to a workspace with mainMod + SHIFT + [0-9]
    for i = 1, 10 do
        local key = i % 10 -- 10 maps to key 0
        local function available()
            return i <= 4 or i == 10 or settings.openDisplayConnected()
        end
        hl.bind(mainMod .. " + " .. key, function()
            if available() then hl.dispatch(hl.dsp.focus({ workspace = i })) end
        end)
        hl.bind(mainMod .. " + SHIFT + " .. key, function()
            if available() then hl.dispatch(hl.dsp.window.move({ workspace = i })) end
        end)
    end

    -- Spotify scratchpad (special workspace)
    hl.window_rule({
        name  = "spotify-special",
        match = { class = "^(Spotify|spotify)$" },

        opacity   = .765,
        workspace = "special:magic",
    })

    -- SUPER + S toggles the Spotify scratchpad (launches Spotify if not running).
    -- SUPER + SHIFT + S tosses the focused window into that scratchpad
    -- without following it (follow = false).
    hl.bind(mainMod .. " + S",         hl.dsp.exec_cmd(hyprScript("toggle-spotify.sh")))
    hl.bind(mainMod .. " + SHIFT + S", hl.dsp.window.move({ workspace = "special:magic", follow = false }))

    -- Miscellaneous scratchpad
    hl.bind(mainMod .. " + Z",         hl.dsp.workspace.toggle_special("misc"))
    hl.bind(mainMod .. " + SHIFT + Z", hl.dsp.window.move({ workspace = "special:misc", follow = false }))

    -- Scroll through existing workspaces with mainMod + scroll
    hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
    hl.bind(mainMod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }))

    -- Move/resize windows with mainMod + LMB/RMB and dragging
    hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
    hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

    -- Laptop multimedia keys for volume and LCD brightness
    hl.bind("XF86AudioRaiseVolume",  hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true })
    hl.bind("XF86AudioLowerVolume",  hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),      { locked = true, repeating = true })
    hl.bind("XF86AudioMute",         hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),     { locked = true, repeating = true })
    hl.bind("XF86AudioMicMute",      hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),   { locked = true, repeating = true })
    hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%+"),                  { locked = true, repeating = true })
    hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%-"),                  { locked = true, repeating = true })

    -- Volume/brightness via mainMod + PageUp/PageDown
    hl.bind(mainMod .. " + page_up",         hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true })
    hl.bind(mainMod .. " + page_down",       hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),      { locked = true, repeating = true })
    hl.bind(mainMod .. " + ALT + page_up",   hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%+"),                 { locked = true, repeating = true })
    hl.bind(mainMod .. " + ALT + page_down", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%-"),                 { locked = true, repeating = true })

    -- Screenshot / screen recording

    -- Save to ~/Pictures/Screenshots and copy the focused screen to the clipboard.
    hl.bind(mainMod .. " + H",         hl.dsp.exec_cmd(hyprScript("screenshot.sh")))
    hl.bind(mainMod .. " + SHIFT + H", hl.dsp.global("caelestia:screenshotClip"))

    -- Screen recording alternative (same action as SUPER+ALT+CAPS_LOCK).
    hl.bind(mainMod .. " + R",               hl.dsp.exec_cmd("orangeos record -r -s"))

    -- Bluetooth / network / settings
    hl.bind(mainMod .. " + B",   hl.dsp.exec_cmd("blueman-manager"))
    hl.bind(mainMod .. " + M",   hl.dsp.exec_cmd("pavucontrol"))
    hl.bind(mainMod .. " + N",   hl.dsp.exec_cmd(terminal .. " --title nmtui -e nmtui"))
    -- Nexus: use the shell's registered global shortcut. Spawning the orangeos
    -- CLI on each press added Python startup lag and made quick presses toggle
    -- twice, so match the window on press only and ignore key repeat.
    hl.bind(mainMod .. " + X",   hl.dsp.global("caelestia:nexus"), { repeating = false })
    hl.bind(mainMod .. " + O",   hl.dsp.exec_cmd("obsidian"))
    -- Standalone centred wallpaper strip (separate from the launcher picker).
    -- Non-repeating so holding Tab cannot rapidly toggle it open and closed.
    hl.bind(mainMod .. " + TAB", hl.dsp.global("caelestia:wallpaperswitcher"), { repeating = false })

    -- media-audio-pipewire-restart script
    hl.bind(mainMod .. " + SHIFT + M", hl.dsp.exec_cmd(hyprScript("restart-pipewire.sh")))


    -- Launcher-based wallpaper picker (search, categories, live previews).
    hl.bind(mainMod .. " + SHIFT + W", hl.dsp.exec_cmd("orangeos shell wallpapers pick"))

    -- Clipboard / emoji
    hl.bind("CTRL + ALT + V",         hl.dsp.exec_cmd("orangeos clipboard"))
    hl.bind("CTRL + ALT + SHIFT + V", hl.dsp.exec_cmd("cliphist wipe"))
    -- In-shell Material emoji picker; selecting an emoji copies it to the
    -- clipboard and types it into the previously focused window.
    hl.bind(mainMod .. " + period",   hl.dsp.global("caelestia:emoji"))

    -- Media keys (requires playerctl)
    hl.bind("XF86AudioNext",  hl.dsp.exec_cmd("playerctl next"),       { locked = true })
    hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
    hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
    hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd("playerctl previous"),   { locked = true })

    -- Toggle compositor shortcuts off/on; ordinary typing and app shortcuts still work.
    -- Only the restore chord is registered in this submap (including no media binds).
    -- See https://wiki.hypr.land/Configuring/Binds/#submaps
    hl.bind(mainMod .. " + ALT + L", hl.dsp.submap("keybinds-locked"))
    hl.define_submap("keybinds-locked", function()
        hl.bind(mainMod .. " + ALT + L", hl.dsp.submap("reset"))
    end)
end
