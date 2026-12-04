#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
run_id=${1:-"run-$(date +%Y%m%d-%H%M%S)-$$"}
status=0
for scenario in smoke generate tool remember recall park resume warm cached; do
  printf '\n%s (%s)\n' "$scenario" "$run_id"
  node lab.mjs "$scenario" "$run_id" || status=1
done
exit "$status"
