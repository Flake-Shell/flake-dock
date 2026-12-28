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

#include <xcb/xcb.h>

#include <algorithm>
#include <cmath>
#include <cstdlib>
#include <cstring>
#include <functional>
#include <utility>

#include <QGuiApplication>
#include <QList>
#include <QQuickWindow>
#include <QtWaylandClient/QWaylandClientExtension>
#include <wayland-client.h>

#include "src/dock/background_blur.h"

// On Qt 6.9.0-, there is no public way to get wl_surface id, we use QPA
// private platform instead, and we switch on public API if possible.
#if QT_VERSION >= QT_VERSION_CHECK(6, 9, 0)
#define DOCK_PUBLIC_WL_SURFACE 1
#include <QPlatformSurfaceEvent>
#else
#define DOCK_PUBLIC_WL_SURFACE 0
#include <qpa/qplatformwindow_p.h>
#endif

#include "qwayland-ext-background-effect-v1.h"
#include "qwayland-kde-blur.h"

namespace dock {
namespace {

constexpr char kX11Property[] = "_KDE_NET_WM_BLUR_BEHIND_REGION";

class ExtManager
    : public QWaylandClientExtensionTemplate<ExtManager>,
      public QtWayland::ext_background_effect_manager_v1 {
 public:
  explicit ExtManager(std::function<void()> changed)
      : QWaylandClientExtensionTemplate<ExtManager>(1),
        changed_(std::move(changed)) {}

  bool CanBlur() const { return isActive() && can_blur_; }

 protected:
  void ext_background_effect_manager_v1_capabilities(uint32_t flags) override {
    can_blur_ = (flags & capability_blur) != 0;
    changed_();
  }

 private:
  std::function<void()> changed_;
  bool can_blur_ = false;
};

class KdeManager
    : public QWaylandClientExtensionTemplate<KdeManager>,
      public QtWayland::org_kde_kwin_blur_manager {
 public:
  KdeManager() : QWaylandClientExtensionTemplate<KdeManager>(1) {}
};

xcb_connection_t* X11Connection() {
  auto* x11 = qGuiApp->nativeInterface<QNativeInterface::QX11Application>();
  return x11 != nullptr ? x11->connection() : nullptr;
}

xcb_atom_t BlurAtom(xcb_connection_t* conn) {
  xcb_intern_atom_reply_t* reply = xcb_intern_atom_reply(conn,
    xcb_intern_atom(conn, 0, std::strlen(kX11Property), kX11Property),
    nullptr);
  const xcb_atom_t atom = reply != nullptr ? reply->atom : XCB_ATOM_NONE;
  std::free(reply);
  return atom;
}

// KWin lists the property on the root window while it can blur.
bool X11CanBlur() {
  xcb_connection_t* conn = X11Connection();
  if (conn == nullptr) {
    return false;
  }

  const xcb_atom_t atom = BlurAtom(conn);
  const xcb_window_t root =
    xcb_setup_roots_iterator(xcb_get_setup(conn)).data->root;
  xcb_list_properties_reply_t* reply = xcb_list_properties_reply(conn,
    xcb_list_properties(conn, root), nullptr);

  if (reply == nullptr) {
    return false;
  }

  const xcb_atom_t* atoms = xcb_list_properties_atoms(reply);
  const int count = xcb_list_properties_atoms_length(reply);
  const bool listed = std::find(atoms, atoms + count, atom) != atoms + count;
  std::free(reply);
  return listed;
}

}  // namespace

struct BackgroundBlur::Wayland {
  explicit Wayland(std::function<void()> changed) : ext(std::move(changed)) {}
  ~Wayland() { Release(); }

  /// Drops the objects tied to the current surface.
  void Release() {
    if (ext_effect.isInitialized()) {
      ext_effect.destroy();
    }

    if (kde_blur.isInitialized()) {
      kde_blur.release();
    }
  }

