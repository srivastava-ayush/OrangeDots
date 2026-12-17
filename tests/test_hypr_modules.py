"""Exercise Lua config registration without touching the running compositor."""

import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest

REPO = Path(__file__).resolve().parents[1]

# Stub the Hyprland API, retaining dispatcher arguments in a deterministic trace.
TRACE = r'''
local function repr(value)
    if type(value) == "function" then return "<callback>" end
    if type(value) ~= "table" then return tostring(value) end
    if rawget(value, "_path") then return value._path end
    local keys, values = {}, {}
    for key in pairs(value) do keys[#keys + 1] = key end
    table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
    for _, key in ipairs(keys) do
        values[#values + 1] = tostring(key) .. "=" .. repr(value[key])
    end
    return "{" .. table.concat(values, ",") .. "}"
end
local function api(path)
    return setmetatable({_path = path}, {
        __index = function(_, key) return api(path .. "." .. key) end,
        __call = function(_, ...)
            local args = {...}
            print(path .. repr(args))
            if path == "hl.define_submap" or path == "hl.on" then args[2]() end
            return {call = path, args = args}
        end,
    })
end
hl = api("hl")
package.path = arg[1] .. "/?.lua;" .. package.path
dofile(arg[2])
if arg[3] then
    print("--RELOAD--")
    dofile(arg[2])
end
'''


