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

#ifndef SRC_DOCK_BACKGROUND_BLUR_H_
#define SRC_DOCK_BACKGROUND_BLUR_H_

#include <memory>

#include <QObject>
#include <QRegion>

class QQuickWindow;

namespace dock {

/**
 * @brief Asks the compositor to blur what is behind a part of a window.
 *
 * @details Uses ext-background-effect on Wayland, or the older KWin protocol
 *          where that is missing, and KWin's window property on X11. Without
 *          any of them nothing is blurred and Available() is false.
 */
class BackgroundBlur : public QObject {
  Q_OBJECT

 public:
  explicit BackgroundBlur(QQuickWindow* window);
  ~BackgroundBlur() override;

  bool Available() const;
  // Blurs behind @p region, in window coordinates.
  void SetRegion(const QRegion& region);

  /// @p rect with its corners rounded.
  static QRegion RoundedRegion(const QRect& rect, int radius);

 signals:
  void AvailableChanged();

 protected:
  bool eventFilter(QObject* watched, QEvent* event) override;

 private:
  struct Wayland;

  void ApplyOnWayland();
  void ApplyOnX11();
  void OnManagersChanged();

  QQuickWindow* window_;
  QRegion region_;
  std::unique_ptr<Wayland> wayland_;
  bool x11_available_ = false;
};

}  // namespace dock

#endif  // SRC_DOCK_BACKGROUND_BLUR_H_
