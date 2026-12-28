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

#ifndef SRC_DOCK_WINDOW_TRACKER_KYWC_PIDS_H_
#define SRC_DOCK_WINDOW_TRACKER_KYWC_PIDS_H_

#include <QObject>
#include <QSet>
#include <QString>

namespace dock {

/**
 * @brief The processes behind the windows, from kywc-toplevel.
 *
 * @details wlr-foreign-toplevel-management does not tell them. The two
 *          protocols share no window ids, so windows go by their app id.
 */
class KywcPids : public QObject {
  Q_OBJECT

 public:
  explicit KywcPids(QObject* parent = nullptr);
  ~KywcPids() override;

  /// Empty when the compositor does not offer the protocol.
  QSet<quint32> PidsOf(const QString& app_id) const;

 private:
  class Manager;
  class Toplevel;

  Manager* manager_;
};

}  // namespace dock

#endif  // SRC_DOCK_WINDOW_TRACKER_KYWC_PIDS_H_
