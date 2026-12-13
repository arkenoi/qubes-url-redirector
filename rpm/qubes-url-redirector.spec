# built by "make rpm", which defines pkg_version and pkg_release
%{!?pkg_version: %global pkg_version 0}
%{!?pkg_release: %global pkg_release 1}

# the GTK module is a tiny library built without debug information
%global debug_package %{nil}

Name:           qubes-url-redirector
Version:        %{pkg_version}
Release:        %{pkg_release}%{?dist}
Summary:        Open links in other qubes: browser extension and desktop integration

License:        GPL-3.0-or-later
URL:            https://github.com/arkenoi/qubes-url-redirector
Source0:        %{name}-%{version}.tar.gz

BuildRequires:  gcc
BuildRequires:  make
# the GTK module is linked to them (no headers needed)
BuildRequires:  gtk3
BuildRequires:  glib2

Requires:       qubes-core-agent
Requires:       python3
Requires:       sudo
Requires:       zenity
Requires:       xdg-utils

%description
"Open in Qube" browser extension for Firefox and Chrome/ium, with its native
messaging application: URLs matching a list are opened in a disposable qube
or in another qube.

It contains also the desktop integration: "Open link in ..." handlers of the
http(s) links, a link chooser usable as default handler and a GTK module that
extends the xfce4-terminal link menu. The latter two are enabled per user
with qubes-url-redirector-setup.

%prep
%autosetup

%build
# nothing: the extension packages are prebuilt, the module is built by the install

%install
make DESTDIR=%{buildroot} install-all

%files
%license LICENSE
%doc README.md
/opt/qubes-url-redirector/
/usr/lib/qubes-url-redirector/
/usr/bin/qubes-url-redirector-setup
/usr/share/applications/qubes-url-redirector-*.desktop
/usr/lib/mozilla/native-messaging-hosts/qvm_open_in_vm.json
/usr/share/mozilla/extensions/*/qubes-url-redirector@arkenoi.xpi
/etc/chromium/native-messaging-hosts/qvm_open_in_vm.json
/usr/share/chromium/extensions/*.json
/etc/opt/chrome/native-messaging-hosts/qvm_open_in_vm.json
/usr/share/google-chrome/extensions/*.json
