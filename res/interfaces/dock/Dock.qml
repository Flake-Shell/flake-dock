// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Effects

// Material Design 3 floating dock showing only windows/apps and their previews.
Window {
  id: root

  // DockWindow.place() shows the window once it knows its size.
  visible: false
  color: "transparent"
  title: "flake-dock"

  DockMetrics {
    id: dockMetrics
    iconSize: DockSettings.iconSize // qmllint disable unqualified
    opacity: DockSettings.opacity // qmllint disable unqualified
    blurred: DockWindow.blurred // qmllint disable unqualified
  }

  readonly property rect screenGeometry: DockWindow.screenGeometry // qmllint disable unqualified
  readonly property int panelHeight: dockMetrics.dockHeight
  readonly property int panelWidth: {
    const content = Math.ceil(appsRow.implicitWidth)
    const minW = dockMetrics.itemWidth + 2 * dockMetrics.containerPaddingH
    const desired = Math.max(minW, content + 2 * dockMetrics.containerPaddingH)
    return Math.min(desired, Math.max(minW, screenGeometry.width - 2 * dockMetrics.dockScreenPadding))
  }
  // Shrink-wrap the Wayland surface to the floating pill + shadow room
  // instead of spanning the entire screen width.
  readonly property int windowWidth: (morphing
    ? Math.max(Math.ceil(fromWidth), panelWidth) : panelWidth)
    + 2 * dockMetrics.shadowRoom
  readonly property int panelX: Math.round((windowWidth - panelWidth) / 2)
  readonly property int panelY: dockMetrics.shadowRoom

  // Smooth morph animation when dock width or height changes (MD3 medium2).
  property real morph: 1
  readonly property bool morphing: morph < 1
  property real fromX: 0
  property real fromWidth: 0
  property real fromHeight: 0
  property real settledX: 0
  property real settledWidth: 0
  property real settledHeight: 0
  readonly property real shownX: morphing ? fromX + (panelX - fromX) * morph : panelX
  readonly property real shownWidth: morphing
    ? fromWidth + (panelWidth - fromWidth) * morph : panelWidth
  readonly property real shownHeight: morphing
    ? fromHeight + (panelHeight - fromHeight) * morph : panelHeight
  readonly property int windowHeight: Math.max(Math.ceil(fromHeight), panelHeight)
    + dockMetrics.dockBottomMargin + dockMetrics.shadowRoom

  // Smart hide.
  readonly property bool fullscreen: WindowCover.fullscreen
  readonly property bool covered: fullscreen || WindowCover.maximized
  readonly property bool inUse: dockMetrics.menuOpen || dockMetrics.dragging
  readonly property bool attended: DockWindow.pointerInside
    || dockMetrics.openPopup !== null || inUse
  property bool revealed: false
  readonly property bool concealed: covered && !inUse && (fullscreen || !revealed)
  
  // 0 on screen; 1 below its edge.
  property real slide: concealed ? 1 : 0
  readonly property real shownY: height - dockMetrics.dockBottomMargin - shownHeight
    + slide * (shownHeight + dockMetrics.dockBottomMargin + dockMetrics.shadowRoom)

  Behavior on slide {
    NumberAnimation {
      duration: dockMetrics.durationMedium1
      easing.type: root.concealed ? Easing.InCubic : Easing.OutCubic
    }
  }

  onCoveredChanged: {
    revealTimer.stop()
    // Do not pull the dock from under the pointer.
    revealed = covered && !fullscreen && attended
  }

  onFullscreenChanged: {
    revealTimer.stop()
    revealed = false
    Qt.callLater(updatePanelMask)
  }

  onAttendedChanged: {
    if (attended) {
      concealTimer.stop()
      if (concealed && !fullscreen) {
        revealTimer.restart()
      }
    } else {
      revealTimer.stop()
      if (revealed) {
        concealTimer.restart()
      }
    }
  }
  onConcealedChanged: {
    if (concealed && dockMetrics.openPopup) {
      dockMetrics.openPopup.hidePopup()
    }

    Qt.callLater(updatePanelMask)
  }

  onSlideChanged: Qt.callLater(updatePanelMask)
  onRevealedChanged: Qt.callLater(updatePanelMask)

  Timer {
    id: revealTimer
    interval: dockMetrics.revealDelay
    onTriggered: root.revealed = root.covered && !root.fullscreen
  }

  Timer {
    id: concealTimer
    interval: dockMetrics.concealDelay
    onTriggered: root.revealed = false
  }

  function startMorph() {
    if (settledWidth <= 0)
      return
    fromX = settledX
    fromWidth = settledWidth
    fromHeight = settledHeight
    morph = 0
    morphAnimation.restart()
  }

  function settle() {
    if (morphing)
      return
    settledX = panelX
    settledWidth = panelWidth
    settledHeight = panelHeight
  }

  NumberAnimation {
    id: morphAnimation
    target: root
    property: "morph"
    from: 0
    to: 1
    duration: dockMetrics.durationMedium2
    easing.type: Easing.OutCubic
    onFinished: root.settle()
  }

  Connections {
    target: dockMetrics
    function onIconSizeChanged() { root.startMorph() }
  }

  onWindowWidthChanged: placeTimer.restart()
  onWindowHeightChanged: placeTimer.restart()
  onPanelWidthChanged: {
    if (settledWidth > 0 && Math.abs(panelWidth - settledWidth) > 1)
      startMorph()
    Qt.callLater(settle)
  }
  onPanelHeightChanged: Qt.callLater(settle)
  onShownXChanged: Qt.callLater(updatePanelMask)
  onShownWidthChanged: Qt.callLater(updatePanelMask)
  onShownHeightChanged: Qt.callLater(updatePanelMask)
  onHeightChanged: Qt.callLater(updatePanelMask)

  Component.onCompleted: {
    DockWindow.attach(root) // qmllint disable unqualified
    placeTimer.restart()
  }

  Timer {
    id: placeTimer
    interval: 0
    onTriggered: {
      if (root.panelWidth <= 0)
        return
      DockWindow.place(root.windowWidth, root.windowHeight) // qmllint disable unqualified
      root.updatePanelMask()
    }
  }

  // Only accept input on the floating dock pill (+ a small halo for shadow).
  function updatePanelMask() {
    if (windowWidth <= 0 || height <= 0)
      return
    const x = Math.round(shownX)
    const width = Math.round(shownWidth)
    DockWindow.setBlurRect(slide < 1 // qmllint disable unqualified
      ? Qt.rect(x, Math.round(shownY), width, Math.round(shownHeight))
      : Qt.rect(0, 0, 0, 0), dockMetrics.dockRadius)

    const y = Math.round(height - dockMetrics.dockBottomMargin - shownHeight)
    let input = Qt.rect(x, y, width, Math.round(shownHeight))
    if (concealed && fullscreen) {
      input = Qt.rect(0, 0, 0, 0)
    } else if (concealed) {
      input = Qt.rect(x, height - dockMetrics.revealEdge, width, dockMetrics.revealEdge)
    } else if (revealed) {
      input = Qt.rect(x, y, width, height - y)
    }
    DockWindow.setPanelRect(input) // qmllint disable unqualified
  }

  function appRowAt(globalX) {
    for (let row = 0; row < appsRepeater.count; ++row) {
      const item = appsRepeater.itemAt(row)
      if (!item)
        continue
      const left = item.mapToGlobal(0, 0).x
      if (globalX >= left && globalX < left + item.width)
        return row
    }
    return -1
  }

  function dockedRowAt(globalX) {
    let row = 0
    for (let i = 0; i < appsRepeater.count; ++i) {
      const item = appsRepeater.itemAt(i)
      if (!item || !item.docked)
        continue
      if (item.mapToGlobal(item.width / 2, 0).x < globalX)
        ++row
    }
    return row
  }

  function startDrag(app, pos) {
    dockMetrics.draggedKey = app.key
    dragIcon.start(root, app.iconName, app.iconItem.size, pos)
  }

  function moveDrag(app, pos) {
    dragIcon.moveTo(pos)
    dragIcon.removable = app.docked
      && pos.y < root.y - dockMetrics.dragRemoveDistance * dockMetrics.dockHeight
    if (pos.y < root.y || pos.y >= root.y + root.height)
      return
    const row = appRowAt(pos.x)
    if (row >= 0 && row !== app.index
        && TaskModel.canMove(app.index, row)) // qmllint disable unqualified
      TaskModel.move(app.index, row) // qmllint disable unqualified
  }

  function endDrag(app, pos) {
    if (dragIcon.removable) {
      dragIcon.undockKey = app.key
      dragIcon.vanish()
      return
    }
    TaskModel.saveOrder() // qmllint disable unqualified
    dragIcon.returnTo(app.iconItem.mapToGlobal(0, 0))
  }

  DragIcon {
    id: dragIcon
    property string undockKey
    metrics: dockMetrics
    onFinished: {
      if (undockKey !== "") {
        TaskModel.setDocked(TaskModel.rowOf(undockKey), false) // qmllint disable unqualified
        undockKey = ""
      }
      dockMetrics.draggedKey = ""
    }
  }

  // Elevation shadow (MD3 level 3) beneath the floating pill.
  RectangularShadow {
    visible: shownPanel.visible
    x: shownPanel.x
    y: shownPanel.y
    width: shownPanel.width
    height: shownPanel.height
    radius: dockMetrics.dockRadius
    offset.y: 2
    blur: 12
    color: dockMetrics.shadowColor
  }

  // Floating MD3 dock surface container.
  Item {
    id: shownPanel
    x: root.shownX
    y: root.shownY
    visible: root.slide < 1
    width: root.shownWidth
    height: root.shownHeight
    clip: root.morphing

    Rectangle {
      id: pillBackground
      anchors.fill: parent
      radius: dockMetrics.dockRadius
      color: dockMetrics.containerColor
      border.width: 1
      border.color: dockMetrics.containerBorder

      Behavior on color { ColorAnimation { duration: dockMetrics.durationShort4 } }
      Behavior on border.color { ColorAnimation { duration: dockMetrics.durationShort4 } }
    }

    Item {
      id: stage
      x: -shownPanel.x
      y: root.shownHeight - root.panelHeight
      width: root.windowWidth
      height: root.panelHeight

      // Right-click menu on the dock surface (size selection only).
      MouseArea {
        id: panelArea
        x: root.panelX
        width: root.panelWidth
        height: parent.height
        acceptedButtons: Qt.RightButton
        onClicked: (mouse) => dockMenu.openAt(panelArea, mouse.x, mouse.y)

        DockMenu {
          id: dockMenu
          onOpened: dockMetrics.menuOpen = true
          onClosed: dockMetrics.menuOpen = false

          DockMenu {
            title: qsTr("Size")
            ChoiceMenuItem {
              text: qsTr("Large")
              selected: dockMetrics.iconSize === 48
              onTriggered: DockSettings.iconSize = 48 // qmllint disable unqualified
            }
            ChoiceMenuItem {
              text: qsTr("Medium")
              selected: dockMetrics.iconSize === 36
              onTriggered: DockSettings.iconSize = 36 // qmllint disable unqualified
            }
            ChoiceMenuItem {
              text: qsTr("Small")
              selected: dockMetrics.iconSize === 30
              onTriggered: DockSettings.iconSize = 30 // qmllint disable unqualified
            }
          }
        }
      }

      // Drop .desktop files onto the dock to pin them.
      DropArea {
        anchors.fill: parent

        function desktopIdOf(drag) {
          const candidates = []
          if (drag.formats.indexOf("RequestDock") >= 0)
            candidates.push(drag.getDataAsString("RequestDock"))
          if (drag.hasText)
            candidates.push(drag.text)
          for (const url of drag.urls)
            candidates.push(url.toString())
          for (const candidate of candidates) {
            const id = TaskModel.desktopIdOf(candidate) // qmllint disable unqualified
            if (id !== "")
              return id
          }
          return ""
        }

        onEntered: (drag) => {
          drag.accepted = drag.source === null && desktopIdOf(drag) !== ""
        }
        onDropped: (drop) => {
          const id = desktopIdOf(drop)
          if (id === "")
            return
          const pos = mapToGlobal(drop.x, drop.y)
          TaskModel.dockAt(id, root.dockedRowAt(pos.x)) // qmllint disable unqualified
          drop.acceptProposedAction()
        }
      }

      // Centered row of docked & running window items.
      Row {
        id: appsRow
        x: root.panelX + Math.round((root.panelWidth - implicitWidth) / 2)
        anchors.verticalCenter: parent.verticalCenter
        spacing: dockMetrics.itemSpacing

        Repeater {
          id: appsRepeater
          model: TaskModel // qmllint disable unqualified
          delegate: AppItem {
            id: app
            metrics: dockMetrics
            taskModel: TaskModel // qmllint disable unqualified
            onDragStarted: (pos) => root.startDrag(app, pos)
            onDragMoved: (pos) => root.moveDrag(app, pos)
            onDragEnded: (pos) => root.endDrag(app, pos)
          }
        }
      }
    }
  }
}
