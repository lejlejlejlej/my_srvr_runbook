#!/usr/bin/env bash
# Reusable script. Review USERS, GROUP_NAME, and workspace paths before running.
set -euo pipefail

GROUP_NAME="research"
WORKSPACE_ROOT="/data/workspaces"
TEMPLATE_DIR="/data/templates/base_workspace"
USERS=(user01 user02 user03 student01 student02 student03)

if [[ "${EUID}" -ne 0 ]]; then
  echo "Run as root."
  exit 1
fi

getent group "${GROUP_NAME}" >/dev/null || groupadd "${GROUP_NAME}"
mkdir -p "${WORKSPACE_ROOT}"

for user in "${USERS[@]}"; do
  if ! id "${user}" >/dev/null 2>&1; then
    useradd -m -s /bin/bash "${user}"
  fi
  usermod -aG "${GROUP_NAME}" "${user}"

  if [[ -d "${TEMPLATE_DIR}" && ! -d "${WORKSPACE_ROOT}/${user}" ]]; then
    cp -R "${TEMPLATE_DIR}" "${WORKSPACE_ROOT}/${user}"
    chown -R "${user}:${GROUP_NAME}" "${WORKSPACE_ROOT}/${user}"
    chmod -R 770 "${WORKSPACE_ROOT}/${user}"
  fi

done

getent group "${GROUP_NAME}"
