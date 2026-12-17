#!/usr/bin/env bash
# Usage: source examples/setup-env.sh
# 1. Loads /.env and re-exports POWERVC_* keys as the OS_* env vars the provider reads.
# 2. Points TF_CLI_CONFIG_FILE at the dev_overrides config that build-provider.sh writes,
#    so terraform uses the locally built binary in /bin instead of a registry release.
# 3. Discovers the lab's image, flavor, network, SCG and host group and exports them
#    as TF_VAR_* (needs the openstack CLI; see powervc/scripts/discover-lab.sh).

_repo_root="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")/.." && pwd)"

# .env contains a mix of KEY=VALUE assignments and bare URL lines used as
# inline notes; sourcing the file directly tries to exec the URL lines. Filter
# to only valid POSIX assignment lines (optionally prefixed with `export`).
_env_tmp="$(mktemp)"
grep -E '^[[:space:]]*(export[[:space:]]+)?[A-Za-z_][A-Za-z0-9_]*=' "${_repo_root}/.env" > "${_env_tmp}" || true
set -a
# shellcheck disable=SC1090
source "${_env_tmp}"
set +a
rm -f "${_env_tmp}"
unset _env_tmp
export OS_AUTH_URL="${POWERVC_AUTH_URL}"
export OS_USERNAME="${POWERVC_USERNAME}"
export OS_PASSWORD="${POWERVC_PASSWORD}"
export OS_PROJECT_NAME="${POWERVC_PROJECT_NAME}"
export OS_USER_DOMAIN_NAME="${POWERVC_USER_DOMAIN_NAME:-Default}"
export OS_PROJECT_DOMAIN_NAME="${POWERVC_PROJECT_DOMAIN_NAME:-Default}"
export OS_INSECURE=true

# 3. Discover lab-specific values (image, flavor, network, storage connectivity
#    group, host group) from the live PowerVC, read-only. Nothing lab-specific
#    is hard-coded in the examples or their tests. Any TF_VAR_* already set is
#    kept, so you can pin a value before sourcing this file.
# shellcheck source=../powervc/scripts/discover-lab.sh
if source "${_repo_root}/powervc/scripts/discover-lab.sh"; then
  : "${TF_VAR_image_name:=${PVC_IMAGE_NAME:-}}"
  : "${TF_VAR_flavor_name:=${OS_FLAVOR_NAME:-}}"
  : "${TF_VAR_resize_flavor_name:=${OS_RESIZE_FLAVOR_NAME:-}}"
  : "${TF_VAR_network_name:=${PVC_NETWORK_NAME:-}}"
  : "${TF_VAR_scg_name:=${OS_SCG_NAME:-}}"
  : "${TF_VAR_availability_zone:=${PVC_AVAILABILITY_ZONE:-}}"
  : "${TF_VAR_image_disk_gb:=${PVC_IMAGE_DISK_GB:-}}"
  : "${TF_VAR_enable_backup:=${PVC_BACKUP_SUPPORTED:-false}}"
  export TF_VAR_image_name TF_VAR_flavor_name TF_VAR_resize_flavor_name TF_VAR_network_name \
    TF_VAR_scg_name TF_VAR_availability_zone TF_VAR_image_disk_gb TF_VAR_enable_backup
  echo "==> examples will use: image='${TF_VAR_image_name}' flavor='${TF_VAR_flavor_name}'" \
    "network='${TF_VAR_network_name}' scg='${TF_VAR_scg_name}' zone='${TF_VAR_availability_zone}'"
else
  echo "warn: lab discovery failed; set TF_VAR_image_name, TF_VAR_flavor_name, TF_VAR_network_name yourself." >&2
fi

_dev_tfrc="${_repo_root}/bin/dev.tfrc"
if [[ -f "${_dev_tfrc}" ]]; then
  export TF_CLI_CONFIG_FILE="${_dev_tfrc}"
else
  echo "warn: ${_dev_tfrc} not found — run examples/build-provider.sh to build the local binary." >&2
fi
unset _repo_root _dev_tfrc
