// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Effects

// Floating Material Design 3 popup window positioned above a dock item.
Window {
  id: root

  required property DockMetrics metrics
  property Item target: null
  property bool inputTransparent: false
  // Override defaults for plain tooltips (inverse_surface, small radius).
  property color backgroundColor: metrics.popupColor
  property color borderColor: metrics.popupBorder
  property int cornerRadius: metrics.popupRadius
  property int horizontalPadding: metrics.popupPadding
  property int verticalPadding: metrics.popupPadding
  default property alias content: bodySlot.data
  readonly property bool hovered: hover.hovered

  readonly property int shadowPad: 12

  function showPopup() {
    if (!target || !target.Window.window)
      return
    if (metrics.openPopup && metrics.openPopup !== root)
      metrics.openPopup.hidePopup()
    metrics.openPopup = root
    transientParent = target.Window.window
    place()
    visible = true
  }

  function hidePopup() {
    if (!visible)
      return
    visible = false
    if (metrics.openPopup === root) {
      metrics.openPopup = null
      metrics.popupClosedAt = Date.now()
    }
  }

  function place() {
    if (!target || !target.Window.window)
      return
    const anchor = target.mapToGlobal(target.width / 2, 0)
    const screen = DockWindow.screenGeometry // qmllint disable unqualified
    const edge = 6
    const left = Math.round(anchor.x - width / 2)
    x = Math.max(screen.x + edge, Math.min(left, screen.x + screen.width - width - edge))
    // Gap above the floating dock item.
    y = Math.round(anchor.y - 10 - height + shadowPad)
  }

  flags: Qt.ToolTip | Qt.FramelessWindowHint | Qt.WindowDoesNotAcceptFocus
         | (inputTransparent ? Qt.WindowTransparentForInput : 0)
  color: "transparent"
  width: Math.max(1, card.implicitWidth + 2 * shadowPad)
  height: Math.max(1, card.implicitHeight + 2 * shadowPad)
  onWidthChanged: if (visible) place()
  onHeightChanged: if (visible) place()

  RectangularShadow {
    anchors.fill: card
    radius: root.cornerRadius
    offset.y: 3
    blur: 14
    color: root.metrics.shadowColor
  }

  Rectangle {
    id: card
    anchors.centerIn: parent
    implicitWidth: bodySlot.implicitWidth + 2 * root.horizontalPadding
    implicitHeight: bodySlot.implicitHeight + 2 * root.verticalPadding
    radius: root.cornerRadius
    color: root.backgroundColor
    border.width: root.borderColor.a > 0 ? 1 : 0
    border.color: root.borderColor

    Item {
      id: bodySlot
      anchors.centerIn: parent
      implicitWidth: childrenRect.width
      implicitHeight: childrenRect.height
    }
  }

  HoverHandler {
    id: hover
  }
}
