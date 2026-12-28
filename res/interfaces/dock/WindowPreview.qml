// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Effects
import FlakeDock

// Material Design 3 window preview popup: live thumbnail cards (or title rows
// when capture is unavailable) inside an elevated surface_container_high card.
DockPopup {
  id: root

  property var windows: []
  property bool showPictures: true

  signal activateWindow(var id)
  signal closeWindow(var id)

  Grid {
    id: cards
    columns: root.showPictures ? Math.max(1, root.windows.length) : 1
    spacing: root.metrics.previewSpacing

    Repeater {
      model: root.windows

      delegate: Rectangle {
        id: card

        required property var modelData
        readonly property bool hovered: cardHover.hovered
        readonly property bool isActive: Boolean(modelData.active)
        readonly property bool isAttention: Boolean(modelData.attention)

        width: root.metrics.previewCardWidth
        height: root.showPictures ? root.metrics.previewCardHeight
                                  : root.metrics.previewRowHeight
        radius: root.metrics.previewCardRadius
        color: isAttention
          ? root.metrics.attentionFill
          : (hovered ? Md3Theme.surface_container_highest : Md3Theme.surface_container) // qmllint disable unqualified
        border.width: isActive ? 2 : 1
        border.color: isActive
          ? root.metrics.indicatorActive
          : Qt.alpha(Md3Theme.outline_variant, 0.5) // qmllint disable unqualified
        clip: true

        Behavior on color { ColorAnimation { duration: root.metrics.durationShort3 } }
        Behavior on border.color { ColorAnimation { duration: root.metrics.durationShort3 } }

        // Title header bar (for picture cards).
        Row {
          id: header
          visible: root.showPictures
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.top: parent.top
          height: root.metrics.previewTitleHeight
          leftPadding: 10
          rightPadding: close.visible ? 32 : 10
          spacing: 6

          Text {
            width: Math.max(0, header.width - header.leftPadding - header.rightPadding)
            anchors.verticalCenter: parent.verticalCenter
            text: card.modelData.title
            color: card.isAttention
              ? Md3Theme.on_tertiary_container // qmllint disable unqualified
              : (card.isActive ? root.metrics.textColor : root.metrics.textVariantColor)
            font.pixelSize: 12
            font.weight: card.isActive ? Font.DemiBold : Font.Medium
            elide: Text.ElideRight
          }
        }

        // Live window thumbnail area.
        Item {
          visible: root.showPictures
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.top: header.bottom
          anchors.bottom: parent.bottom
          anchors.leftMargin: 6
          anchors.rightMargin: 6
          anchors.bottomMargin: 6
          clip: true

          Rectangle {
            anchors.fill: parent
            radius: Math.max(4, root.metrics.previewCardRadius - 4)
            color: Md3Theme.surface_container_lowest // qmllint disable unqualified
            border.width: 1
            border.color: Qt.alpha(Md3Theme.outline_variant, 0.35) // qmllint disable unqualified
          }

          WindowThumbnail {
            id: picture
            anchors.fill: parent
            anchors.margins: 2
            windowId: card.modelData.id
          }

          Text {
            visible: !picture.hasImage
            anchors.fill: parent
            anchors.margins: 8
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            text: card.modelData.title
            color: root.metrics.textVariantColor
            font.pixelSize: 12
            elide: Text.ElideRight
          }
        }

        // Title-only row when window capture is unavailable.
        Text {
          visible: !root.showPictures
          anchors.fill: parent
          anchors.leftMargin: 12
          anchors.rightMargin: close.width + 14
          verticalAlignment: Text.AlignVCenter
          horizontalAlignment: Text.AlignLeft
          text: card.modelData.title
          color: card.isAttention
            ? Md3Theme.on_tertiary_container // qmllint disable unqualified
            : root.metrics.textColor
          font.pixelSize: 13
          font.weight: card.isActive ? Font.DemiBold : Font.Normal
          elide: Text.ElideRight
        }

        HoverHandler {
          id: cardHover
        }

        MouseArea {
          anchors.fill: parent
          hoverEnabled: true
          onClicked: root.activateWindow(card.modelData.id)
        }

        PreviewCloseButton {
          id: close
          visible: card.hovered
          anchors.right: parent.right
          anchors.top: root.showPictures ? parent.top : undefined
          anchors.topMargin: root.showPictures ? 4 : 0
          anchors.verticalCenter: root.showPictures ? undefined : parent.verticalCenter
          anchors.rightMargin: 6
          onClicked: root.closeWindow(card.modelData.id)
        }
      }
    }
  }
}
