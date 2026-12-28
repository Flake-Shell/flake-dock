// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQml

// One app/window entry in the Material Design 3 dock.
Item {
  id: root

  required property DockMetrics metrics
  required property var taskModel

  // Model roles.
  required property int index
  required property string key
  required property string name
  required property string iconName
  required property string title
  required property bool docked
  required property int windowCount
  required property bool active
  required property bool attention
  required property bool launching
  required property var windows

  readonly property bool running: windowCount > 0
  readonly property bool dragged: metrics.draggedKey === key
  readonly property alias iconItem: icon

  signal dragStarted(point pos)
  signal dragMoved(point pos)
  signal dragEnded(point pos)

  implicitWidth: metrics.itemWidth
  implicitHeight: metrics.itemSize

  Rectangle {
    id: container
    anchors.fill: parent
    radius: root.metrics.itemRadius
    visible: !root.dragged
    color: root.active ? root.metrics.activeFill
         : root.attention ? root.metrics.attentionFill
         : "transparent"

    Behavior on color { ColorAnimation { duration: root.metrics.durationShort3 } }
  }

  Rectangle {
    id: stateLayer
    anchors.fill: parent
    radius: root.metrics.itemRadius
    visible: !root.dragged
    color: area.pressed
      ? (root.active ? root.metrics.activePressedLayer : root.metrics.pressedStateLayer)
      : area.containsMouse
        ? (root.active ? root.metrics.activeHoverLayer : root.metrics.hoverStateLayer)
        : "transparent"

    Behavior on color { ColorAnimation { duration: root.metrics.durationShort3 } }
  }

  DockIcon {
    id: icon
    visible: !root.dragged
    anchors.centerIn: parent
    anchors.verticalCenterOffset: root.running ? -2 : 0
    size: root.metrics.appIconSize
    source: root.iconName
    hovered: area.containsMouse
    pressed: area.pressed
    onSwingFinished: attentionSwing.restart()
  }

  // MD3 pill indicator beneath running/active/attention icons.
  RunningIndicator {
    visible: root.running && !root.dragged
    active: root.active
    attention: root.attention
    metrics: root.metrics
    anchors.horizontalCenter: parent.horizontalCenter
    anchors.bottom: parent.bottom
    anchors.bottomMargin: 3
  }

  onLaunchingChanged: {
    if (launching && !running)
      icon.swing()
  }
  onWindowCountChanged: {
    if (!attention)
      icon.stopSwing()
  }
  onAttentionChanged: {
    if (attention) {
      icon.swing()
    } else {
      attentionSwing.stop()
      icon.stopSwing()
    }
  }

  Timer {
    id: attentionSwing
    interval: 1200
    onTriggered: {
      if (root.attention)
        icon.swing()
    }
  }

  DockItemArea {
    id: area
    property point pressPos
    property bool dragging: false

    anchors.fill: parent
    metrics: root.metrics
    tipText: root.running ? "" : root.name

    onLeftClicked: {
      root.hidePreview()
      root.taskModel.activate(root.index)
    }
    onMiddleClicked: root.taskModel.launch(root.index)
    onRightClicked: {
      root.hidePreview()
      menu.actions = root.taskModel.actionsOf(root.index)
      menu.canForceQuit = root.taskModel.canForceQuit(root.index)
      menu.openAt(area, area.mouseX, area.mouseY)
    }
    onHoverHeld: {
      if (root.running)
        root.showPreview()
    }

    onPressed: (mouse) => {
      pressPos = Qt.point(mouse.x, mouse.y)
      root.hidePreview()
    }
    onPositionChanged: (mouse) => {
      const global = mapToGlobal(mouse.x, mouse.y)
      if (dragging) {
        root.dragMoved(global)
        return
      }
      if (!(pressedButtons & Qt.LeftButton))
        return
      const distance = Math.abs(mouse.x - pressPos.x)
                     + Math.abs(mouse.y - pressPos.y)
      if (distance > root.metrics.dragThreshold) {
        dragging = true
        suppressClick = true
        root.dragStarted(global)
      }
    }
    onReleased: (mouse) => {
      if (!dragging)
        return
      dragging = false
      root.dragEnded(mapToGlobal(mouse.x, mouse.y))
    }
    onCanceled: {
      if (!dragging)
        return
      dragging = false
      root.dragEnded(mapToGlobal(mouseX, mouseY))
    }
  }

  property WindowPreview preview: null

  function showPreview() {
    if (!preview)
      preview = previewComponent.createObject(root)
    preview.showPopup()
  }

  function hidePreview() {
    if (preview)
      preview.hidePopup()
  }

  Component {
    id: previewComponent
    WindowPreview {
      metrics: root.metrics
      target: root
      windows: root.windows
      showPictures: root.taskModel.canPreview
      onActivateWindow: (id) => {
        hidePopup()
        root.taskModel.activateWindow(id)
      }
      onCloseWindow: (id) => root.taskModel.closeWindow(id)
    }
  }

  readonly property bool previewHeld: area.containsMouse || (preview !== null && preview.hovered)
  onPreviewHeldChanged: {
    if (previewHeld)
      previewHideTimer.stop()
    else if (preview && preview.visible)
      previewHideTimer.restart()
  }
  onRunningChanged: if (!running) hidePreview()

  Timer {
    id: previewHideTimer
    interval: root.metrics.previewHideDelay
    onTriggered: root.hidePreview()
  }

  Timer {
    id: previewUnusedTimer
    interval: root.metrics.previewUnusedDelay
    onTriggered: {
      if (!root.previewHeld)
        root.hidePreview()
    }
  }

  DropArea {
    anchors.fill: parent
    onEntered: (drag) => {
      const isApp = drag.urls.length > 0
                    && root.taskModel.desktopIdOf(drag.urls[0]) !== ""
      drag.accepted = drag.hasUrls && !isApp && drag.source === null
      if (drag.accepted && root.running)
        root.showPreview()
    }
    onDropped: (drop) => {
      const urls = []
      for (const url of drop.urls)
        urls.push(url.toString())
      root.taskModel.openUrls(root.index, urls)
      drop.acceptProposedAction()
    }
  }

  DockMenu {
    id: menu
    onOpened: root.metrics.menuOpen = true
    onClosed: {
      root.metrics.menuOpen = false
      if (showWindows) {
        showWindows = false
        root.showPreview()
        previewUnusedTimer.restart()
      }
    }

    property var actions: []
    property bool canForceQuit: false
    property bool showWindows: false

    DockMenuItem {
      text: qsTr("Open")
      onTriggered: root.taskModel.launch(root.index)
    }

    Instantiator {
      model: menu.actions
      delegate: DockMenuItem {
        required property var modelData
        text: modelData.name
        onTriggered: root.taskModel.launchAction(root.index, modelData.id)
      }
      onObjectAdded: (index, object) => menu.insertItem(index + 1, object)
      onObjectRemoved: (index, object) => menu.removeItem(object)
    }
    DockMenuSeparator {}
    DockMenuItem {
      text: root.docked ? qsTr("Undock") : qsTr("Dock")
      onTriggered: root.taskModel.setDocked(root.index, !root.docked)
    }
    DockMenuItem {
      text: qsTr("All Windows")
      visible: root.running
      height: root.running ? implicitHeight : 0
      onTriggered: menu.showWindows = true
    }

    DockMenuItem {
      text: qsTr("Force Quit")
      visible: menu.canForceQuit
      height: menu.canForceQuit ? implicitHeight : 0
      onTriggered: root.taskModel.forceQuit(root.index)
    }

    DockMenuItem {
      text: qsTr("Close All")
      visible: root.running
      height: root.running ? implicitHeight : 0
      onTriggered: root.taskModel.closeAll(root.index)
    }
  }
}
