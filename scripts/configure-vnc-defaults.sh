#!/usr/bin/env bash
# Reusable script. Review VNC defaults before running on the lab server.
set -euo pipefail

DEFAULTS="/etc/tigervnc/vncserver-config-defaults"
GEOMETRY="1920x1080"
DISPLAY_MIN="1"
DISPLAY_MAX="20"

if [[ "${EUID}" -ne 0 ]]; then
  echo "Run as root."
  exit 1
fi

install -d /etc/tigervnc
touch "${DEFAULTS}"

if grep -q '^localhost=' "${DEFAULTS}"; then
  sed -i 's/^localhost=.*/localhost=0/' "${DEFAULTS}"
else
  echo 'localhost=0' >> "${DEFAULTS}"
fi

if grep -q '^geometry=' "${DEFAULTS}"; then
  sed -i "s/^geometry=.*/geometry=${GEOMETRY}/" "${DEFAULTS}"
else
  echo "geometry=${GEOMETRY}" >> "${DEFAULTS}"
fi

if ! grep -q '^alwaysshared=' "${DEFAULTS}"; then
  echo 'alwaysshared=1' >> "${DEFAULTS}"
fi

for n in $(seq "${DISPLAY_MIN}" "${DISPLAY_MAX}"); do
  systemctl restart "vncserver@:${n}.service" 2>/dev/null || true
done

ss -lntp '( sport >= 5901 and sport <= 5920 )' || true
