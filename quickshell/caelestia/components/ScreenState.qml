import Quickshell

PersistentProperties {
    required property ShellScreen modelData

    // Drawer visibilities
    property bool bar
    property bool osd
    property bool session
    property bool launcher
    property bool dashboard
    property bool ai
    property bool leftSidebar
    // In-shell Material emoji picker (selection copies to the clipboard).
    property bool emoji
    // In-shell Material clipboard history picker (selection pastes into focus).
    property bool clipboard

    // Notification shade (taskbar bell popout; also exposed through drawer IPC)
    property bool notifShade

    // Top-centre overlays. The top taskbar clock yields its centre to the media
    // island and the dashboard while either is showing; the left bar ignores this.
    property bool mediaIslandExpanded

    // Dashboard state
    property int dashboardTab
}
