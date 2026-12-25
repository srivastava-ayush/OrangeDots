pragma Singleton

import QtQml
import QtQml.Models
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import Caelestia
import Caelestia.Config
import qs.components.misc

Singleton {
    id: root

    // playerctld is a proxy that re-exports whichever player is active, often
    // with a stale identity. Showing it makes every source appear twice and can
    // redirect controls to the wrong player.
    readonly property list<MprisPlayer> list: Mpris.players.values.filter(p => !isProxyPlayer(p))
    readonly property MprisPlayer active: selectActive()
    property alias manualActive: props.manualActive

    // Resolved friendly names for players that only expose a generic browser
    // identity (e.g. "chromium" from a Chromium-based browser's MPRIS bus name).
    property var resolvedIdentities: ({})

    function isProxyPlayer(player: MprisPlayer): bool {
        if (!player)
            return true;
        const bus = player.dbusName ?? "";
        if (bus === "org.mpris.MediaPlayer2.playerctld" || bus.startsWith("org.mpris.MediaPlayer2.playerctld."))
            return true;
        return (player.identity ?? "").toLowerCase() === "playerctld";
    }

    function isGenericIdentity(identity): bool {
        const normalized = (identity ?? "").trim().toLowerCase();
        return normalized === "" || normalized === "chromium" || normalized === "chrome" || normalized === "google-chrome";
    }

    function rememberResolvedIdentity(busName: string, processName: string): void {
        const name = (processName ?? "").trim();
        if (!busName || !name)
            return;
        const pretty = name.charAt(0).toUpperCase() + name.slice(1);
        if (resolvedIdentities[busName] === pretty)
            return;
        const next = Object.assign({}, resolvedIdentities);
        next[busName] = pretty;
        resolvedIdentities = next;
    }

    function selectActive(): MprisPlayer {
        // Explicit selections and the last playback source stay selected on pause.
        // Ignore stale selections as soon as their MPRIS service disappears.
        return (list.includes(props.manualActive) ? props.manualActive : null)
            ?? list.find(p => p.isPlaying)
            ?? list.find(p => getIdentity(p) === GlobalConfig.services.defaultPlayer)
            ?? list[0] ?? null;
    }

    function followPlayback(player: MprisPlayer): void {
        if (player.isPlaying && list.includes(player))
            props.manualActive = player;
    }

    // Watch every source, not just active: a browser starting playback must take
    // over from Spotify (and vice versa). Pausing must not bounce back to Spotify.
    Instantiator {
        model: root.list

        delegate: Connections {
            required property MprisPlayer modelData

            target: modelData
            function onIsPlayingChanged(): void {
                root.followPlayback(modelData);
            }
            Component.onCompleted: root.followPlayback(modelData)
        }
    }

    // Chromium-family browsers expose org.mpris.MediaPlayer2.chromium.instance<pid>
    // and some report a generic "chromium"/"chrome" identity. Resolve the actual
    // process name (e.g. Helium) once per such player instead of labelling the
    // source as a browser that may not even be installed.
    Instantiator {
        model: root.list

        delegate: QtObject {
            id: identityResolver

            required property MprisPlayer modelData

            readonly property bool generic: root.isGenericIdentity(modelData.identity)
            readonly property string pid: {
                const match = /\.instance(\d+)$/.exec(modelData.dbusName ?? "");
                return match ? match[1] : "";
            }
            readonly property bool needsResolve: generic && pid.length > 0
            property bool resolveStarted: false

            function maybeResolve(): void {
                if (!needsResolve || resolveStarted)
                    return;
                resolveStarted = true;
                resolveProc.running = true;
            }

            Component.onCompleted: maybeResolve()
            onNeedsResolveChanged: maybeResolve()

            property Process resolveProc: Process {
                command: ["cat", `/proc/${identityResolver.pid}/comm`]

                stdout: StdioCollector {
                    onStreamFinished: {
                        const name = text.trim();
                        if (name && identityResolver.modelData)
                            root.rememberResolvedIdentity(identityResolver.modelData.dbusName, name);
                    }
                }
            }
        }
    }

    // Dedup key for progressive metadata (e.g. mpv-mpris/yt-dlp player fills title then artist later).
    property string lastNowPlayingKey: ""

    function getIdentity(player: MprisPlayer): string {
        if (!player)
            return "";

        let identity = (player.identity ?? "").trim();
        if (isGenericIdentity(identity))
            identity = resolvedIdentities[player.dbusName] ?? identity;

        const aliases = GlobalConfig.services.playerAliases ?? [];
        const alias = aliases.find(a => a?.from && (a.from === identity || a.from === player.identity || a.from === player.desktopEntry));
        return alias?.to ?? (identity || player.desktopEntry || "");
    }

    function getArtUrl(player: MprisPlayer): string {
        if (!player)
            return "";
        if (player.trackArtUrl)
            return player.trackArtUrl;

        const url = player.metadata["xesam:url"] ?? "";
        if (url.startsWith("https://www.youtube.com/watch")) {
            // Fallback for youtube
            const id = url.match(/[?&]v=([\w-]{11})/)?.[1];
            return id ? `https://img.youtube.com/vi/${id}/hqdefault.jpg` : "";
        }
        return "";
    }

    // Quickshell only emits postTrackChanged when trackid/url/title change, so late
    // artist updates (common with mpv-mpris + yt-dlp player) never retrigger it. Watch
    // title/artist too and toast once both are usable.
    function maybeToastNowPlaying(): void {
        if (!GlobalConfig.utilities.toasts.nowPlaying)
            return;

        const player = root.active;
        if (!player)
            return;

        const title = player.trackTitle ?? "";
        const artist = player.trackArtist ?? "";
        if (!title || !artist)
            return;

        const key = `${getIdentity(player)}\0${player.uniqueId}\0${title}\0${artist}`;
        if (key === lastNowPlayingKey)
            return;

        lastNowPlayingKey = key;
        Toaster.toast(qsTr("Now Playing"), qsTr("%1 - %2").arg(artist).arg(title), "music_note");
    }

    onActiveChanged: lastNowPlayingKey = ""

    Connections {
        function onPostTrackChanged(): void {
            root.maybeToastNowPlaying();
        }

        function onTrackTitleChanged(): void {
            root.maybeToastNowPlaying();
        }

        function onTrackArtistChanged(): void {
            root.maybeToastNowPlaying();
        }

        target: root.active
    }

    PersistentProperties {
        id: props

        property MprisPlayer manualActive

        reloadableId: "players"
    }

    // qmllint disable unresolved-type
    CustomShortcut {
        // qmllint enable unresolved-type
        name: "mediaToggle"
        description: "Toggle media playback"
        onPressed: {
            const active = root.active;
            if (active && active.canTogglePlaying)
                active.togglePlaying();
        }
    }

    // qmllint disable unresolved-type
    CustomShortcut {
        // qmllint enable unresolved-type
        name: "mediaPrev"
        description: "Previous track"
        onPressed: {
            const active = root.active;
            if (active && active.canGoPrevious)
                active.previous();
        }
    }

    // qmllint disable unresolved-type
    CustomShortcut {
        // qmllint enable unresolved-type
        name: "mediaNext"
        description: "Next track"
        onPressed: {
            const active = root.active;
            if (active && active.canGoNext)
                active.next();
        }
    }

    // qmllint disable unresolved-type
    CustomShortcut {
        // qmllint enable unresolved-type
        name: "mediaStop"
        description: "Stop media playback"
        onPressed: root.active?.stop()
    }

    IpcHandler {
        function getActive(prop: string): string {
            const active = root.active;
            return active ? active[prop] ?? "Invalid property" : "No active player";
        }

        function list(): string {
            return root.list.map(p => root.getIdentity(p)).join("\n");
        }

        function play(): void {
            const active = root.active;
            if (active?.canPlay)
                active.play();
        }

        function pause(): void {
            const active = root.active;
            if (active?.canPause)
                active.pause();
        }

        function playPause(): void {
            const active = root.active;
            if (active?.canTogglePlaying)
                active.togglePlaying();
        }

        function previous(): void {
            const active = root.active;
            if (active?.canGoPrevious)
                active.previous();
        }

        function next(): void {
            const active = root.active;
            if (active?.canGoNext)
                active.next();
        }

        function stop(): void {
            root.active?.stop();
        }

        target: "mpris"
    }
}
