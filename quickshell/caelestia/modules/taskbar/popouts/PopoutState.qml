import QtQuick

QtObject {
    property string currentName
    property bool hasCurrent
    // Sign of the last menu switch along the bar's main axis: +1 when the new
    // menu sits further along (right/below) than the old one, -1 when it sits
    // back (left/above). Inner cards read this so the incoming menu slides in
    // from the side the pointer came from and the outgoing one leaves the way
    // the pointer is heading. 0 means "no travel" (e.g. a fresh open/close).
    property real switchDirection: 0

    signal detachRequested(mode: string)
}
