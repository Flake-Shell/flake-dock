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

#include <QGuiApplication>
#include <QScreen>

#include "src/dock/window_cover.h"

namespace dock {

WindowCover::WindowCover(WindowTracker* tracker, QObject* parent)
    : QObject(parent) {
  connect(tracker, &WindowTracker::WindowUpdated, this,
    &WindowCover::OnWindowUpdated);
  connect(tracker, &WindowTracker::WindowRemoved, this,
    &WindowCover::OnWindowRemoved);
  connect(qGuiApp, &QGuiApplication::primaryScreenChanged, this,
    &WindowCover::Update);
  for (const WindowInfo& info : tracker->Windows()) {
    OnWindowUpdated(info);
  }
}

void WindowCover::OnWindowUpdated(const WindowInfo& info) {
  windows_.insert(info.id, info);
  if (info.active) {
    current_ = info.id;
  }
  Update();
}

void WindowCover::OnWindowRemoved(WindowId id) {
  windows_.remove(id);
  Update();
}

void WindowCover::Update() {
  const WindowInfo window = windows_.value(current_);
  const QScreen* screen = QGuiApplication::primaryScreen();
  const bool here = window.id != 0 && !window.minimized &&
    (window.screens.isEmpty() || screen == nullptr ||
      window.screens.contains(screen->name()));
  const bool maximized = here && window.maximized;
  const bool fullscreen = here && window.fullscreen;
  if (maximized != maximized_ || fullscreen != fullscreen_) {
    maximized_ = maximized;
    fullscreen_ = fullscreen;
    emit Changed();
  }
}

}  // namespace dock
