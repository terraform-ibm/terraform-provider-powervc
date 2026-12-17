#!/usr/bin/env bash
# Runs every example's live test (tests/live_*.tftest.hcl) against a real
# PowerVC, one example at a time, and prints a summary.
#
#   source examples/setup-env.sh      # login, dev_overrides, lab discovery
#   examples/run-live.sh              # all examples
#   examples/run-live.sh 01 03        # only examples whose folder starts with 01 or 03
#
# One at a time on purpose: a small lab may only have room for one or two VMs.
# Each test destroys what it created. Things Terraform doesn't own are cleaned
# here: the image (and its "Image <name> volume N" backing volume) that
# 06-image-capture-action captures.
#
# 08-console-url checks its host itself: on an HMC-managed host it skips the
# console (output console_status) and still passes.
set -uo pipefail
cd "$(dirname "$0")"

if [[ -z "${OS_AUTH_URL:-}" || -z "${TF_VAR_image_name:-}" ]]; then
  echo "ERROR: run 'source examples/setup-env.sh' first (needs OS_* login and TF_VAR_* discovery)." >&2
  exit 2
fi

filters=("$@")
results=()
failed=0

wanted() {
  local d="$1" f
  [[ ${#filters[@]} -eq 0 ]] && return 0
  for f in "${filters[@]}"; do [[ "$d" == "$f"* ]] && return 0; done
  return 1
}

delete_captured_images() {
  # Only names this suite creates (pvctest-...), never anything else.
  command -v openstack >/dev/null 2>&1 || { echo "warn: no openstack CLI; delete pvctest-captured-image by hand" >&2; return; }
  local id
  for id in $(openstack ${OSCLI_INSECURE_FLAG:-} image list --name pvctest-captured-image -f value -c ID 2>/dev/null); do
    echo "    cleanup: deleting captured image $id"
    openstack ${OSCLI_INSECURE_FLAG:-} image delete "$id" || true
  done
  for id in $(openstack ${OSCLI_INSECURE_FLAG:-} volume list -f value -c ID -c Name 2>/dev/null \
      | awk '$0 ~ /Image pvctest-captured-image volume [0-9]+$/ {print $1}'); do
    echo "    cleanup: deleting captured image backing volume $id"
    openstack ${OSCLI_INSECURE_FLAG:-} volume delete "$id" || true
  done
}

for d in [0-9][0-9]-*/; do
  d="${d%/}"
  wanted "$d" || continue
  for f in "$d"/tests/live_*.tftest.hcl; do
    [[ -e "$f" ]] || continue
    t="${f#"$d"/}"
    echo "==> $d: terraform test $t"
    start=$(date +%s)
    log="$(mktemp)"
    ( cd "$d" && terraform test -no-color -filter="$t" ) 2>&1 | tee "$log"
    secs=$(( $(date +%s) - start ))
    summary="$(grep -E '^(Success|Failure)!' "$log" | tail -1)"
    rm -f "$log"
    [[ "$d" == 06-* ]] && delete_captured_images
    if [[ "$summary" == Success* ]]; then
      results+=("PASS  $d/$t (${secs}s) $summary")
    else
      results+=("FAIL  $d/$t (${secs}s) ${summary:-no result}")
      failed=1
    fi
  done
done

echo
echo "==> live test summary"
printf '    %s\n' "${results[@]}"
exit $failed
