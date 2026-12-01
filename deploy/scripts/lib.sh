# Shared helpers for deploy/scripts. Source this file; do not run it.
#
# .env is read as data, never executed: only plain KEY=value lines are
# parsed, so shell syntax in .env cannot run (scripts may run as root).

DEPLOY_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ENV_FILE="${DEPLOY_DIR}/.env"

die() { echo "error: $*" >&2; exit 1; }

# env_get KEY -> prints the value of KEY from .env (last match wins).
# Strips one pair of surrounding single or double quotes.
env_get() {
  local key="$1" line value=""
  [[ -f "${ENV_FILE}" ]] || die "missing ${ENV_FILE}; copy .env.example first"
  while IFS= read -r line || [[ -n "${line}" ]]; do
    line="${line%$'\r'}"
    [[ "${line}" =~ ^[[:space:]]*${key}[[:space:]]*=(.*)$ ]] || continue
    value="${BASH_REMATCH[1]}"
    value="${value#"${value%%[![:space:]]*}"}"
    value="${value%"${value##*[![:space:]]}"}"
    if [[ "${value}" =~ ^\"(.*)\"$ || "${value}" =~ ^\'(.*)\'$ ]]; then
      value="${BASH_REMATCH[1]}"
    fi
  done < "${ENV_FILE}"
  printf '%s' "${value}"
}

# env_require KEY -> like env_get, but fails if empty or still the *** placeholder.
env_require() {
  local value
  value="$(env_get "$1")"
  [[ -n "${value}" ]] || die "$1 is empty in ${ENV_FILE}"
  [[ "${value}" != *'***'* ]] || die "$1 is still the *** placeholder in ${ENV_FILE}"
  printf '%s' "${value}"
}

# Every key docker-compose.yml needs. Fail early instead of starting with ***.
REQUIRED_KEYS=(
  PAPERLESS_VERSION PAPERLESS_DATA_ROOT PAPERLESS_HTTP_BIND PAPERLESS_HTTP_PORT
  PAPERLESS_URL USERMAP_UID USERMAP_GID PAPERLESS_SECRET_KEY POSTGRES_PASSWORD
)

env_check_all() {
  local key
  for key in "${REQUIRED_KEYS[@]}"; do
    env_require "${key}" >/dev/null
  done
}
