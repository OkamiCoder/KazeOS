import QtQuick 2.0
import calamares.slideshow 1.0

Presentation {
    id: presentation

    Slide {
        Rectangle {
            anchors.fill: parent
            color: "#0f1620"
        }
        Text {
            anchors.centerIn: parent
            text: "KazeOS"
            color: "#cfd8e3"
            font.pixelSize: 48
        }
    }
}
