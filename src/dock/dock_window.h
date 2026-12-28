// SPDX-License-Identifier: GPL-3.0-or-later

#ifndef SRC_DOCK_DOCK_WINDOW_H_
#define SRC_DOCK_DOCK_WINDOW_H_

#include <QObject>
#include <QPointer>
#include <QRect>

class QQuickWindow;
class QScreen;

class QWindow;

namespace dock {

class BackgroundBlur;

/**
 * @brief Places the dock window at the bottom of the primary screen, through
 *        layer-shell on Wayland and an EWMH dock window on X11. No space is
 *        reserved, so maximized windows use the whole screen.
 *
 * @details QML decides the window and panel sizes; this class only knows how
 *          to put a window of that size on screen. The window may be wider
 *          than the panel, so the panel can change width without the window
 *          moving: it then takes input, and on X11 shows, only where the
 *          panel is, so nothing depends on compositing.
 */
class DockWindow : public QObject {
  Q_OBJECT
  Q_PROPERTY(QRect screenGeometry READ ScreenGeometry
    NOTIFY ScreenGeometryChanged)
  Q_PROPERTY(bool blurred READ Blurred NOTIFY BlurredChanged)
  Q_PROPERTY(bool pointerInside READ PointerInside
    NOTIFY PointerInsideChanged)

 public:
  explicit DockWindow(QObject* parent = nullptr);

  QRect ScreenGeometry() const;
  bool Blurred() const;
  bool PointerInside() const { return pointer_inside_; }

  /// Takes charge of the dock window. Call once, before it is shown.
  Q_INVOKABLE void attach(QQuickWindow* window);
  /// Resizes the window to @p width x @p height and re-anchors it.
  Q_INVOKABLE void place(int width, int height);
  /// Where the window takes input. Nowhere if @p rect is empty.
  Q_INVOKABLE void setPanelRect(const QRect& rect);
  Q_INVOKABLE void setBlurRect(const QRect& rect, int radius);
  /// Limits another of the dock's windows, such as a popup, to @p rect in
  /// its own coordinates: input and drawing elsewhere go to what is below.
  Q_INVOKABLE void setWindowRect(QWindow* window, const QRect& rect);

 signals:
  void ScreenGeometryChanged();
  void BlurredChanged();
  void PointerInsideChanged();

 protected:
  bool eventFilter(QObject* watched, QEvent* event) override;

 private:
  void SetPointerInside(bool inside);
  void TrackPrimaryScreen();
  void PlaceOnWayland();
  void PlaceOnX11();

  QQuickWindow* window_ = nullptr;
  BackgroundBlur* blur_ = nullptr;
  QPointer<QScreen> screen_;
  QSize size_;
  bool pointer_inside_ = false;
  bool x11_ = false;
  bool x11_properties_set_ = false;
};

}  // namespace dock

#endif  // SRC_DOCK_DOCK_WINDOW_H_
