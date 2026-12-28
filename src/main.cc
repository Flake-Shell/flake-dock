/*
 * Copyright (C) 2025 MarcusPy827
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

#include <gio/gio.h>
#include <wayland-client.h>

#include <cstring>
#include <memory>

#include <QApplication>
#include <QFont>
#include <QIcon>
#include <QLocale>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickStyle>
#include <QQuickWindow>
#include <QSurfaceFormat>
#include <QTemporaryDir>
#include <QTranslator>
#include <QtQml/qqml.h>

#include "absl/log/globals.h"
#include "absl/log/initialize.h"
#include "absl/log/log.h"
#include "absl/strings/str_cat.h"

#include "src/dock/dock_settings.h"
#include "src/dock/dock_window.h"
#include "src/dock/plugin_paths.h"
#include "src/dock/task_model.h"
#include "src/dock/window_cover.h"
#include "src/dock/window_thumbnail.h"
#include "src/dock/window_tracker/window_tracker.h"
#include "src/theme_loader/quick_theme_provider.h"
#include "src/utils/xdg_icon_handler/xdg_icon_handler.h"

namespace {

constexpr char kGxdeIdentifierInterface[] = "gxde_identifier_v1";

void RegistryGlobal(void* data, wl_registry*, uint32_t, const char* interface,
    uint32_t) {
  if (std::strcmp(interface, kGxdeIdentifierInterface) == 0) {
    *static_cast<bool*>(data) = true;
  }
}

void RegistryGlobalRemove(void*, wl_registry*, uint32_t) {}

constexpr wl_registry_listener kRegistryListener = {
  RegistryGlobal,
  RegistryGlobalRemove,
};

bool ProbeGxdeIdentifier() {
  wl_display* display = wl_display_connect(nullptr);
  if (display == nullptr) {
    return false;
  }
  wl_registry* registry = wl_display_get_registry(display);
  if (registry == nullptr) {
    wl_display_disconnect(display);
    return false;
  }
  bool detected = false;
  wl_registry_add_listener(registry, &kRegistryListener, &detected);
  if (wl_display_roundtrip(display) < 0) {
    detected = false;
  }
  wl_registry_destroy(registry);
  wl_display_disconnect(display);
  return detected;
}

bool IsGxdeWlcom() {
  static const bool detected = !qEnvironmentVariable("WAYLAND_DISPLAY")
      .isEmpty() && ProbeGxdeIdentifier();
  return detected;
}

QString ReadGSettingsString(const char* schema_id, const char* key) {
  GSettingsSchemaSource* source = g_settings_schema_source_get_default();
  if (source == nullptr) {
    return {};
  }

  GSettingsSchema* schema = g_settings_schema_source_lookup(
    source, schema_id, true);
  if (schema == nullptr || !g_settings_schema_has_key(schema, key)) {
    if (schema != nullptr) {
      g_settings_schema_unref(schema);
    }
    return {};
  }

  GSettings* settings = g_settings_new_full(schema, nullptr, nullptr);
  gchar* value = g_settings_get_string(settings, key);
  const QString result = QString::fromUtf8(value);
  g_free(value);
  g_object_unref(settings);
  g_settings_schema_unref(schema);
  return result;
}

void LoadIconTheme() {
  QString icon_theme = ReadGSettingsString(
    "com.deepin.dde.appearance", "icon-theme");
  if (icon_theme.isEmpty()) {
    icon_theme = ReadGSettingsString(
      "org.gnome.desktop.interface", "icon-theme");
  }
  if (icon_theme.isEmpty()) {
    LOG(WARNING) << absl::StrCat("No icon theme found in GSettings.");
    return;
  }

  QIcon::setThemeName(icon_theme);
  LOG(INFO) << absl::StrCat("Loaded icon theme from GSettings: ",
    icon_theme.toStdString(), ".");
}

void LoadDesktopFont(QApplication& app) {
  const QString family = ReadGSettingsString(
    "com.deepin.dde.appearance", "font-standard");
  if (family.isEmpty()) {
    return;
  }
  QFont font = app.font();
  font.setFamily(family);

  GSettingsSchemaSource* source = g_settings_schema_source_get_default();
  GSettingsSchema* schema = source == nullptr ? nullptr
    : g_settings_schema_source_lookup(source, "com.deepin.dde.appearance", true);
  if (schema != nullptr) {
    if (g_settings_schema_has_key(schema, "font-size")) {
      GSettings* settings = g_settings_new_full(schema, nullptr, nullptr);
      const double size = g_settings_get_double(settings, "font-size");
      if (size > 0) {
        font.setPointSizeF(size);
      }
      g_object_unref(settings);
    }
    g_settings_schema_unref(schema);
  }
  app.setFont(font);
}

}  // namespace

/**
 * @brief Application entry point for flake-dock.
 *
 * @details Minimal Material Design 3 floating dock showing only windows and
 *          their live previews.
 */
