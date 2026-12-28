// SPDX-License-Identifier: GPL-3.0-or-later

// GLib headers use "signals" as an identifier: include them before Qt's.
#include <gio/gio.h>

#include "src/app_info/app_info.h"  // lib/dock-daemon

#include "src/dock/dock_settings.h"

#include <cstring>
#include <memory>
#include <optional>
#include <string>

#include <QFileInfo>
#include <QSettings>

#include "absl/log/log.h"

namespace dock {
namespace {

constexpr char kDockSchema[] = "com.deepin.dde.dock";
constexpr char kAppearanceSchema[] = "com.deepin.dde.appearance";

constexpr char kKeyIconSize[] = "icon-size";
constexpr char kKeyDockedApps[] = "docked-apps";
constexpr char kKeyOpacity[] = "opacity";

// The dock's own settings: $XDG_CONFIG_HOME/FlakeShell/flake-dock.conf.
constexpr char kOrganization[] = "FlakeShell";
constexpr char kApplication[] = "flake-dock";
constexpr char kOwnIconSize[] = "Dock/IconSize";
constexpr char kOwnDockedApps[] = "Dock/DockedApps";

GSettings* OpenSettings(const char* schema_id, const char* required_key) {
  GSettingsSchemaSource* source = g_settings_schema_source_get_default();
  if (source == nullptr) {
    return nullptr;
  }

  GSettingsSchema* schema =
    g_settings_schema_source_lookup(source, schema_id, TRUE);
  if (schema == nullptr) {
    LOG(WARNING) << "GSettings schema " << schema_id
                 << " is not installed, using built-in defaults.";
    return nullptr;
  }

  const bool usable = g_settings_schema_has_key(schema, required_key);
  g_settings_schema_unref(schema);
  if (!usable) {
    return nullptr;
  }
  return g_settings_new(schema_id);
}

/// The desktop id of an entry of the DDE docked-apps key, which is a path
/// with its directory shortened to a code such as "/S@".
QString DesktopIdFromEntry(const char* entry) {
  const std::string path = gxde::dock::UnzipDesktopPath(entry);
  const std::shared_ptr<gxde::dock::AppInfo> app =
    gxde::dock::AppInfo::FromFile(path);
  return app != nullptr ? QString::fromStdString(app->id())
    : QFileInfo(QString::fromStdString(path)).fileName();
}

/// Returns nothing for a key that was never set. An empty list also reads
/// back as an invalid QVariant, so the value alone cannot tell.
std::optional<QVariant> ReadOwn(const char* key) {
  const QSettings settings{QLatin1String(kOrganization),
    QLatin1String(kApplication)};
  if (!settings.contains(QLatin1String(key))) {
    return std::nullopt;
  }
  return settings.value(QLatin1String(key));
}

void WriteOwn(const char* key, const QVariant& value) {
  QSettings settings{QLatin1String(kOrganization),
    QLatin1String(kApplication)};
  settings.setValue(QLatin1String(key), value);
  settings.sync();
  if (settings.status() != QSettings::NoError) {
    LOG(WARNING) << "Cannot save " << key << " to "
                 << settings.fileName().toStdString() << ".";
  }
}

}  // namespace

DockSettings::DockSettings(QObject* parent) : QObject(parent) {
  appearance_gsettings_ = OpenSettings(kAppearanceSchema, kKeyOpacity);

  ReadIconSize();
  ReadOpacity();
  ReadDockedApps();

  // Qt runs on the GLib main loop on Linux, so this fires without extra work.
  if (appearance_gsettings_ != nullptr) {
    g_signal_connect(appearance_gsettings_, "changed",
      G_CALLBACK(&DockSettings::OnAppearanceKeyChanged), this);
  }
}

DockSettings::~DockSettings() {
  if (appearance_gsettings_ != nullptr) {
    g_signal_handlers_disconnect_by_data(appearance_gsettings_, this);
    g_object_unref(appearance_gsettings_);
  }
}

void DockSettings::OnAppearanceKeyChanged(GSettings*, const char* key,
    void* self) {
  if (std::strcmp(key, kKeyOpacity) == 0) {
    static_cast<DockSettings*>(self)->ReadOpacity();
  }
}

void DockSettings::ReadIconSize() {
  int size = ReadOwn(kOwnIconSize).value_or(0).toInt();
  if (size <= 0) {
    // Never set in this dock: start from the DDE setting, if there is one.
    GSettings* dde = OpenSettings(kDockSchema, kKeyIconSize);
    if (dde != nullptr) {
      size = static_cast<int>(g_settings_get_uint(dde, kKeyIconSize));
      g_object_unref(dde);
    }
  }
  if (size > 0) {
    icon_size_ = size;
  }
}

void DockSettings::ReadOpacity() {
  if (appearance_gsettings_ == nullptr) {
    return;
  }
  const qreal opacity = qBound(0.0,
    g_settings_get_double(appearance_gsettings_, kKeyOpacity), 1.0);
  if (!qFuzzyCompare(opacity, opacity_)) {
    opacity_ = opacity;
    emit OpacityChanged();
  }
}

void DockSettings::ReadDockedApps() {
  const std::optional<QVariant> own = ReadOwn(kOwnDockedApps);
  if (own.has_value()) {
    docked_apps_ = own->toStringList();
    return;
  }
  // Never set in this dock: start from the apps of the DDE dock, if any.
  GSettings* dde = OpenSettings(kDockSchema, kKeyDockedApps);
  if (dde == nullptr) {
    return;
  }
  gchar** entries = g_settings_get_strv(dde, kKeyDockedApps);
  for (gchar** it = entries; it != nullptr && *it != nullptr; ++it) {
    const QString id = DesktopIdFromEntry(*it);
    if (!docked_apps_.contains(id)) {
      docked_apps_.append(id);
    }
  }
  g_strfreev(entries);
  g_object_unref(dde);
}

void DockSettings::SetIconSize(int size) {
  if (size <= 0 || size == icon_size_) {
    return;
  }
  icon_size_ = size;
  WriteOwn(kOwnIconSize, size);
  emit IconSizeChanged();
}

void DockSettings::SetDockedApps(const QStringList& desktop_ids) {
  if (desktop_ids == docked_apps_) {
    return;
  }
  docked_apps_ = desktop_ids;
  WriteOwn(kOwnDockedApps, desktop_ids);
  emit DockedAppsChanged();
}

}  // namespace dock
