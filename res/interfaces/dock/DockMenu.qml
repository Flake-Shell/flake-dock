// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Effects
import QtQuick.Templates as T

// Material Design 3 popup menu for flake-dock.
T.Menu {
  id: control

  readonly property bool wayland: Qt.platform.pluginName.startsWith("wayland")
  readonly property int radius: MenuLook.radius
  readonly property int shadowMargin: MenuLook.shadowMargin(wayland)
  property bool blurBehind: false
  readonly property bool hasIcons: {
    for (let i = 0; i < count; ++i) {
      const item = itemAt(i)
      if (item && item.hasIcon)
        return true
    }
    return false
  }
  readonly property bool hasCheckable: {
    for (let i = 0; i < count; ++i) {
      const item = itemAt(i)
      if (item && item.checkable)
        return true
    }
    return false
  }

  implicitWidth: Math.ceil(Math.max(implicitBackgroundWidth + leftInset + rightInset,
                                    contentWidth + leftPadding + rightPadding))
  implicitHeight: Math.ceil(Math.max(implicitBackgroundHeight + topInset + bottomInset,
                                     contentHeight + topPadding + bottomPadding))

  leftPadding: 0
  rightPadding: 0
  topPadding: MenuLook.verticalPadding
  bottomPadding: MenuLook.verticalPadding
  margins: 0
  overlap: 0
  popupType: T.Popup.Window
  leftInset: -shadowMargin
  rightInset: -shadowMargin
  topInset: -shadowMargin
  bottomInset: -shadowMargin

  readonly property Item anchorPoint: Item {
    width: 1
    height: 1
  }
  property bool placeOnOpen: false

  function openAt(item, x, y) {
    let height = topPadding + bottomPadding
    for (let i = 0; i < count; ++i) {
      const entry = itemAt(i)
      if (entry)
        height += entry.height
    }
    anchorPoint.parent = item
    anchorPoint.x = x
    anchorPoint.y = y - height
    placeOnOpen = !wayland
    popup(anchorPoint, 0, 0)
  }

  function fitWindow() {
    const window = background.Window.window
    if (!opened || !window || (parent && window === parent.Window.window))
      return
    const insetsWidth = -Math.min(0, leftInset) - Math.min(0, rightInset)
    const insetsHeight = -Math.min(0, topInset) - Math.min(0, bottomInset)
    if (insetsHeight > 0 && Math.abs(window.height - implicitHeight) < 1)
      window.height = Math.ceil(implicitHeight + insetsHeight)
    if (insetsWidth > 0 && Math.abs(window.width - implicitWidth) < 1)
      window.width = Math.ceil(implicitWidth + insetsWidth)
  }

  onAboutToShow: highlight.placed = false
  onOpened: {
    if (placeOnOpen) {
      placeOnOpen = false
      const window = background.Window.window
      if (window) {
        const point = anchorPoint.mapToGlobal(0, 0)
        window.x = Math.round(point.x) - shadowMargin
        window.y = Math.round(point.y) - shadowMargin
      }
    }
    Qt.callLater(fitWindow)
  }
  onImplicitWidthChanged: Qt.callLater(fitWindow)
  onImplicitHeightChanged: Qt.callLater(fitWindow)

  delegate: DockMenuItem { }

  contentItem: ListView {
    id: list

    implicitWidth: {
      let width = 0
      for (let i = 0; i < control.count; ++i) {
        const item = control.itemAt(i)
        if (item)
          width = Math.max(width, item.implicitWidth)
      }
      return width
    }
    implicitHeight: contentHeight
    model: control.contentModel
    interactive: Window.window
                 ? contentHeight + control.topPadding + control.bottomPadding > control.height
                 : false
    clip: true
    currentIndex: control.currentIndex
    highlightFollowsCurrentItem: false

    HoverHandler {
      onPointChanged: {
        if (!hovered)
          return
        const item = list.itemAt(point.position.x, point.position.y)
        if (!item || !item.enabled || item.text === undefined)
          control.currentIndex = -1
      }
    }

    Rectangle {
      id: highlight

      readonly property Item target: {
        const item = list.currentItem
        return item && item.highlighted && item.enabled ? item : null
      }
      property bool placed: false

      z: -1
      x: MenuLook.highlightInset
      width: list.width - 2 * MenuLook.highlightInset
      height: target ? target.height : 0
      radius: MenuLook.highlightRadius
      color: MenuLook.highlightColor
      visible: target !== null

      onTargetChanged: {
        if (!target)
          return
        if (!placed || !MenuLook.highlightSlides)
          slide.enabled = false
        y = target.y
        slide.enabled = true
        placed = true
      }

      Behavior on y {
        id: slide
        NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
      }
    }
  }

  background: Item {
    implicitWidth: MenuLook.minimumWidth + 2 * control.shadowMargin
    implicitHeight: 20 + 2 * control.shadowMargin

    RectangularShadow {
      visible: control.shadowMargin > 0
      anchors.fill: panel
      radius: control.radius
      offset.y: MenuLook.shadowOffset
      blur: MenuLook.shadowBlur
      color: MenuLook.shadowColor
    }

    Rectangle {
      id: panel
      anchors.fill: parent
      anchors.margins: control.shadowMargin
      radius: control.radius
      color: MenuLook.panelColor(control.blurBehind)
      border.width: 1
      border.color: MenuLook.borderColor
    }
  }

  T.Overlay.modal: Rectangle {
    color: Qt.rgba(0, 0, 0, 0.3)
  }

  T.Overlay.modeless: Rectangle {
    color: "transparent"
  }
}
