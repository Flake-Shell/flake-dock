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

#include <QtWaylandClient/QWaylandClientExtension>

#include "qwayland-kywc-toplevel-v1.h"

#include "src/dock/window_tracker/kywc_pids.h"

namespace dock {

class KywcPids::Toplevel : public QtWayland::kywc_toplevel_v1 {
 public:
  Toplevel(struct ::kywc_toplevel_v1* handle, QSet<Toplevel*>* all)
      : QtWayland::kywc_toplevel_v1(handle), all_(all) {
    all_->insert(this);
  }

  ~Toplevel() override {
    all_->remove(this);
    destroy();
  }

  QString app_id;
  quint32 pid = 0;

 protected:
  void kywc_toplevel_v1_app_id(const QString& id) override { app_id = id; }
  void kywc_toplevel_v1_pid(uint32_t value) override { pid = value; }
  void kywc_toplevel_v1_closed() override { delete this; }

 private:
  QSet<Toplevel*>* all_;
};

class KywcPids::Manager : public QWaylandClientExtensionTemplate<Manager>,
    public QtWayland::kywc_toplevel_manager_v1 {
 public:
  Manager() : QWaylandClientExtensionTemplate<Manager>(1) {}
  ~Manager() override {
    const QSet<Toplevel*> all = toplevels;
    qDeleteAll(all);
    if (isActive()) {
      stop();
    }
  }

  QSet<Toplevel*> toplevels;

 protected:
  void kywc_toplevel_manager_v1_toplevel(struct ::kywc_toplevel_v1* handle,
      const QString&) override {
    new Toplevel(handle, &toplevels);
  }
};

KywcPids::KywcPids(QObject* parent)
    : QObject(parent), manager_(new Manager()) {}

KywcPids::~KywcPids() { delete manager_; }

QSet<quint32> KywcPids::PidsOf(const QString& app_id) const {
  QSet<quint32> pids;
  for (const Toplevel* toplevel : manager_->toplevels) {
    if (toplevel->pid > 1 && toplevel->app_id == app_id) {
      pids.insert(toplevel->pid);
    }
  }
  return pids;
}

}  // namespace dock
