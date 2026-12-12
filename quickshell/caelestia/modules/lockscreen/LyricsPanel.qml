import QtQuick
import Caelestia.Config
import qs.components
import qs.modules.dashboard.media
import qs.services

// Lyrics side panel for the expanded lock media card. It reuses the dashboard's
// lyric view (synced highlight, auto-scroll, loading and "no lyrics" states) and
// wears the same liquid-glass material as the card, so it reads as part of it.
GlassRect {
    radius: Tokens.rounding.extraLarge

    LyricList {
        anchors.fill: parent
        anchors.margins: Tokens.padding.large
    }
}
