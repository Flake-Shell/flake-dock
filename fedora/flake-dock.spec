%global app_name    flake-dock
%global app_version 1.1.0

Name:           %{app_name}
Version:        %{app_version}
Release:        2%{?dist}
Summary:        Dock for Flake Shell
# lib/3rdparty/abseil-cpp and material-color-utilities are linked statically.
License:        GPL-3.0-only AND Apache-2.0
URL:            https://github.com/Flake-Shell/flake-dock

Source0:        %{app_name}-%{app_version}.tar.gz

# Bazel builds without -g, so there is nothing for a debuginfo package.
%global debug_package %{nil}

BuildRequires:  cmake
BuildRequires:  ninja-build
BuildRequires:  gcc-c++
BuildRequires:  pkgconf-pkg-config
BuildRequires:  wayland-devel
BuildRequires:  libxcb-devel
BuildRequires:  glib2-devel
BuildRequires:  qt6-qtbase-devel
BuildRequires:  qt6-qtbase-private-devel
BuildRequires:  qt6-qtdeclarative-devel
BuildRequires:  qt6-qtwayland-devel
BuildRequires:  qt6-qttools
BuildRequires:  layer-shell-qt-devel
# Vendored fallbacks (lib/3rdparty) also need these when
# -DUSE_VENDORED_LIBS=ON is used instead of the system LayerShellQt:
# BuildRequires:  extra-cmake-modules

Requires:       qt6-qtbase
Requires:       qt6-qtdeclarative
Requires:       qt6-qtwayland
Requires:       layer-shell-qt
Requires:       glib2
Requires:       libxcb
Recommends:     gnome-menus

%description
Dock for Flake Shell, built with Qt 6 and QML in a Material Design 3 style.
Tracks windows through the wlr-foreign-toplevel and ext-image-copy-capture
Wayland protocols, shows window thumbnails, and looks up applications and
their icons through the desktop database.

%prep
%autosetup -n %{app_name}-%{app_version}

%build
%cmake -DCMAKE_BUILD_TYPE=Release
%cmake_build

%install
%cmake_install

%files
%license COPYING
%license lib/3rdparty/abseil-cpp/LICENSE
%license lib/3rdparty/material-color-utilities/LICENSE
%doc README.md CHANGELOG
%{_bindir}/flake-dock

%changelog
* Sat Jan 02 2027 CharOfString <root@charofstring.cc> - 1.1.0-2
- Re-add Fedora packaging after the pipeline removal; the binary is now
  flake-dock and the KWin app-bridge plugin is no longer installed.

* Tue Apr 21 2026 MarcusPy827 - 1.0.1-1
- Fixed the issue that caused crash by module `Chameleon` is NOT found on some GXDE installations.
- Added *Post Installation Manual for Running Husky Panel on GXDE*
- Fixed keyboard focus issue on XOrg sessions.
- Fixed the alignment issue of the day of the week and date on calendar.
- Fixed the menu height overflow problem.

* Fri Apr 17 2026 MarcusPy827 - 1.0.0-1
- Implemented a battery manager
- Added a "About System" page in the config panel
- Fixed minor mistake on network manager flyout
- Fixed App Indicator issue on some XOrg sessions
- Implemented a network manager
- Implemented a bluetooth control panel
- Fixed main window translation missing issue
- Implemented a volume control panel
- Added an exit panel button
- Added Xorg session support
- Implemented tray icon fold feature
- Added more QML animations to the side menu bar
- Redo the ripple and clip effects of AppIndicator
- Added wlroots WM support for AppIndicator

* Wed Apr 1 2026 MarcusPy827 - 0.9.4-1
- Re-implemented all elements w/ QML.
- Made a brand new calendar flyout.
- Enhanced AppDrawer style.
- Added tons of animations to the status bar, application drawer, and calendar.

* Tue Mar 10 2026 MarcusPy827 - 0.9.3-1
- Initial RPM packaging
