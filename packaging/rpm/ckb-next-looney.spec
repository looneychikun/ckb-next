%global debug_package %{nil}
%{!?pkgver: %global pkgver 0.6.5}
%{!?_unitdir: %global _unitdir /usr/lib/systemd/system}
%{!?_udevrulesdir: %global _udevrulesdir /usr/lib/udev/rules.d}

%if 0%{?rhel} && 0%{?rhel} < 10
%bcond_with qt6
%else
%bcond_without qt6
%endif

Name:           ckb-next-looney
Version:        %{pkgver}
Release:        1%{?dist}
Summary:        Corsair Keyboard and Mouse RGB Driver (patched fork)
License:        GPL-2.0-only
URL:            https://github.com/looneychikun/ckb-next
Source0:        ckb-next-%{version}.tar.gz

Provides:       ckb-next = %{version}-%{release}
Conflicts:      ckb-next

BuildRequires:  cmake
BuildRequires:  gcc
BuildRequires:  gcc-c++
BuildRequires:  ninja-build
BuildRequires:  pkgconfig(libpulse)
BuildRequires:  pkgconfig(libudev)
BuildRequires:  pkgconfig(xcb)
BuildRequires:  pkgconfig(xcb-ewmh)
BuildRequires:  pkgconfig(xcb-screensaver)
BuildRequires:  pkgconfig(zlib)
BuildRequires:  systemd-rpm-macros

%if %{with qt6}
%if 0%{?suse_version}
BuildRequires:  qt6-base-devel
BuildRequires:  qt6-tools-devel
BuildRequires:  qt6-wayland-devel
BuildRequires:  quazip-qt6-devel
BuildRequires:  wayland-devel
BuildRequires:  wayland-protocols-devel
Recommends:     qt6-wayland
%else
BuildRequires:  qt6-linguist
BuildRequires:  qt6-qtbase-devel
BuildRequires:  qt6-qttools-devel
BuildRequires:  qt6-qtwayland-devel
BuildRequires:  quazip-qt6-devel
BuildRequires:  wayland-devel
BuildRequires:  wayland-protocols-devel
Recommends:     qt6-qtwayland
%endif
%else
BuildRequires:  dbusmenu-qt5-devel
BuildRequires:  qt5-linguist
BuildRequires:  qt5-qtbase-devel
BuildRequires:  qt5-qtx11extras-devel
BuildRequires:  quazip-qt5-devel
%endif

Requires:       hicolor-icon-theme
%{?systemd_requires}

%description
ckb-next is an open-source driver for Corsair keyboards and mice.

This package is built from LoONeYChIKuN's patched ckb-next fork, which
fixes Bragi suspend/resume URB loss and daemon shutdown/reboot hangs.

%prep
%autosetup -n ckb-next-%{version}
sed -i \
    -e 's/^set(ckb-next_VERSION "[^"]*")/set(ckb-next_VERSION "%{version}")/' \
    -e 's/^set(ckb-next_VERSION_IS_RELEASE FALSE)/set(ckb-next_VERSION_IS_RELEASE TRUE)/' \
    VERSION.cmake

%build
cmake -B build -S . -G Ninja \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_INSTALL_PREFIX=%{_prefix} \
    -DCMAKE_INSTALL_LIBDIR=%{_lib} \
    -DCMAKE_INSTALL_LIBEXECDIR=libexec \
    -DCMAKE_INSTALL_SYSCONFDIR=%{_sysconfdir} \
    -DUDEV_RULE_DIRECTORY=%{_udevrulesdir} \
    -DSYSTEMD_UNIT_INSTALL_DIR=%{_unitdir} \
    -DWITH_GUI=1 \
    -DPREFER_QT6=%{?with_qt6:1}%{!?with_qt6:0} \
    -DUSE_WAYLAND=%{?with_qt6:1}%{!?with_qt6:0} \
    -DUSE_XCB=1 \
    -DUSE_DBUS_MENU=1 \
    -DDISABLE_UPDATER=1 \
    -DFORCE_INIT_SYSTEM=systemd \
    -DSAFE_INSTALL=0 \
    -DSAFE_UNINSTALL=0

cmake --build build %{?_smp_mflags}

%install
DESTDIR=%{buildroot} cmake --install build

%post
%if 0%{?suse_version}
%service_add_post ckb-next-daemon.service
%else
%systemd_post ckb-next-daemon.service
%endif
if command -v udevadm >/dev/null 2>&1; then
    udevadm control --reload-rules >/dev/null 2>&1 || :
fi

%preun
%if 0%{?suse_version}
%service_del_preun ckb-next-daemon.service
%else
%systemd_preun ckb-next-daemon.service
%endif

%postun
%if 0%{?suse_version}
%service_del_postun ckb-next-daemon.service
%else
%systemd_postun_with_restart ckb-next-daemon.service
%endif
if command -v udevadm >/dev/null 2>&1; then
    udevadm control --reload-rules >/dev/null 2>&1 || :
fi

%files
%license LICENSE
%doc README.md CHANGELOG.md
%{_bindir}/ckb-next
%{_bindir}/ckb-next-daemon
%{_bindir}/ckb-next-dev-detect
%{_prefix}/libexec/ckb-next-sinfo
%{_prefix}/libexec/ckb-next-animations/
%{_libdir}/cmake/ckb-next/
%{_datadir}/applications/ckb-next.desktop
%{_datadir}/icons/hicolor/*/apps/ckb-next*.png
%{_datadir}/icons/hicolor/*/status/ckb-next*.png
%config(noreplace) %{_sysconfdir}/xdg/autostart/ckb-next.desktop
%{_unitdir}/ckb-next-daemon.service
%{_udevrulesdir}/99-ckb-next-daemon.rules

%changelog
* Sun Dec 27 2026 LoONeYChIKuN <looneychikun@users.noreply.github.com> - 0.6.5-1
- Package LoONeYChIKuN's patched ckb-next fork (Bragi suspend/resume & shutdown fixes)
