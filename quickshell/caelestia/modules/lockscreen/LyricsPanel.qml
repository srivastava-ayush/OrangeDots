import QtQuick
import Caelestia.Config
import qs.modules.dashboard.media

// Lyrics side panel for the expanded lock media card. No surface of its own:
// the shared lyric view floats over the blurred artwork and fades out at its own
// top and bottom edges (its built-in gradient mask), so the words read as part
// of the scene instead of a boxed card.
Item {
    LyricList {
        anchors.fill: parent
        anchors.leftMargin: Tokens.padding.large
        anchors.rightMargin: Tokens.padding.large
        // Larger than the dashboard's list: the panel is read from further
        // away, over artwork.
        textScale: 1.45
    }
}
