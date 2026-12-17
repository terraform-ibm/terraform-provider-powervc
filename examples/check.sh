#!/usr/bin/env bash
# Runs fmt -check, validate, and (when creds are set) test across every example.
# Builds the provider first so dev_overrides points at fresh local code.
set -euo pipefail
cd "$(dirname "$0")"

echo "==> building local provider binary"
./build-provider.sh

# build-provider.sh emits dev.tfrc — reuse it for the rest of this script even
# if the user hasn't sourced setup-env.sh yet.
export TF_CLI_CONFIG_FILE="${TF_CLI_CONFIG_FILE:-$(cd .. && pwd)/bin/dev.tfrc}"

echo "==> terraform fmt -check -recursive ."
terraform fmt -check -recursive .

# With dev_overrides, `terraform init` warns and skips downloads, so the loop
# below validates each example directly without an explicit init.
for d in [0-9][0-9]-*/; do
  d="${d%/}"
  echo "==> ${d}: terraform validate"
  ( cd "$d" && terraform validate )
done

# Offline unit tests (mocked provider, no PowerVC needed): every
# tests/unit_*.tftest.hcl.
for f in [0-9][0-9]-*/tests/unit_*.tftest.hcl; do
  [[ -e "$f" ]] || continue
  d="${f%%/tests/*}"
  echo "==> ${d}: terraform test ${f#"$d"/} (offline)"
  ( cd "$d" && terraform test -filter="${f#"$d"/}" )
done

# Live tests: tests/live_*.tftest.hcl (and older tests without a prefix) need
# a PowerVC and the TF_VAR_* values from lab discovery.
if [[ -n "${OS_AUTH_URL:-}" && "${LIVE:-0}" == "1" ]]; then
  for d in [0-9][0-9]-*/; do
    d="${d%/}"
    for f in "$d"/tests/*.tftest.hcl; do
      [[ -e "$f" && "$(basename "$f")" != unit_* ]] || continue
      echo "==> ${d}: terraform test ${f#"$d"/} (live)"
      ( cd "$d" && terraform test -filter="${f#"$d"/}" )
    done
  done
else
  echo "==> skipping live tests. To run them: source examples/setup-env.sh, then LIVE=1 ./check.sh"
fi
