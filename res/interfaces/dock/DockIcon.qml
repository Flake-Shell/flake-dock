// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick

// An app icon with subtle MD3 hover lift / press scale and launch/attention swing.
Item {
  id: root

  property string source
  property int size: 36
  property bool hovered: false
  property bool pressed: false
  readonly property bool swinging: swingAnimation.running

  signal swingFinished()

  function swing() {
    if (!swingAnimation.running)
      swingAnimation.start()
  }

  function stopSwing() {
    swingAnimation.stop()
    swingProgress = 0
  }

  readonly property var swingAngles: [
    0, 0.327013, 0.987033, 1.77584, 2.61157, 3.45043, 4.26461, 5.03411,
    5.74306, 6.37782, 6.92583, 7.37484, 7.71245, 7.92557, 8, 7.86164,
    7.43184, 6.69344, 5.64142, 4.2916, 2.68986, 0.91694, -0.91694, -2.68986,
    -4.2916, -5.64142, -6.69344, -7.43184, -7.86164, -8, -7.86164, -7.43184,
    -6.69344, -5.64142, -4.2916, -2.68986, -0.91694, 0.91694, 2.68986,
    4.2916, 5.64142, 6.69344, 7.43184, 7.86164, 8, 7.93082, 7.71592, 7.34672,
    6.82071, 6.1458, 5.34493, 4.45847, 3.54153, 2.65507, 1.8542, 1.17929,
    0.653279, 0.28408, 0.0691776, 0
  ]
  readonly property real swingPivotDrop: 18
  property real swingProgress: 0

  function swingAngle(progress) {
    const position = progress * 60
    const step = Math.floor(position)
    if (step >= swingAngles.length - 1)
      return swingAngles[swingAngles.length - 1]
    const from = swingAngles[step]
    return from + (swingAngles[step + 1] - from) * (position - step)
  }

  implicitWidth: size
  implicitHeight: size

  scale: pressed ? 0.92 : (hovered ? 1.07 : 1.0)
  Behavior on scale {
    NumberAnimation {
      duration: 180
      easing.type: Easing.OutCubic
    }
  }

  NumberAnimation {
    id: swingAnimation
    target: root
    property: "swingProgress"
    from: 0
    to: 1
    duration: 1200
    onFinished: {
      root.swingProgress = 0
      root.swingFinished()
    }
  }

  Item {
    id: body
    anchors.horizontalCenter: parent.horizontalCenter
    width: root.size
    height: root.size

    transform: Rotation {
      origin.x: body.width / 2
      origin.y: body.height / 2 + root.swingPivotDrop
      angle: root.swingAngle(root.swingProgress)
    }

    Image {
      id: image
      anchors.fill: parent
      sourceSize: Qt.size(root.size * Screen.devicePixelRatio,
                          root.size * Screen.devicePixelRatio)
      source: root.source === "" ? "" : "image://icon/" + root.source
      smooth: true
      asynchronous: true
    }
  }
}