@unittest.skipUnless(shutil.which("lua") and shutil.which("luac"), "Lua tools required")
class HyprModuleTests(unittest.TestCase):
    def run_config(self, root, reload=False):
        return subprocess.run(
            ["lua", "-", str(root), str(root / "hyprland.lua"), *(["reload"] if reload else [])],
            input=TRACE, text=True, capture_output=True, check=True,
            env={**os.environ, "SHELL": "/bin/zsh"},
        ).stdout

    def test_all_modules_parse(self):
        for path in [REPO / "hypr/hyprland.lua", *sorted((REPO / "hypr/modules").glob("*.lua"))]:
            with self.subTest(path=path.name):
                subprocess.run(["luac", "-p", str(path)], check=True, capture_output=True)

    def test_reload_registers_the_same_configuration(self):
        first, second = self.run_config(REPO / "hypr", reload=True).split("--RELOAD--\n")
        self.assertEqual(first, second)
        for expected in (
            "orangeos shell -d", "toggle-shell.sh", "toggle-spotify.sh",
            "layout=scrolling,workspace=1",
            "caelestia:switcherNext", "caelestia:switcherPrevious", "caelestia:switcherAccept",
            "keybinds-locked", "hyprglass", "spotify-special",
        ):
            self.assertIn(expected, first)

    def test_compositor_motion_matches_shell_animation_families(self):
        harness = r'''
local curves, animations = {}, {}
hl = {
    curve = function(name, curve) curves[name] = curve end,
    animation = function(animation) animations[animation.leaf] = animation end,
}
dofile(arg[1])({})
-- Every animation must resolve to a curve declared in this file. Hyprland
-- otherwise rejects the animation and silently falls back to its default.
for leaf, animation in pairs(animations) do
    assert(curves[animation.bezier], leaf .. " references undefined bezier " .. tostring(animation.bezier))
end
assert(curves.macOut.points[1][1] == 0.32 and curves.macOut.points[1][2] == 0.72)
assert(curves.macOut.points[2][1] == 0.00 and curves.macOut.points[2][2] == 1)
assert(curves.macEase.points[1][1] == 0.25 and curves.macEase.points[1][2] == 0.10)
assert(curves.macEase.points[2][1] == 0.25 and curves.macEase.points[2][2] == 1)
assert(curves.macIn.points[1][1] == 0.42 and curves.macIn.points[1][2] == 0.00)
assert(curves.macIn.points[2][1] == 1.00 and curves.macIn.points[2][2] == 1)
assert(curves.macLinear.points[1][1] == 0 and curves.macLinear.points[1][2] == 0)
assert(curves.macLinear.points[2][1] == 1 and curves.macLinear.points[2][2] == 1)
assert(animations.workspacesIn.bezier == "macOut" and animations.workspacesIn.speed == 4.5)
assert(animations.workspacesOut.bezier == "macOut" and animations.workspacesOut.speed == 4.5)
for _, leaf in ipairs({"workspacesIn", "workspacesOut"}) do
    assert(animations[leaf].style == "slidevert")
end
assert(animations.windowsIn.bezier == "macOut" and animations.windowsIn.speed == 3.5)
assert(animations.windowsIn.style == "popin 0%")
assert(animations.windowsOut.bezier == "macIn" and animations.windowsOut.speed == 2.0)
assert(animations.windowsOut.style == "popin 45%")
assert(animations.windowsMove.bezier == "macOut" and animations.windowsMove.speed == 3.5)
assert(animations.fadeIn.bezier == "macEase" and animations.fadeIn.speed == 3.0)
assert(animations.fadeOut.bezier == "macEase" and animations.fadeOut.speed == 2.0)
assert(animations.layersIn.bezier == "macOut" and animations.layersIn.speed == 3.0)
assert(animations.layersIn.style == "slidefade 8%")
assert(animations.layersOut.bezier == "macIn" and animations.layersOut.speed == 2.0)
assert(animations.layersOut.style == "slidefade 8%")
assert(animations.border.bezier == "macLinear" and animations.border.speed == 3.0)
assert(animations.specialWorkspace.bezier == "macOut" and animations.specialWorkspace.speed == 4.0)
assert(animations.specialWorkspace.style == "slidefadevert 10%")
assert(animations.specialWorkspace.enabled == true)
'''
        subprocess.run(
            ["lua", "-", str(REPO / "hypr/modules/animations.lua")],
            input=harness, text=True, capture_output=True, check=True,
        )

    def test_workspace_bindings_and_monitor_configuration(self):
        harness = r'''
local rules, binds = {}, {}
hl = {
    monitor = function() end,
    workspace_rule = function(spec) rules[#rules + 1] = spec end,
    bind = function(key, dispatcher) binds[key] = dispatcher end,
    window_rule = function() end,
    define_submap = function() end,
}
local function dispatcher(spec) return spec end
local namespace = setmetatable({}, {__index = function() return dispatcher end})
hl.dsp = setmetatable({window = namespace, workspace = namespace}, {__index = function() return dispatcher end})
hl.plugin = {
    scrolloverview = {
        overview = function(arg) return {dispatcher = "scrolloverview:overview", arg = arg} end,
    },
}
local settings = {
    configHome = "/config", terminal = "kitty", fileManager = "yazi",
    ide = "zed", browser = "browser", hyprScript = function(name) return name end,
}
dofile(arg[1])(settings)
dofile(arg[2])(settings)
assert(#rules == 5 and rules[5].monitor == "eDP-1")
assert(rules[4].workspace == "4" and rules[5].workspace == "10")
for _, ws in ipairs({1, 5, 9}) do
    assert(binds["SUPER + " .. ws].workspace == ws)
    assert(binds["SUPER + SHIFT + " .. ws].workspace == ws)
end
assert(binds["SUPER + 0"].workspace == 10)
'''
        subprocess.run(
            ["lua", "-", str(REPO / "hypr/modules/monitors.lua"),
             str(REPO / "hypr/modules/keybindings.lua")],
            input=harness, text=True, capture_output=True, check=True,
            env={**os.environ, "SHELL": "/bin/zsh"},
        )

    def test_relocated_config_and_module_edits_on_reload(self):
        with tempfile.TemporaryDirectory(dir="/tmp/opencode" if Path("/tmp/opencode").is_dir() else None) as temp:
            root = Path(temp) / "config with spaces"
            shutil.copytree(REPO / "hypr", root)
            entry = root / "hyprland.lua"
            # Edit a loaded module in the same Lua process: the second load
            # must read the changed file rather than reuse require's cache.
            harness = TRACE + r'''
local file = assert(io.open(arg[1] .. "/modules/environment.lua", "w"))
file:write('return function() hl.env("ORANGEDOTS_RELOAD_TEST", "updated") end\n')
file:close()
print("--EDITED--")
dofile(arg[2])
'''
            result = subprocess.run(
                ["lua", "-", str(root), str(entry)], input=harness,
                text=True, capture_output=True, check=True,
                env={**os.environ, "SHELL": "/bin/zsh"},
            ).stdout
            first, second = result.split("--EDITED--\n")
            self.assertNotIn("ORANGEDOTS_RELOAD_TEST", first)
            self.assertIn("ORANGEDOTS_RELOAD_TEST", second)
