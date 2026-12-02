#!/usr/bin/env bash
# Check .env, then create the persistent data directories under
# PAPERLESS_DATA_ROOT with private permissions. Run as root (sudo).
# Safe to re-run: existing contents are kept; ownership and modes are reset.
#
# Layout and modes:
#   PAPERLESS_DATA_ROOT   root:USERMAP_GID 0750  (no access for other local users)
#   data media consume export
#                         USERMAP_UID:GID  0700  (documents and export zips stay private
#                                                 even though files inside are 0644)
#   pgdata redisdata      created empty; postgres/valkey set their own owner and mode
set -euo pipefail

# shellcheck source=lib.sh
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

[[ "${EUID}" -eq 0 ]] || die "run as root: sudo $0"

env_check_all
ROOT="$(env_require PAPERLESS_DATA_ROOT)"
UID_="$(env_require USERMAP_UID)"
GID_="$(env_require USERMAP_GID)"

[[ "${ROOT}" == /* ]] || die "PAPERLESS_DATA_ROOT must be an absolute path: ${ROOT}"
[[ "${UID_}" =~ ^[0-9]+$ && "${GID_}" =~ ^[0-9]+$ ]] || die "USERMAP_UID/GID must be numeric"

mkdir -p "${ROOT}"
chown "root:${GID_}" "${ROOT}"
chmod 0750 "${ROOT}"

for d in data media consume export; do
  mkdir -p "${ROOT}/${d}"
  chown "${UID_}:${GID_}" "${ROOT}/${d}"
  chmod 0700 "${ROOT}/${d}"
done

mkdir -p "${ROOT}/pgdata" "${ROOT}/redisdata"

ls -ld "${ROOT}" "${ROOT}"/*
