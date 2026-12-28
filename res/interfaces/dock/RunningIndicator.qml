// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick

// MD3 pill-shaped running/active/attention window indicator.
Rectangle {
  id: root

  required property DockMetrics metrics
  property bool active: false
  property bool attention: false

  width: active ? 18 : (attention ? 10 : 6)
  height: active ? 3.5 : 3
  radius: height / 2
  color: attention ? metrics.attentionIndicator
       : active ? metrics.indicatorActive
       : metrics.indicatorRunning

  Behavior on width {
    NumberAnimation {
      duration: root.metrics.durationShort4
      easing.type: Easing.OutCubic
    }
  }
  Behavior on color {
    ColorAnimation { duration: root.metrics.durationShort3 }
  }
}