  ExtManager ext;
  KdeManager kde;
  QtWayland::ext_background_effect_surface_v1 ext_effect;
  QtWayland::org_kde_kwin_blur kde_blur;

#if !DOCK_PUBLIC_WL_SURFACE
  QNativeInterface::Private::QWaylandWindow* tracked = nullptr;
#endif
};

BackgroundBlur::BackgroundBlur(QQuickWindow* window)
    : QObject(window), window_(window) {
  if (QGuiApplication::platformName() == QLatin1String("xcb")) {
    x11_available_ = X11CanBlur();
    return;
  }

  wayland_ = std::make_unique<Wayland>([this]() { OnManagersChanged(); });
  connect(&wayland_->ext, &QWaylandClientExtension::activeChanged, this,
    &BackgroundBlur::OnManagersChanged);
  connect(&wayland_->kde, &QWaylandClientExtension::activeChanged, this,
    &BackgroundBlur::OnManagersChanged);
#if DOCK_PUBLIC_WL_SURFACE
  window_->installEventFilter(this);
#endif
}

BackgroundBlur::~BackgroundBlur() = default;

bool BackgroundBlur::Available() const {
  return wayland_ != nullptr
    ? wayland_->ext.CanBlur() || wayland_->kde.isActive() : x11_available_;
}

void BackgroundBlur::OnManagersChanged() {
  ApplyOnWayland();
  emit AvailableChanged();
}

void BackgroundBlur::SetRegion(const QRegion& region) {
  if (region == region_) {
    return;
  }

  region_ = region;
  if (wayland_ != nullptr) {
    ApplyOnWayland();
  } else if (x11_available_) {
    ApplyOnX11();
  }
}

bool BackgroundBlur::eventFilter(QObject* watched, QEvent* event) {
#if DOCK_PUBLIC_WL_SURFACE
  if (watched == window_ && event->type() == QEvent::PlatformSurface) {
    const auto type =
      static_cast<QPlatformSurfaceEvent*>(event)->surfaceEventType();
    if (type == QPlatformSurfaceEvent::SurfaceCreated) {
      ApplyOnWayland();
    } else {
      wayland_->Release();
    }
  }
#endif
  return QObject::eventFilter(watched, event);
}

void BackgroundBlur::ApplyOnWayland() {
#if DOCK_PUBLIC_WL_SURFACE
  // Without a platform window, winId() would create one.
  wl_surface* surface = window_->handle() != nullptr
    ? reinterpret_cast<wl_surface*>(window_->winId()) : nullptr;
#else
  using QNativeInterface::Private::QWaylandWindow;
  auto* native = window_->nativeInterface<QWaylandWindow>();
  if (native == nullptr) {
    return;
  }

  if (native != wayland_->tracked) {
    wayland_->Release();
    wayland_->tracked = native;
    connect(native, &QWaylandWindow::surfaceCreated, this,
      &BackgroundBlur::ApplyOnWayland);
    connect(native, &QWaylandWindow::surfaceDestroyed, this,
      [this]() { wayland_->Release(); });
    connect(native, &QObject::destroyed, this,
      [this]() { wayland_->tracked = nullptr; });
  }

  wl_surface* surface = native->surface();
#endif
  auto* app =
    qGuiApp->nativeInterface<QNativeInterface::QWaylandApplication>();
  if (surface == nullptr || app == nullptr) {
    return;
  }

  if (region_.isEmpty()) {
    if (wayland_->kde_blur.isInitialized() && wayland_->kde.isActive()) {
      wayland_->kde.unset(surface);
    }
    wayland_->Release();
    window_->update();
    return;
  }

  wl_region* region = wl_compositor_create_region(app->compositor());
  for (const QRect& rect : region_) {
    wl_region_add(region, rect.x(), rect.y(), rect.width(), rect.height());
  }

  if (wayland_->ext.CanBlur()) {
    if (wayland_->kde_blur.isInitialized()) {
      wayland_->kde.unset(surface);
      wayland_->kde_blur.release();
    }

    if (!wayland_->ext_effect.isInitialized()) {
      wayland_->ext_effect.init(wayland_->ext.get_background_effect(surface));
    }

    wayland_->ext_effect.set_blur_region(region);
  } else if (wayland_->kde.isActive()) {
    if (!wayland_->kde_blur.isInitialized()) {
      wayland_->kde_blur.init(wayland_->kde.create(surface));
    }

    wayland_->kde_blur.set_region(region);
    wayland_->kde_blur.commit();
  }
  wl_region_destroy(region);
  // Both take effect with the next frame.
  window_->update();
}

void BackgroundBlur::ApplyOnX11() {
  xcb_connection_t* conn = X11Connection();
  if (region_.isEmpty()) {
    // An empty property would blur behind the whole window.
    xcb_delete_property(conn, static_cast<xcb_window_t>(window_->winId()),
      BlurAtom(conn));
    xcb_flush(conn);
    return;
  }
  const qreal ratio = window_->devicePixelRatio();
  QList<uint32_t> data;
  for (const QRect& rect : region_) {
    const int left = qRound(rect.x() * ratio);
    const int top = qRound(rect.y() * ratio);
    data << left << top
         << qRound((rect.x() + rect.width()) * ratio) - left
         << qRound((rect.y() + rect.height()) * ratio) - top;
  }

  xcb_change_property(conn, XCB_PROP_MODE_REPLACE,
    static_cast<xcb_window_t>(window_->winId()), BlurAtom(conn),
    XCB_ATOM_CARDINAL, 32, static_cast<uint32_t>(data.size()),
    data.constData());
  xcb_flush(conn);
}

QRegion BackgroundBlur::RoundedRegion(const QRect& rect, int radius) {
  radius = std::min({radius, rect.width() / 2, rect.height() / 2});
  if (radius <= 0) {
    return rect;
  }
  QRegion region(rect.adjusted(0, radius, 0, -radius));
  for (int row = 0; row < radius; ++row) {
    const double dy = radius - row - 0.5;
    const int inset = static_cast<int>(
      std::ceil(radius - std::sqrt(radius * radius - dy * dy)));
    const int width = rect.width() - 2 * inset;
    region += QRect(rect.x() + inset, rect.y() + row, width, 1);
    region += QRect(rect.x() + inset, rect.bottom() - row, width, 1);
  }
  return region;
}

}  // namespace dock
