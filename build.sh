#!/bin/bash
# MyOS: Debian 13 + XFCE + Wine (exe) + deb installer
# Run as root on Debian 13:  sudo bash build.sh
set -e
apt-get update
apt-get install -y live-build
mkdir -p work && cd work
lb clean --purge || true
lb config \
  --distribution trixie \
  --architectures amd64 \
  --binary-images iso-hybrid \
  --archive-areas "main contrib non-free-firmware" \
  --debian-installer live

mkdir -p config/package-lists config/hooks/normal \
  config/includes.chroot/usr/local/bin \
  config/includes.chroot/usr/share/applications \
  config/includes.chroot/etc/xdg

cat > config/package-lists/myos.list.chroot <<'LIST'
task-xfce-desktop
xfce4-terminal
network-manager-gnome
firefox-esr
zenity
sudo
curl
git
nano
LIST

# Wine (64-bit + 32-bit) for .exe files
cat > config/hooks/normal/0100-wine.hook.chroot <<'HOOK'
#!/bin/sh
set -e
dpkg --add-architecture i386
apt-get update
apt-get install -y wine wine64 wine32:i386
chmod +x /usr/local/bin/install-deb
HOOK
chmod +x config/hooks/normal/0100-wine.hook.chroot

# Double-click installer for .deb files
cat > config/includes.chroot/usr/local/bin/install-deb <<'APP'
#!/bin/bash
file="$(realpath "$1")"
zenity --question --text="Install $(basename "$file")?" || exit 0
if pkexec apt-get install -y "$file"; then
  zenity --info --text="Installed successfully"
else
  zenity --error --text="Installation failed"
fi
APP

cat > config/includes.chroot/usr/share/applications/install-deb.desktop <<'D'
[Desktop Entry]
Type=Application
Name=Install DEB Package
Exec=install-deb %f
MimeType=application/vnd.debian.binary-package;application/x-deb;
D

cat > config/includes.chroot/usr/share/applications/run-exe.desktop <<'D'
[Desktop Entry]
Type=Application
Name=Run Windows Program
Exec=wine start /unix %f
MimeType=application/x-ms-dos-executable;application/x-msdownload;application/x-msdos-program;application/vnd.microsoft.portable-executable;
D

cat > config/includes.chroot/etc/xdg/mimeapps.list <<'M'
[Default Applications]
application/vnd.debian.binary-package=install-deb.desktop
application/x-deb=install-deb.desktop
application/x-ms-dos-executable=run-exe.desktop
application/x-msdownload=run-exe.desktop
application/x-msdos-program=run-exe.desktop
application/vnd.microsoft.portable-executable=run-exe.desktop
M

lb build
ls -lh *.iso
