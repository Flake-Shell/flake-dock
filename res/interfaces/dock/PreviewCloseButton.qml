// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Shapes

// MD3 circular close icon button for window preview cards.
Item {
  id: root

  signal clicked()

  implicitWidth: 22
  implicitHeight: 22

  Rectangle {
    anchors.fill: parent
    radius: width / 2
    color: area.pressed
      ? Md3Theme.error // qmllint disable unqualified
      : (area.containsMouse ? Md3Theme.error_container : Md3Theme.surface_container_highest) // qmllint disable unqualified

    Behavior on color { ColorAnimation { duration: 150 } }
  }

  Shape {
    anchors.fill: parent
    preferredRendererType: Shape.CurveRenderer

    ShapePath {
      strokeColor: area.pressed
        ? Md3Theme.on_primary // qmllint disable unqualified
        : (area.containsMouse ? Md3Theme.on_error_container : Md3Theme.surface_fg) // qmllint disable unqualified
      strokeWidth: 1.5
      fillColor: "transparent"
      capStyle: ShapePath.RoundCap
      startX: 7; startY: 7
      PathLine { x: 15; y: 15 }
      PathMove { x: 15; y: 7 }
      PathLine { x: 7; y: 15 }
    }
  }

  MouseArea {
    id: area
    anchors.fill: parent
    hoverEnabled: true
    onClicked: root.clicked()
  }
}
