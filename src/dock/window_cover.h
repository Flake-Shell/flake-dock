/*
 * Copyright (C) 2026 CharOfString <root@charofstring.cc>
 *
 * This program is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation, either version 3 of the License, or
 * (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program.  If not, see <https://www.gnu.org/licenses/>.
 */

#ifndef SRC_DOCK_WINDOW_COVER_H_
#define SRC_DOCK_WINDOW_COVER_H_

#include <QHash>
#include <QObject>

#include "src/dock/window_tracker/window_tracker.h"

namespace dock {

/**
 * @brief Tells whether the current window fills the dock's screen.
 *
 * @details The current window is the one that was active last: it stays
 *          current while a dialog or a panel has the focus, until it is
 *          minimized or closed.
 */
class WindowCover : public QObject {
  Q_OBJECT
  Q_PROPERTY(bool maximized READ Maximized NOTIFY Changed)
  /// A game or a video, which is not to be disturbed.
  Q_PROPERTY(bool fullscreen READ Fullscreen NOTIFY Changed)

 public:
  explicit WindowCover(WindowTracker* tracker, QObject* parent = nullptr);

  bool Maximized() const { return maximized_; }
  bool Fullscreen() const { return fullscreen_; }

 signals:
  void Changed();

 private:
  void OnWindowUpdated(const WindowInfo& info);
  void OnWindowRemoved(WindowId id);
  void Update();

  QHash<WindowId, WindowInfo> windows_;
  WindowId current_ = 0;
  bool maximized_ = false;
  bool fullscreen_ = false;
};

}  // namespace dock

#endif  // SRC_DOCK_WINDOW_COVER_H_
