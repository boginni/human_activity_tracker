#!/usr/bin/env bash
set -euo pipefail

repository_root="$(cd "$(dirname "$0")/../.." && pwd)"
daemon_install_folder="$HOME/.local/share/human_activity_tracker/daemon"
extension_uuid="human-activity-tracker@humanactivitytracker.github.io"
extension_install_folder="$HOME/.local/share/gnome-shell/extensions/$extension_uuid"
systemd_user_folder="$HOME/.config/systemd/user"

echo "Building the daemon..."
(cd "$repository_root/daemon" && dart build cli --output "$daemon_install_folder")

echo "Installing the GNOME Shell extension..."
mkdir -p "$extension_install_folder"
cp "$repository_root/gnome-extension/$extension_uuid/"* "$extension_install_folder/"
gnome-extensions enable "$extension_uuid" 2>/dev/null \
  || echo "  Log out and back in, then run: gnome-extensions enable $extension_uuid"

echo "Installing the systemd user service..."
mkdir -p "$systemd_user_folder"
cp "$repository_root/daemon/install/human-activity-tracker.service" "$systemd_user_folder/"
systemctl --user daemon-reload
systemctl --user enable human-activity-tracker.service
systemctl --user restart human-activity-tracker.service

if ! id -nG | grep -qw input; then
  echo
  echo "Keyboard and mouse counts need read access to /dev/input. Run once:"
  echo "  sudo usermod -aG input \$USER"
  echo "then log out and back in."
fi

echo "Done. Logs: journalctl --user -u human-activity-tracker -f"
