"""Transparent Wayland integration tests. Run: python3 tests/integration.py

Requires a Wayland session, Quickshell, and the native Caelestia QML modules.
Uses a transparent background-layer surface with no input region, no exclusive
zone, no Hyprland IPC connection, and isolated settings/state directories.
"""

import json
import argparse
from datetime import datetime, timedelta, timezone
import os
from pathlib import Path
import shutil
import subprocess
import tempfile


SHELL = Path(__file__).resolve().parents[1]


def run(config, env, expected, mode="load"):
    result = subprocess.run(
        ["qs", "--no-color", "--path", str(config)],
        env={**env, "TASKBAR_EXPECT_INITIAL": expected, "TASKBAR_TEST_MODE": mode},
        capture_output=True,
        text=True,
        timeout=40,
    )
    output = result.stdout + result.stderr
    assert result.returncode == 0 and "TASKBAR TEST PASS" in output, output
    for error in ("TypeError", "ReferenceError", "Binding loop", "Cannot anchor", "Cannot assign object", "is not a function"):
        assert error not in output, output


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--mode", choices=("layout", "clock-center", "calendar", "calendar-notes", "background", "wallpaper-transition", "notifications", "hover", "status-wide-hover", "media-island", "media-dashboard", "overview", "phone", "ai", "ai-memory", "launcher-gloss", "recorder-card", "recorder-delete", "nexus", "tint", "tint-load", "styles", "attachments", "center", "notes", "recorder", "recorder-load", "lock-input", "lock-focus", "switcher", "wallpaper-switcher"))
    parser.add_argument("--style", choices=("unified", "notches", "center"), help="Initial style for a focused --mode run")
    parser.add_argument("--shell-root", type=Path, default=SHELL, help="Load QML modules from a staged/installed shell tree")
    args = parser.parse_args()
    mode = args.mode
    shell_root = args.shell_root.resolve()
    if args.style and not mode:
        parser.error("--style requires --mode")
    assert shutil.which("qs"), "Quickshell (qs) must be installed"
    assert os.environ.get("WAYLAND_DISPLAY"), "Run these tests inside a Wayland session"
    temp_parent = "/tmp/opencode" if Path("/tmp/opencode").is_dir() else None
    with tempfile.TemporaryDirectory(prefix="taskbar-test-", dir=temp_parent) as temporary:
        base = Path(temporary)
        config = base / "shell"
        config.mkdir()
        for directory in ("modules", "components", "services", "utils", "assets"):
            (config / directory).symlink_to(shell_root / directory, target_is_directory=True)
        fixture = {"calendar-notes": "calendar-notes.qml", "wallpaper-transition": "wallpaper-transition.qml", "switcher": "switcher.qml", "wallpaper-switcher": "wallpaper-switcher.qml"}.get(mode, "integration.qml")
        (config / "shell.qml").symlink_to(SHELL / "tests" / fixture)

        env = os.environ.copy()
        for variable in ("HYPRLAND_INSTANCE_SIGNATURE", "DISPLAY", "DBUS_SESSION_BUS_ADDRESS"):
            env.pop(variable, None)
        for directory in ("config", "state", "cache", "data"):
            target = base / directory
            (target / "caelestia").mkdir(parents=True)
            env[f"XDG_{directory.upper()}_HOME"] = str(target)
        env.update(QT_QPA_PLATFORM="wayland", QT_QUICK_BACKEND="software", QS_NO_RELOAD_POPUP="1")
        if mode in ("wallpaper-transition", "wallpaper-switcher"):
            for name, rgb in (("FIRST", (220, 70, 40)), ("SECOND", (40, 90, 220)), ("THIRD", (60, 180, 110))):
                image = base / f"wallpaper-{name.lower()}.ppm"
                image.write_bytes(b"P6\n32 32\n255\n" + bytes(rgb) * 32 * 32)
                env[f"WALLPAPER_TEST_{name}"] = str(image)

        (base / "config/caelestia/shell.json").write_text(json.dumps({
            "bar": {
                "persistent": True,
                "clock": {"showDate": True},
                "workspaces": {"perMonitorWorkspaces": False},
                "statusIcons": [
                    {"id": "audio", "enabled": True},
                    {"id": "network", "enabled": True},
                    {"id": "bluetooth", "enabled": True},
                    {"id": "battery", "enabled": True},
                ],
            },
            "appearance": {"anim": {"durations": {"scale": 0}}},
            # These layout tests do not need MPRIS/lyrics services.
            "dashboard": {"showMedia": False},
        }))
        state = base / "state/caelestia/taskbar.json"

        # Test only a local feed; never read a real private calendar URL or make
        # requests to Google while exercising the dashboard integration.
        now = datetime.now(timezone.utc)
        tomorrow = datetime.now().date() + timedelta(days=1)
        calendar = base / "calendar.ics"
        calendar.write_text("\n".join([
            "BEGIN:VCALENDAR", "VERSION:2.0",
            "BEGIN:VEVENT", "UID:calendar-test-timed",
            f"DTSTART:{now - timedelta(minutes=30):%Y%m%dT%H%M%SZ}",
            f"DTEND:{now + timedelta(minutes=30):%Y%m%dT%H%M%SZ}",
            "SUMMARY:Calendar integration meeting", "END:VEVENT",
            "BEGIN:VEVENT", "UID:calendar-test-all-day",
            f"DTSTART;VALUE=DATE:{tomorrow:%Y%m%d}",
            "SUMMARY:All-day integration event", "END:VEVENT",
            "BEGIN:VEVENT", "UID:calendar-test-cancelled", "STATUS:CANCELLED",
            f"DTSTART;VALUE=DATE:{tomorrow:%Y%m%d}",
            "SUMMARY:Cancelled event", "END:VEVENT", "END:VCALENDAR", "",
        ]))
        (base / "config/caelestia/calendar-url").write_text(calendar.as_uri())

        if mode:
            if args.style:
                state.write_text(json.dumps({"orientation": "left", "style": args.style}))
            if mode == "recorder":
                (base / "config/caelestia/cli.json").write_text(json.dumps({
                    "unrelated": {"keep": True},
                    "record": {
                        "other": "keep",
                        "extraArgs": ["-s", "1280x720", "-q", "medium", "-k", "hevc", "-f", "60", "-cursor", "no", "-tune", "performance", "-bm", "vbr"],
                    },
                }))
            if mode == "recorder-delete":
                recordings = base / "recordings"
                recordings.mkdir()
                (recordings / "recording_20261030_12-30-00 test.mp4").write_text("disposable recording fixture")
                (recordings / "keep.mp4").write_text("keep this file")
                env["CAELESTIA_RECORDINGS_DIR"] = str(recordings)
            if mode == "media-dashboard":
                helpers = base / "config/hypr/scripts"
                helpers.mkdir(parents=True)
                (helpers / "toggle-spotify.sh").write_text(
                    '#!/usr/bin/env bash\nprintf "toggled\\n" > "$XDG_CONFIG_HOME/spotify-toggle-test"\n'
                )
            run(config, env, "left", mode=mode)
            if mode == "ai":
                sidebar = json.loads((base / "config/caelestia/sidebar-panel.json").read_text())
                assert sidebar["enabledModules"] == ["calendar"] and sidebar["defaultModule"] == "calendar", sidebar
            if mode == "media-dashboard":
                assert (base / "config/spotify-toggle-test").read_text() == "toggled\n"
            if mode == "recorder-delete":
                assert not (recordings / "recording_20261030_12-30-00 test.mp4").exists()
                assert (recordings / "keep.mp4").read_text() == "keep this file"
            print(f"PASS: {mode}")
            return

        run(config, env, "left", mode="layout")
        assert json.loads(state.read_text()) == {"orientation": "top", "style": "unified", "centerNotchSize": 0, "notchAngle": 90}
        print("PASS: Left/Top layout, popouts, auto-hide, fullscreen, and saving")
        run(config, env, "top")
        print("PASS: orientation survives restarting the shell")
        run(config, env, "top", mode="clock-center")
        print("PASS: exact screen-centered clock/date across top-bar styles, odd/even screen widths, workspace counts, and 12/24-hour formats")
        run(config, env, "top", mode="background")
        print("PASS: calendar and system popout background sizing in Top and Left modes")
        run(config, env, "left", mode="notifications")
        print("PASS: taskbar notification shade, hover settings, drawer IPC, auto-hide, and unchanged banners")
        run(config, env, "top", mode="hover")
        print("PASS: click-only Top calendar, dashboard hover, and icon-to-popout handoff, padding, persistence, and dismissal for Top and Left bars")
        run(config, env, "top", mode="status-wide-hover")
        print("PASS: hover across every glyph of a wide, multi-device status cell")
        run(config, env, "top", mode="switcher")
        print("PASS: window switcher MRU, native keyboard handling, closed windows, lock gating, and many-window layout")
        run(config, env, "left", mode="nexus")
        print("PASS: Nexus nested navigation, Orange OS About/version, and removal of empty pages")
        run(config, env, "left", mode="lock-input")
        print("PASS: native password key events, masking, editing, Enter/button submission, clearing, and maximum-attempt gating without authenticating")
        run(config, env, "left", mode="lock-focus")
        print("PASS: native lock focus without clicks, repeated resume, fast unlock during entrance, duplicate unlock, and disabled animations")

        cli = base / "config/caelestia/cli.json"
        cli.write_text(json.dumps({
            "unrelated": {"keep": True},
            "record": {
                "other": "keep",
                "extraArgs": ["-s", "1280x720", "-q", "medium", "-k", "hevc", "-f", "60", "-cursor", "no", "-tune", "performance", "-bm", "vbr"],
            },
        }))
        run(config, env, "left", mode="recorder")
        saved = json.loads(cli.read_text())
        assert saved["unrelated"] == {"keep": True}
        assert saved["record"]["other"] == "keep"
        recorder_flags = {}
        recorder_args = saved["record"]["extraArgs"]
        index = 0
        while index < len(recorder_args):
            flag = recorder_args[index]
            if isinstance(flag, str) and flag.startswith("-"):
                recorder_flags[flag] = recorder_args[index + 1] if index + 1 < len(recorder_args) else None
                index += 2
            else:
                index += 1
        assert recorder_flags == {
            "-bm": "vbr",
            "-s": "0x0",
            "-q": "ultra",
            "-k": "h264",
            "-tune": "quality",
            "-cursor": "yes",
        }, recorder_flags
        print("PASS: Nexus Services recorder navigation, native resolution, selectors, reset, and preservation of unrelated CLI keys")

        for contents in (
            None,
            "{",
            "null",
            '{"record":{"extraArgs":"bad"}}',
            '{"record":{"extraArgs":["-s","1280x720","-q","invalid","-k","bad","-f","abc","-tune","bad"]}}',
        ):
            if contents is None:
                cli.unlink(missing_ok=True)
            else:
                cli.write_text(contents)
            run(config, env, "left", mode="recorder-load")
        print("PASS: missing, malformed, and unsupported recorder settings fall back to maximum-quality defaults")

        run(config, env, "left", mode="tint")
        tint_state = base / "state/caelestia/shell-tint.json"
        assert json.loads(tint_state.read_text()) == {"enabled": True, "colour": "#173f3b", "strength": 0.72, "void": False}
        run(config, env, "left", mode="tint-load")
        print("PASS: Nexus shell tint, live surfaces, unchanged accents, contrast, transparency, reset, and persistence")
        for contents, expected in (
            ("{", {"enabled": False, "colour": "#243447", "strength": 0.65}),
            ("null", {"enabled": False, "colour": "#243447", "strength": 0.65}),
            ('{"enabled":"yes","colour":"bad","strength":"bad"}', {"enabled": False, "colour": "#243447", "strength": 0.65}),
            ('{"enabled":true,"colour":"#abc","strength":9}', {"enabled": True, "colour": "#aabbcc", "strength": 1}),
        ):
            tint_state.write_text(contents)
            run(config, {**env, "TINT_EXPECT": json.dumps(expected)}, "left", mode="tint-load")
        print("PASS: malformed shell-tint settings, colour normalization, and strength limits")

        run(config, env, "left", mode="styles")
        assert json.loads(state.read_text()) == {"orientation": "left", "style": "unified", "centerNotchSize": 320, "notchAngle": 90}
        run(config, {**env, "TASKBAR_EXPECT_NOTCH_SIZE": "320"}, "left")
        print("PASS: Nexus taskbar styles, shell-attached notches, centered clock, both edges, and Unified restoration")
        state.write_text(json.dumps({"orientation": "left", "style": "notches"}))
        run(config, env, "left", mode="hover")
        run(config, env, "left", mode="notifications")
        print("PASS: notched taskbar popout hover handoff, notifications, and auto-hide in both orientations")
        run(config, env, "top", mode="attachments")
        print("PASS: notched dashboard and clock/status popouts attach across their full edge and leave no closed background")
        run(config, env, "left", mode="center")
        state.write_text(json.dumps({"orientation": "left", "style": "center"}))
        run(config, {**env, "TASKBAR_EXPECT_STYLE": "center"}, "left")
        run(config, env, "left", mode="hover")
        run(config, env, "left", mode="notifications")
        print("PASS: Center notch style, transparent side groups, wallpaper contrast, saved selection, and popout hover/notifications")

        for contents, expected in (
            ('{"orientation":"left"}', "left"),
            ('{"orientation":"top","style":"notches"}', "top"),
            ('{"orientation":"top","style":"center"}', "top"),
            ('{"orientation":"left","style":"floating"}', "left"),
            ('{"orientation":"left","style":null}', "left"),
            ('{"orientation":"left","centerNotchSize":320}', "left"),
            ('{"orientation":"left","centerNotchSize":9999}', "left"),
            ('{"orientation":"left","centerNotchSize":-10}', "left"),
            ('{"orientation":"left","centerNotchSize":"large"}', "left"),
            ('{"orientation":"left","notchAngle":45}', "left"),
            ('{"orientation":"left","notchAngle":120}', "left"),
            ('{"orientation":"left","notchAngle":"steep"}', "left"),
            ('{"orientation":"left","notchAngle":75}', "left"),
            ('{"orientation":"bottom"}', "left"),
            ('{"orientation":null}', "left"),
            ('{"orientation":42}', "left"),
            ('{"orientation":', "left"),
        ):
            state.write_text(contents)
            expected_style = "notches" if '"notches"' in contents else "center" if '"center"' in contents else "unified"
            size = 320 if ':320' in contents else 1200 if ':9999' in contents else 0
            angle = 60 if '"notchAngle":45' in contents else 75 if '"notchAngle":75' in contents else 90
            run(config, {**env, "TASKBAR_EXPECT_STYLE": expected_style, "TASKBAR_EXPECT_NOTCH_SIZE": str(size), "TASKBAR_EXPECT_ANGLE": str(angle)}, expected)
        print("PASS: saved Left and malformed/unsupported values")

        run(config, env, "left", mode="calendar")
        print("PASS: sidebar Calendar, local iCal agenda, notes focus/persistence, visibility preferences, sidebar IPC alias, and no Calendar dashboard tab")

        notes_config = base / "notes-shell"
        notes_config.mkdir()
        # Quickshell scans dependencies of all types in an imported directory,
        # even when the window-free fixture uses only CalendarNotes.
        for directory in ("modules", "components", "services", "utils"):
            (notes_config / directory).symlink_to(shell_root / directory, target_is_directory=True)
        (notes_config / "shell.qml").symlink_to(SHELL / "tests/calendar-notes.qml")
        run(notes_config, env, "left", mode="calendar-notes")
        print("PASS: shared Calendar notes survive a real Quickshell reload without a window or compositor focus")


if __name__ == "__main__":
    main()