int main(int argc, char* argv[]) {
  absl::InitializeLog();
  absl::SetMinLogLevel(absl::LogSeverityAtLeast::kInfo);

  if (IsGxdeWlcom()) {
    qputenv("QT_QPA_PLATFORM", "wayland");
    LOG(INFO) << "GXDE-Wlcom detected, enforcing the Wayland QPA backend.";
  }

  const QByteArray desktop_theme = qgetenv("QT_QPA_PLATFORMTHEME");
  const bool had_desktop_theme = qEnvironmentVariableIsSet("QT_QPA_PLATFORMTHEME");
  qputenv("QT_QPA_PLATFORMTHEME", "generic");
  qputenv("QT_WAYLAND_DISABLE_FIXED_POSITIONS", "1");
  QQuickStyle::setStyle(QStringLiteral("Basic"));

  QSurfaceFormat surface_format = QSurfaceFormat::defaultFormat();
  surface_format.setAlphaBufferSize(8);
  QSurfaceFormat::setDefaultFormat(surface_format);
  QQuickWindow::setDefaultAlphaBuffer(true);

  const std::unique_ptr<QTemporaryDir> plugins = dock::UsePluginsWithoutDtk();

  QApplication app(argc, argv);
  if (had_desktop_theme) {
    qputenv("QT_QPA_PLATFORMTHEME", desktop_theme);
  } else {
    qunsetenv("QT_QPA_PLATFORMTHEME");
  }
  app.setApplicationName(QStringLiteral("flake-dock"));
  app.setQuitOnLastWindowClosed(false);
  LoadIconTheme();
  LoadDesktopFont(app);

  QTranslator translator;
  if (translator.load(QLocale::system(), QStringLiteral("HuskyPanel"),
      QStringLiteral("_"), QStringLiteral(":/translations/translations"))) {
    app.installTranslator(&translator);
  }

  auto* md3_theme = new panel::loader::QuickThemeProvider(&app);
  auto* settings = new dock::DockSettings(&app);
  auto* tracker = dock::CreateWindowTracker(&app).release();
  auto* tasks = new dock::TaskModel(settings, tracker, &app);
  dock::WindowThumbnail::SetTracker(tracker);
  qmlRegisterType<dock::WindowThumbnail>("FlakeDock", 1, 0, "WindowThumbnail");
#if QT_VERSION >= QT_VERSION_CHECK(6, 9, 0)
  const QUrl shadow(QStringLiteral("qrc:/ui/interfaces/dock/DockShadow.qml"));
#else
  const QUrl shadow(
    QStringLiteral("qrc:/ui/interfaces/dock/DockShadowFallback.qml"));
#endif
  qmlRegisterType(shadow, "FlakeDock", 1, 0, "DockShadow");

  QQmlApplicationEngine engine;
  engine.addImageProvider("icon", new panel::utils::XdgIconHandler());

  QQmlContext* context = engine.rootContext();
  context->setContextProperty("Md3Theme", md3_theme);
  context->setContextProperty("DockSettings", settings);
  context->setContextProperty("TaskModel", tasks);
  context->setContextProperty("WindowCover",
    new dock::WindowCover(tracker, &app));
  context->setContextProperty("DockWindow", new dock::DockWindow(&app));

  engine.load(QUrl(QStringLiteral("qrc:/ui/interfaces/dock/Dock.qml")));
  if (engine.rootObjects().isEmpty()) {
    LOG(ERROR) << "Failed to load the flake-dock window.";
    return -1;
  }

  return app.exec();
}
