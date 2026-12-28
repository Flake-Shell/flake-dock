cmake_minimum_required(VERSION 3.16)

project(FlakeDock VERSION 1.1.0 LANGUAGES CXX C)

set(CMAKE_AUTOUIC ON)
set(CMAKE_AUTOMOC ON)
set(CMAKE_AUTORCC ON)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

set(BUILD_SHARED_LIBS OFF)
set(ABSL_BUILD_SHARED_LIBS OFF CACHE BOOL "" FORCE)
set(BUILD_TESTING OFF CACHE BOOL "" FORCE)
set(BUILD_EXAMPLES OFF CACHE BOOL "" FORCE)

option(USE_VENDORED_LIBS
  "Use vendored layer-shell-qt instead of the system package."
  OFF
)

option(DEBIAN_PRESET
  "Debian/Ubuntu preset: use system LayerShellQt if Qt6 (>= 6), otherwise vendor it."
  OFF
)

if(USE_VENDORED_LIBS)
  list(PREPEND CMAKE_PREFIX_PATH
    ${CMAKE_BINARY_DIR}/ecm-install
  )
endif()

find_package(PkgConfig REQUIRED)

pkg_check_modules(WaylandClient REQUIRED wayland-client IMPORTED_TARGET)
pkg_check_modules(XCB REQUIRED xcb xcb-composite IMPORTED_TARGET)
pkg_check_modules(GIO REQUIRED gio-2.0 gio-unix-2.0 IMPORTED_TARGET)

find_package(QT
  NAMES Qt6
  REQUIRED COMPONENTS
  Widgets
  Quick
  QuickControls2
  WaylandClient
)

find_package(Qt${QT_VERSION_MAJOR}
  REQUIRED COMPONENTS
  Widgets
  Quick
  QuickControls2
  WaylandClient
)

find_package(Qt${QT_VERSION_MAJOR} QUIET COMPONENTS LinguistTools)

add_subdirectory(lib/3rdparty/abseil-cpp EXCLUDE_FROM_ALL)
add_subdirectory(cmake/material-color-utils EXCLUDE_FROM_ALL)

# Only the desktop file lookup of dock-daemon: no daemon is built or run.
add_library(DockAppInfo STATIC
  lib/dock-daemon/src/app_info/app_info.cc
)
set_target_properties(DockAppInfo PROPERTIES AUTOMOC OFF AUTOUIC OFF AUTORCC OFF)
target_include_directories(DockAppInfo PUBLIC lib/dock-daemon)
target_link_libraries(DockAppInfo PUBLIC PkgConfig::GIO)

if(TARGET PkgConfig::WaylandClient AND NOT TARGET Wayland::Client)
  add_library(Wayland::Client INTERFACE IMPORTED)
  target_link_libraries(Wayland::Client INTERFACE PkgConfig::WaylandClient)
endif()

set(TS_FILES
  locales/HuskyPanel_zh_CN.ts
)

set(MATERIAL_DESIGN_DEPS
  res/resources.qrc
  src/utils/log/log.h
  src/utils/log/log.cc
  src/utils/strings/strings.h
  src/utils/strings/strings.cc
  src/utils/colors/colors.h
  src/utils/colors/colors.cc
  src/utils/color_palette_wrapper/color_palette_wrapper.h
  src/utils/color_palette_wrapper/color_palette_wrapper.cc
  src/theme_loader/quick_theme_provider.h
  src/theme_loader/quick_theme_provider.cc
)

set(UTIL_SOURCES
  src/utils/xdg_icon_handler/xdg_icon_handler.h
  src/utils/xdg_icon_handler/xdg_icon_handler.cc
)

set(DOCK_SOURCES
  src/dock/background_blur.h
  src/dock/background_blur.cc
  src/dock/dock_settings.h
  src/dock/dock_settings.cc
  src/dock/dock_window.h
  src/dock/dock_window.cc
  src/dock/plugin_paths.h
  src/dock/plugin_paths.cc
  src/dock/task_model.h
  src/dock/task_model.cc
  src/dock/window_cover.h
  src/dock/window_cover.cc
  src/dock/window_tracker/window_tracker.h
  src/dock/window_tracker/window_tracker.cc
  src/dock/window_tracker/xcb_window_tracker.h
  src/dock/window_tracker/xcb_window_tracker.cc
  src/dock/window_tracker/wlr_window_tracker.h
  src/dock/window_tracker/wlr_window_tracker.cc
  src/dock/window_tracker/kywc_pids.h
  src/dock/window_tracker/kywc_pids.cc
  src/dock/window_tracker/ext_window_capture.h
  src/dock/window_tracker/ext_window_capture.cc
  src/dock/window_thumbnail.h
  src/dock/window_thumbnail.cc
)

set(PROJECT_SOURCES
  ${TS_FILES}
  ${MATERIAL_DESIGN_DEPS}
  ${UTIL_SOURCES}
  ${DOCK_SOURCES}
  src/main.cc
)

