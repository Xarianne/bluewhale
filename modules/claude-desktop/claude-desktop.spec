# Anthropic's official Claude Desktop .deb, repackaged as an RPM for personal
# use (not for distribution). build.sh downloads and verifies the .deb, then
# builds this with the version passed in.
# Notes: docs/claude-desktop.md in the bluewhale repository

%{!?upstream_version: %{error:build with --define "upstream_version <version>"}}

Name:           claude-desktop
Version:        %{upstream_version}
Release:        1.local%{?dist}
Summary:        Claude Desktop, Anthropic's official build repackaged as an RPM
License:        LicenseRef-Proprietary
URL:            https://claude.ai/download
Source0:        claude-desktop_%{version}_amd64.deb
ExclusiveArch:  x86_64

BuildRequires:  binutils
BuildRequires:  tar
BuildRequires:  xz
BuildRequires:  zstd

# Prebuilt Electron app: keep every file exactly as Anthropic shipped it.
# No stripping, no shebang rewriting, no build-id links, no scanned deps.
AutoReqProv:    no
%global debug_package %{nil}
%global __os_install_post %{nil}
%global _build_id_links none
# No %%changelog to take a date from; keep the files' own timestamps.
%global source_date_epoch_from_changelog 0

# The .deb's Depends, with Fedora names
Requires:       glibc
Requires:       glib2
Requires:       gtk3
Requires:       libnotify
Requires:       nss
Requires:       xdg-utils
Requires:       at-spi2-core
Requires:       libdrm
Requires:       mesa-libgbm
Requires:       libxcb
Requires:       libsecret
Requires:       libXtst
Requires:       libuuid
Requires:       pipewire-libs
Requires:       xdg-desktop-portal
Requires:       (xdg-desktop-portal-kde or xdg-desktop-portal-gtk or xdg-desktop-portal-gnome)
# A Secret Service provider for the /usr/bin/claude-desktop wrapper below:
# oo7 on GNOME-style sessions, KWallet's ksecretd on Plasma
Requires:       (oo7-daemon or kf6-kwallet or gnome-keyring)

# The .deb's Recommends
Recommends:     alsa-lib
Recommends:     (libayatana-appindicator-gtk3 or libappindicator-gtk3)
Recommends:     ca-certificates
# Code tab shell sandbox, SSH sessions, and the Cowork VM
Recommends:     bubblewrap
Recommends:     socat
Recommends:     openssh-clients
Recommends:     qemu-system-x86-core
Recommends:     edk2-ovmf
Recommends:     virtiofsd

%description
Claude Desktop for Linux, built from the official .deb in Anthropic's apt
repository. The files are unchanged except /usr/bin/claude-desktop, a small
wrapper that makes the app keep its secrets in the Secret Service (oo7 or
KWallet) on every desktop.

%prep
%setup -q -c -T
ar x %{SOURCE0}
tar -xf data.tar.*
rm -f data.tar.* control.tar.* debian-binary

%build

%install
cp -a usr %{buildroot}/
app=%{buildroot}%{_prefix}/lib/claude-desktop
res=$app/resources

# Chromium's fallback sandbox helper; rpm keeps this mode and sets root:root.
chmod 4755 $app/chrome-sandbox

# Debian-only
rm -rf %{buildroot}%{_datadir}/lintian

# What the .deb's postinst copies into place at install time is owned by the
# package here. Its apt repository and AppArmor steps don't apply to Fedora.
if [ -f $res/linux-mime/com.anthropic.Claude.xml ]; then
  install -Dpm0644 $res/linux-mime/com.anthropic.Claude.xml \
    %{buildroot}%{_datadir}/mime/packages/com.anthropic.Claude.xml
fi
if [ -d $res/gnome-search-provider ]; then
  install -Dpm0644 $res/gnome-search-provider/com.anthropic.Claude.search-provider.ini \
    %{buildroot}%{_datadir}/gnome-shell/search-providers/com.anthropic.Claude.search-provider.ini
  install -Dpm0644 $res/gnome-search-provider/com.anthropic.Claude.SearchProvider.service \
    %{buildroot}%{_datadir}/dbus-1/services/com.anthropic.Claude.SearchProvider.service
fi
if [ -x $res/bin/ccd ]; then
  ln -s ../lib/claude-desktop/resources/bin/ccd %{buildroot}%{_bindir}/ccd
fi

# The one local change: /usr/bin/claude-desktop is a wrapper, not the .deb's
# symlink. Chromium picks its secret store from XDG_CURRENT_DESKTOP, and
# Hyprland counts as "other" and gets unencrypted basic_text ("No system
# keyring is available", sign-in not saved). Asking for gnome-libsecret makes
# it use the Secret Service instead, whichever daemon provides it (oo7,
# or KWallet's ksecretd). The app's own desktop
# entry and its actions run "claude-desktop", so they come through here.
rm -f %{buildroot}%{_bindir}/claude-desktop
cat > %{buildroot}%{_bindir}/claude-desktop <<'EOF'
#!/bin/sh
# Added by the local RPM spec, not part of Anthropic's .deb. Keep the app's
# secrets in the Secret Service (oo7 or KWallet) on every desktop.
# Notes: docs/claude-desktop.md in the bluewhale repository
for arg; do
  case $arg in --password-store=*) exec /usr/lib/claude-desktop/claude-desktop "$@" ;; esac
done
exec /usr/lib/claude-desktop/claude-desktop --password-store=gnome-libsecret "$@"
EOF
chmod 0755 %{buildroot}%{_bindir}/claude-desktop

# Everything outside the app folder, listed file by file so the package never
# claims shared folders such as /usr/share/icons.
( cd %{buildroot} && find ./usr ! -type d ! -path './usr/lib/claude-desktop/*' | sed 's|^\.||' ) > outside.list

# Fedora's file triggers refresh the MIME, icon and desktop databases, so no
# scriptlets are needed.

%files -f outside.list
%{_prefix}/lib/claude-desktop
%dir %{_datadir}/doc/claude-desktop
