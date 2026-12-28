// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick

// Material Design 3 tokens and metrics for flake-dock.
// Derived from the MD3 Floating Toolbar, Tooltip, Menu, and Shape scales.
QtObject {
  required property int iconSize
  required property real opacity
  required property bool blurred

  // Theme shortcut: colors come from the dynamic Material 3 palette.
  readonly property bool dark: Md3Theme.is_dark // qmllint disable unqualified

  // Size metrics centered on MD3's 64dp floating toolbar height for medium icons.
  readonly property int dockHeight: iconSize <= 30 ? 54 : (iconSize <= 36 ? 64 : 76)
  readonly property int appIconSize: iconSize
  readonly property int itemPaddingV: 6
  readonly property int itemSize: dockHeight - 2 * itemPaddingV
  readonly property int itemWidth: itemSize + 4
  readonly property int itemSpacing: 4
  readonly property int containerPaddingH: 10
  // External space separating the floating dock from the bottom screen edge.
  readonly property int dockBottomMargin: 10
  // Room around the floating panel inside the window for elevation shadow.
  readonly property int shadowRoom: 14
  readonly property int dockScreenPadding: 24

  // MD3 shape scale tokens (corner-radius-scale.md).
  readonly property int cornerSmall: 8
  readonly property int cornerMedium: 12
  readonly property int cornerLarge: 16
  readonly property int cornerLargeIncreased: 20
  readonly property int cornerExtraLarge: 28
  readonly property int dockRadius: cornerLarge
  // Optical roundness: outer radius - padding = inner radius.
  readonly property int itemRadius: Math.max(cornerSmall, dockRadius - itemPaddingV)

  // MD3 tonal color roles (color/roles.md).
  readonly property real surfaceAlpha: Math.max(blurred ? 0.55 : 0.86, opacity)
  readonly property color containerColor: Qt.alpha(Md3Theme.surface_container, surfaceAlpha) // qmllint disable unqualified
  readonly property color containerBorder: Qt.alpha(Md3Theme.outline_variant, dark ? 0.55 : 0.7) // qmllint disable unqualified
  readonly property color shadowColor: Qt.alpha(Md3Theme.shadow, dark ? 0.48 : 0.20) // qmllint disable unqualified

  readonly property color activeFill: Md3Theme.secondary_container // qmllint disable unqualified
  readonly property color activeOnColor: Md3Theme.secondary_container_fg // qmllint disable unqualified
  readonly property color indicatorActive: Md3Theme.primary // qmllint disable unqualified
  readonly property color indicatorRunning: Md3Theme.surface_variant_fg // qmllint disable unqualified
  readonly property color attentionFill: Md3Theme.tertiary_container // qmllint disable unqualified
  readonly property color attentionIndicator: Md3Theme.error // qmllint disable unqualified

  readonly property color hoverStateLayer: Md3Theme.state_layer_hover // qmllint disable unqualified
  readonly property color pressedStateLayer: Md3Theme.state_layer_pressed // qmllint disable unqualified
  readonly property color activeHoverLayer: Qt.alpha(Md3Theme.secondary_container_fg, 0.08) // qmllint disable unqualified
  readonly property color activePressedLayer: Qt.alpha(Md3Theme.secondary_container_fg, 0.12) // qmllint disable unqualified

  readonly property color textColor: Md3Theme.surface_fg // qmllint disable unqualified
  readonly property color textVariantColor: Md3Theme.surface_variant_fg // qmllint disable unqualified

  // Popups (window preview cards).
  readonly property color popupColor: Qt.alpha(Md3Theme.surface_container_high, 0.96) // qmllint disable unqualified
  readonly property color popupBorder: Qt.alpha(Md3Theme.outline_variant, dark ? 0.65 : 0.8) // qmllint disable unqualified
  readonly property int popupPadding: 12
  readonly property int popupRadius: cornerLargeIncreased
  // Optical roundness for nested preview cards: 20 - 12 = 8.
  readonly property int previewCardRadius: Math.max(cornerSmall, popupRadius - popupPadding)

  // Plain tooltips use inverse surface roles in MD3.
  readonly property color tipColor: Md3Theme.inverse_surface // qmllint disable unqualified
  readonly property color tipTextColor: Md3Theme.inverse_on_surface // qmllint disable unqualified

  // MD3 motion duration tokens (easing-and-duration/tokens-specs.md).
  readonly property int durationShort3: 150
  readonly property int durationShort4: 200
  readonly property int durationMedium1: 250
  readonly property int durationMedium2: 300

  // Popup & preview timing.
  readonly property int tipDelay: 450
  readonly property int tipSwitchDelay: 50
  readonly property int previewHideDelay: 280
  readonly property int previewUnusedDelay: 3000

  // Smart hide.
  readonly property int revealDelay: 200
  readonly property int concealDelay: 500
  readonly property int revealEdge: 2

  // Window preview card dimensions.
  readonly property int previewCardWidth: 224
  readonly property int previewCardHeight: 152
  readonly property int previewRowHeight: 38
  readonly property int previewTitleHeight: 28
  readonly property int previewSpacing: 10

  // Dragging an app.
  readonly property int dragThreshold: 18
  readonly property real dragRemoveDistance: 2.5
  readonly property int dragAnimationDuration: durationMedium1

  // Interaction state.
  property bool menuOpen: false
  property string draggedKey: ""
  readonly property bool dragging: draggedKey !== ""
  property var openPopup: null
  property real popupClosedAt: 0
}
