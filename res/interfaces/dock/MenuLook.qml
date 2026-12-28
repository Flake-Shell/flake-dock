// SPDX-License-Identifier: GPL-3.0-or-later

pragma Singleton

import QtQuick

// Material Design 3 menu visual tokens (components/menus & shape/corner-radius-scale).
QtObject {
  readonly property bool dark: Md3Theme.is_dark // qmllint disable unqualified
  readonly property bool dtk2: false

  // Panel container.
  readonly property int radius: 12
  readonly property int verticalPadding: 6
  readonly property bool blur: false

  function panelColor(blurred) {
    return Md3Theme.surface_container // qmllint disable unqualified
  }
  readonly property color borderColor: Qt.alpha(Md3Theme.outline_variant, dark ? 0.65 : 0.8) // qmllint disable unqualified

  // Elevation shadow.
  readonly property int shadowBlur: 12
  readonly property int shadowOffset: 3
  readonly property color shadowColor: Qt.alpha(Md3Theme.shadow, dark ? 0.45 : 0.18) // qmllint disable unqualified

  function shadowMargin(wayland) {
    return wayland ? 0 : shadowBlur + shadowOffset
  }

  // Items.
  readonly property color textColor: Md3Theme.surface_fg // qmllint disable unqualified
  readonly property color highlightColor: Md3Theme.secondary_container // qmllint disable unqualified
  readonly property color highlightedTextColor: Md3Theme.secondary_container_fg // qmllint disable unqualified
  // Optical roundness: 12 - 4 = 8.
  readonly property int highlightInset: 4
  readonly property int highlightRadius: 8
  readonly property bool highlightSlides: true

  function itemHeight(fontHeight) {
    return Math.max(36, Math.ceil(fontHeight) + 14)
  }
  readonly property int minimumWidth: 168

  // Separators (outline_variant per MD3 color/roles.md).
  readonly property int separatorHeight: 9
  readonly property int separatorLine: 1
  readonly property int separatorInset: 12
  readonly property color separatorColor: Qt.alpha(Md3Theme.outline_variant, 0.75) // qmllint disable unqualified
}
