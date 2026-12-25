const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const test = require("node:test");
const vm = require("node:vm");

// Exercise the service's actual selection functions with fake MPRIS players.
const source = fs.readFileSync(path.join(__dirname, "../services/Players.qml"), "utf8");
function fixture() {
    const spotify = { identity: "Spotify", isPlaying: false };
    const brave = { identity: "Brave", isPlaying: false };
    const context = vm.createContext({
        list: [spotify, brave],
        props: { manualActive: null },
        resolvedIdentities: {},
        GlobalConfig: { services: { defaultPlayer: "Spotify", playerAliases: [] } },
    });
    for (const name of ["isProxyPlayer", "isGenericIdentity", "rememberResolvedIdentity", "selectActive", "followPlayback", "getIdentity"]) {
        const body = source.match(new RegExp(`    function ${name}\\([^]*?\\n    }`))[0]
            .replace(/:\s*(?:MprisPlayer|void|bool|string)/g, "");
        vm.runInContext(body, context);
    }
    return { context, spotify, brave };
}

test("playing source wins over the default before any selection", () => {
    const { context, spotify, brave } = fixture();
    assert.equal(context.selectActive(), spotify);
    brave.isPlaying = true;
    assert.equal(context.selectActive(), brave);
});

test("Brave takes over from selected Spotify and stays selected on pause", () => {
    const { context, spotify, brave } = fixture();
    spotify.isPlaying = true;
    context.props.manualActive = spotify;
    brave.isPlaying = true;
    context.followPlayback(brave);
    assert.equal(context.selectActive(), brave);
    brave.isPlaying = false;
    context.followPlayback(brave);
    assert.equal(context.selectActive(), brave);
    spotify.isPlaying = false;
    context.followPlayback(spotify);
    assert.equal(context.selectActive(), brave);
    spotify.isPlaying = true;
    context.followPlayback(spotify);
    assert.equal(context.selectActive(), spotify);
});

test("manual selection works until another source starts playback", () => {
    const { context, spotify, brave } = fixture();
    brave.isPlaying = true;
    context.props.manualActive = spotify;
    assert.equal(context.selectActive(), spotify);
    context.followPlayback(brave);
    assert.equal(context.selectActive(), brave);
});

test("disconnected sources cannot stay selected or take over", () => {
    const { context, spotify, brave } = fixture();
    context.props.manualActive = brave;
    context.list = [spotify];
    brave.isPlaying = true;
    context.followPlayback(brave);
    assert.equal(context.selectActive(), spotify);
    context.list = [];
    assert.equal(context.selectActive(), null);
});

test("service watches playback changes and already-playing new sources", () => {
    assert.match(source, /Instantiator\s*\{\s*model: root\.list/);
    assert.match(source, /onIsPlayingChanged\(\): void\s*\{\s*root\.followPlayback\(modelData\)/);
    assert.match(source, /Component\.onCompleted: root\.followPlayback\(modelData\)/);
});

test("playerctld proxy is filtered out of the source list", () => {
    const { context } = fixture();
    assert.equal(context.isProxyPlayer({ dbusName: "org.mpris.MediaPlayer2.playerctld", identity: "Helium" }), true);
    assert.equal(context.isProxyPlayer({ dbusName: "org.mpris.MediaPlayer2.spotify", identity: "Spotify" }), false);
    assert.match(source, /Mpris\.players\.values\.filter\(p => !isProxyPlayer\(p\)\)/);
});

test("generic browser identity resolves to the real process name", () => {
    const { context } = fixture();
    const player = { dbusName: "org.mpris.MediaPlayer2.chromium.instance1650", identity: "chromium", desktopEntry: "" };
    assert.equal(context.getIdentity(player), "chromium");
    context.rememberResolvedIdentity(player.dbusName, "helium");
    assert.equal(context.getIdentity(player), "Helium");
    assert.equal(context.getIdentity({ ...player, identity: "Helium" }), "Helium");
});

test("menu selection leaves the caller's active binding intact", () => {
    const menu = fs.readFileSync(path.join(__dirname, "../components/controls/Menu.qml"), "utf8");
    assert.doesNotMatch(menu, /root\.active\s*=\s*item\.modelData/);
});