set(HUSKY_VENDOR_LAYERSHELLQT ${USE_VENDORED_LIBS})
if(DEBIAN_PRESET AND NOT USE_VENDORED_LIBS)
  find_package(LayerShellQt 6 QUIET)
  if(NOT LayerShellQt_FOUND)
    message(STATUS "DEBIAN_PRESET=ON: no Qt6 LayerShellQt (>= 6) on the system, "
      "falling back to vendored layer-shell-qt")
    set(HUSKY_VENDOR_LAYERSHELLQT ON)
  endif()
endif()

if(HUSKY_VENDOR_LAYERSHELLQT)
  find_package(ECM REQUIRED NO_MODULE)
  message(STATUS "Building vendored layer-shell-qt (static)")
  set(OLD_INSTALL_PREFIX ${CMAKE_INSTALL_PREFIX})
  set(CMAKE_INSTALL_PREFIX "${CMAKE_BINARY_DIR}/dummy_install_path")
  add_subdirectory(lib/3rdparty/layer-shell-qt EXCLUDE_FROM_ALL)
  set(CMAKE_INSTALL_PREFIX ${OLD_INSTALL_PREFIX})

  set(_LAYERSHELL_STATIC LayerShellQtInterface)
  set(_LAYERSHELL_DYNAMIC)
  add_compile_definitions(HUSKY_USE_VENDORED_LAYERSHELLQT)
else()
  find_package(LayerShellQt 6 REQUIRED)
  message(STATUS "Using system LayerShellQt ${LayerShellQt_VERSION}")

  set(_LAYERSHELL_STATIC)
  set(_LAYERSHELL_DYNAMIC LayerShellQt::Interface)
endif()

set(QM_FILES)
if(Qt${QT_VERSION_MAJOR}LinguistTools_FOUND)
  set_source_files_properties(${TS_FILES}
    PROPERTIES OUTPUT_LOCATION "${CMAKE_BINARY_DIR}/locales"
  )
  file(MAKE_DIRECTORY "${CMAKE_BINARY_DIR}/locales")
  qt_create_translation(QM_FILES
    ${CMAKE_SOURCE_DIR}
    ${TS_FILES}
  )
  set_source_files_properties(${QM_FILES}
    PROPERTIES
    QT_RESOURCE_PREFIX
    "/i18n"
  )
else()
  set(TS_FILES)
endif()

qt_add_executable(FlakeDock
  MANUAL_FINALIZATION
  ${PROJECT_SOURCES}
  ${QM_FILES}
  res/resources.qrc
)

qt6_generate_wayland_protocol_client_sources(FlakeDock
  FILES
    ${CMAKE_CURRENT_SOURCE_DIR}/protocols/wlr-foreign-toplevel-management-unstable-v1.xml
    ${CMAKE_CURRENT_SOURCE_DIR}/protocols/ext-foreign-toplevel-list-v1.xml
    ${CMAKE_CURRENT_SOURCE_DIR}/protocols/ext-image-capture-source-v1.xml
    ${CMAKE_CURRENT_SOURCE_DIR}/protocols/ext-image-copy-capture-v1.xml
    ${CMAKE_CURRENT_SOURCE_DIR}/protocols/ext-background-effect-v1.xml
    ${CMAKE_CURRENT_SOURCE_DIR}/protocols/kde-blur.xml
    ${CMAKE_CURRENT_SOURCE_DIR}/lib/dock-daemon/protocols/kywc-toplevel-v1.xml
)

target_link_libraries(FlakeDock
  PRIVATE
  -Wl,-Bstatic
  absl::strings
  absl::flat_hash_map
  absl::raw_logging_internal
  absl::optional
  absl::log
  absl::log_initialize
  ${_LAYERSHELL_STATIC}
  MaterialColorUtils
  DockAppInfo

  -Wl,-Bdynamic
  ${_LAYERSHELL_DYNAMIC}
  Qt${QT_VERSION_MAJOR}::Widgets
  Qt${QT_VERSION_MAJOR}::Quick
  Qt${QT_VERSION_MAJOR}::QuickControls2
  Qt${QT_VERSION_MAJOR}::WaylandClient
  PkgConfig::WaylandClient
  PkgConfig::GIO
  PkgConfig::XCB
)

# Link Qt Private for Qt 6.9-
# Before that version, we don't have a way to get wl-surface from public API.
if(Qt${QT_VERSION_MAJOR}_VERSION VERSION_LESS 6.9)
  target_link_libraries(FlakeDock PRIVATE Qt${QT_VERSION_MAJOR}::GuiPrivate)
endif()

set_target_properties(FlakeDock PROPERTIES
  OUTPUT_NAME flake-dock
)

target_include_directories(FlakeDock PRIVATE ${PROJECT_SOURCE_DIR})

include(GNUInstallDirs)
install(TARGETS
  FlakeDock
  BUNDLE DESTINATION .
  LIBRARY DESTINATION ${CMAKE_INSTALL_LIBDIR}
  RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR}
)

qt_finalize_executable(FlakeDock)
