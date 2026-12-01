#!/usr/bin/env bash
# Run document_exporter into ${PAPERLESS_DATA_ROOT}/export as a dated zip
# and keep the newest KEEP zips (default 7, minimum 1).
# Run as the USERMAP_UID user (it owns export/ and must be in the docker group).
#
# Daily cron (crontab -e as that user; the log goes to a file it can write):
#   0 3 * * * /srv/paperless/compose/deploy/scripts/export.sh >> "$HOME/paperless-export.log" 2>&1
set -euo pipefail

# shellcheck source=lib.sh
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

KEEP="${KEEP:-7}"
[[ "${KEEP}" =~ ^[0-9]+$ && "${KEEP}" -ge 1 ]] || die "KEEP must be an integer >= 1 (got '${KEEP}')"

ROOT="$(env_require PAPERLESS_DATA_ROOT)"
EXPORT_DIR="${ROOT}/export"
NAME="paperless-export-$(date +%Y%m%d-%H%M%S)"

echo "$(date -Iseconds) start ${NAME}"
cd "${DEPLOY_DIR}"
docker compose exec -T webserver \
  document_exporter /usr/src/paperless/export --zip --zip-name "${NAME}"

# Only prune after the new zip exists and is non-empty.
[[ -s "${EXPORT_DIR}/${NAME}.zip" ]] || die "export zip not found: ${EXPORT_DIR}/${NAME}.zip"
echo "exported ${EXPORT_DIR}/${NAME}.zip"

# Prune old zips, newest first; only files this script created.
ls -1t "${EXPORT_DIR}"/paperless-export-*.zip | tail -n +"$((KEEP + 1))" | while read -r old; do
  rm -- "${old}"
  echo "removed ${old}"
done
