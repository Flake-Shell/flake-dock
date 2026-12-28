// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick

// Material Design 3 plain tooltip (inverse_surface / inverse_on_surface).
DockPopup {
  id: root

  property string text
  property string fontFamily: ""

  inputTransparent: true
  backgroundColor: metrics.tipColor
  borderColor: "transparent"
  cornerRadius: metrics.cornerSmall
  horizontalPadding: 12
  verticalPadding: 6

  Item {
    implicitWidth: Math.min(Math.ceil(measure.implicitWidth), 420)
    implicitHeight: label.implicitHeight

    Text {
      id: measure
      visible: false
      font: label.font
      text: root.text
    }

    Text {
      id: label
      width: parent.width
      text: root.text
      color: root.metrics.tipTextColor
      font.family: root.fontFamily !== "" ? root.fontFamily : Qt.application.font.family
      font.pixelSize: 12
      font.weight: Font.Medium
      elide: Text.ElideRight
    }
  }
}
