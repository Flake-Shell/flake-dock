// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Effects

// DockShadow for Qt before 6.9, which has no RectangularShadow.
Item {
  id: root

  property real radius: 0
  property real blur: 0
  property color color: "black"
  property vector2d offset: Qt.vector2d(0, 0)

  Rectangle {
    id: shape
    width: root.width
    height: root.height
    radius: root.radius
    color: root.color
    visible: false
    layer.enabled: true
  }

  MultiEffect {
    x: root.offset.x
    y: root.offset.y
    width: root.width
    height: root.height
    source: shape
    blurEnabled: true
    blurMax: Math.max(2, Math.ceil(root.blur * 1.5))
    blur: root.blur > 0 ? 1 : 0
  }
}
