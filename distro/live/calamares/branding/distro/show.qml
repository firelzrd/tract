import QtQuick 2.15
Rectangle {
    color: "#f4f4f4"
    function onActivate() {}
    function onLeave() {}
    Column {
        anchors.centerIn: parent; spacing: 12
        Text { anchors.horizontalCenter: parent.horizontalCenter; text: "@NAME@"; font.pixelSize: 44; color: "#2b2b2e" }
        Text { anchors.horizontalCenter: parent.horizontalCenter; text: "@FULLNAME@"; font.pixelSize: 18; color: "#5c5c62" }
    }
}
