#!/usr/bin/env bash
# Builds the provider from this repo and writes a Terraform CLI config that
# points dev_overrides at the resulting binary, so the examples in this
# directory always run against the local code rather than a registry release.
#
# Usage: ./examples/build-provider.sh
# After running, source examples/setup-env.sh — it exports TF_CLI_CONFIG_FILE
# pointing at the file written here.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OVERRIDE_DIR="${REPO_ROOT}/bin"
mkdir -p "${OVERRIDE_DIR}"

BINARY="${OVERRIDE_DIR}/terraform-provider-powervc"

echo "==> building ${BINARY}"
( cd "${REPO_ROOT}" && go build -o "${BINARY}" . )

DEV_TFRC="${OVERRIDE_DIR}/dev.tfrc"
cat > "${DEV_TFRC}" <<EOF
provider_installation {
  dev_overrides {
    "terraform-ibm/powervc" = "${OVERRIDE_DIR}"
  }
  direct {}
}
EOF
echo "==> wrote ${DEV_TFRC}"
echo "    Set TF_CLI_CONFIG_FILE=${DEV_TFRC} (or 'source examples/setup-env.sh') before running terraform."
